class_name LanSession
extends Node

# 局域网 1v1 会话：ENet + 可靠 RPC，固定端口 42420（手动 IPv4/IPv6）。
# 主机权威（Battle/Crypto 在主机），客机只发意图；本节点只负责连接/大厅/消息，
# 战斗编排由 battle_ui 的 LAN 分支接入。不是 autoload：由选卡页创建并挂到 /root，
# 这样 change_scene_to_file 不会销毁 peer；所有退出路径必须显式 close_session()。

signal status_changed(text: String)
signal peer_ready
signal lobby_changed
signal game_start(payload: Dictionary)
signal action_received(action: Dictionary)
signal action_ack(seq: int, ok: bool, reason: String)
signal snapshot_received(snapshot: Dictionary, revision: int, meta: Dictionary)
signal result_received(result: Dictionary)
signal session_ended(reason: String, local_winner: int)
signal connection_failed(reason: String)
signal peer_lost(reason: String)
signal rematch_state(host_ready: bool, client_ready: bool)
signal rematch_go

const SESSION_NAME := "LanSession"
const PROTOCOL_VERSION := LanProtocol.VERSION
const PORT := LanProtocol.PORT

static var current: LanSession = null

var role: String = ""             # "" / "host" / "client"
var local_nick: String = LanProtocol.DEFAULT_NICK
var remote_nick: String = LanProtocol.DEFAULT_NICK
var local_index: int = 0          # 内部固定 0=主机、1=客机
var host_sel: Dictionary = {"char_id": "", "yc_name": ""}
var client_sel: Dictionary = {"char_id": "", "yc_name": ""}
var client_peer_id: int = 0       # 主机视角的客机 peer id
var game_active: bool = false
var finished: bool = false
var host_wins: int = 0
var client_wins: int = 0
var latest_snapshot: Dictionary = {}
var latest_snapshot_meta: Dictionary = {}
var latest_result: Dictionary = {}
var last_end_reason: String = ""
var last_end_winner: int = -2
var snapshot_revision: int = 0
var start_payload: Dictionary = {}
var action_seq: int = 0
var last_send_error: String = ""
var host_rematch_ready: bool = false
var client_rematch_ready: bool = false
var client_lobby_ready: bool = false

var _peer: ENetMultiplayerPeer
var _status: String = "未连接"
var _ended: bool = false
var _wired: bool = false

static func ensure_current(tree: SceneTree) -> LanSession:
	if current != null and is_instance_valid(current):
		return current
	var s := LanSession.new()
	s.name = SESSION_NAME
	tree.root.add_child(s)
	return s

func _ready() -> void:
	current = self
	name = SESSION_NAME
	_set_status("未连接")

func _exit_tree() -> void:
	if current == self:
		current = null

func is_host() -> bool:
	return role == "host"

func is_client() -> bool:
	return role == "client"

func role_text() -> String:
	return "主机" if is_host() else ("客机" if is_client() else "未连接")

func local_ready() -> bool:
	var s: Dictionary = host_sel if is_host() else client_sel
	return LanProtocol.valid_selection(str(s.char_id), str(s.yc_name))

func remote_ready() -> bool:
	var s: Dictionary = client_sel if is_host() else host_sel
	return LanProtocol.valid_selection(str(s.char_id), str(s.yc_name))

func both_ready() -> bool:
	return local_ready() and remote_ready()

# 主机开始条件：双方选角合法，且客机已经回到大厅（防止再来一局时 START
# 抢在客机 select.tscn 绑定信号之前到达而被丢弃）。
func can_host_start() -> bool:
	return client_peer_id != 0 and both_ready() and client_lobby_ready

func can_rematch() -> bool:
	if role == "" or _ended or not finished:
		return false
	if is_host() and client_peer_id == 0:
		return false
	if multiplayer.multiplayer_peer == null:
		return false
	return multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED

func host_game(nick: String, port: int = PORT) -> String:
	if role != "":
		return "已有联机会话"
	if not LanProtocol.valid_nickname(nick):
		return "昵称需 1–%d 个字符" % LanProtocol.NICK_MAX
	local_nick = LanProtocol.normalize_nickname(nick)
	role = "host"
	local_index = 0
	_peer = ENetMultiplayerPeer.new()
	_peer.set_bind_ip("*")   # 默认监听所有 IPv4/IPv6 接口；M1 探针验证双栈
	var err := _peer.create_server(port, 1)
	if err != OK:
		_peer = null
		role = ""
		return "创建主机失败（端口 %d，错误码 %d）" % [port, err]
	multiplayer.multiplayer_peer = _peer
	_wire_multiplayer()
	_set_status("等待客机…（UDP %d）" % port)
	return ""

func join_game(nick: String, address: String, port: int = PORT) -> String:
	if role != "":
		return "已有联机会话"
	if not LanProtocol.valid_nickname(nick):
		return "昵称需 1–%d 个字符" % LanProtocol.NICK_MAX
	var addr := LanProtocol.normalize_ip(address)
	if not LanProtocol.valid_ip(addr):
		return "请输入有效的 IPv4/IPv6 地址"
	local_nick = LanProtocol.normalize_nickname(nick)
	role = "client"
	local_index = 1
	_peer = ENetMultiplayerPeer.new()
	var err := _peer.create_client(addr, port)
	if err != OK:
		_peer = null
		role = ""
		return "连接失败（%s:%d，错误码 %d）" % [addr, port, err]
	multiplayer.multiplayer_peer = _peer
	_wire_multiplayer()
	_set_status("正在连接 %s:%d…" % [addr, port])
	return ""

func _wire_multiplayer() -> void:
	if _wired:
		return
	_wired = true
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func _on_peer_connected(id: int) -> void:
	if not is_host() or id == 1:
		return
	if client_peer_id == 0:
		client_peer_id = id
		_set_status("客机已连接，等待握手…")
	else:
		# 只允许 1 个客机；多余连接直接断开
		multiplayer.multiplayer_peer.disconnect_peer(id)

func _on_peer_disconnected(id: int) -> void:
	if not is_host() or id != client_peer_id:
		return
	var was_active := game_active
	client_peer_id = 0
	client_sel = {"char_id": "", "yc_name": ""}
	host_rematch_ready = false
	client_rematch_ready = false
	client_lobby_ready = false
	remote_nick = LanProtocol.DEFAULT_NICK
	if was_active and not _ended and not finished:
		_end_for_disconnect("客机已断开，判客机负", 0)
	else:
		if finished:
			_ended = true
		_set_status("客机已断开")
		lobby_changed.emit()
	peer_lost.emit("客机已断开")

func _on_connected_to_server() -> void:
	if not is_client():
		return
	_rpc_hello.rpc_id(1, PROTOCOL_VERSION, local_nick)

func _on_connection_failed() -> void:
	if not is_client():
		return
	# 先清掉角色/peer 再通知 UI：选卡页收到 connection_failed 时会立刻刷新按钮状态，
	# 若此时 role 还是 "client"，会误显示“联机中”并把单机开始按钮保持禁用。
	_reset_peer_after_failure()
	_set_status("连接失败")
	connection_failed.emit("连接失败：请检查主机地址、防火墙与 UDP %d" % PORT)

func _on_server_disconnected() -> void:
	if not is_client() or _ended:
		return
	if finished:
		# 对局结果已出、双方还在终局页时主机退出：只禁用“再来一局”，不再改胜负/计分。
		_ended = true
		last_end_reason = "主机已断开"
		last_end_winner = -1
		_set_status("主机已断开")
		session_ended.emit("主机已断开", -1)
		peer_lost.emit("主机已断开")
		return
	# 断线方判负：主机掉线 = 客机胜（本地 winner=0）。大厅阶段尚未开局，
	# 只结束联机、不判胜负/不计分。
	if game_active:
		_end_for_disconnect("主机已断开，判主机负", 0)
	else:
		_end_for_disconnect("主机已断开，联机结束", -1)
	peer_lost.emit("主机已断开")

func _reset_peer_after_failure() -> void:
	if multiplayer != null and multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	_peer = null
	role = ""

func _end_for_disconnect(reason: String, local_winner: int) -> void:
	if _ended:
		return
	var was_active := game_active
	_ended = true
	game_active = false
	finished = true
	last_end_reason = reason
	last_end_winner = local_winner
	# 大厅阶段（尚未开局）的断线不记会话胜负；只有进行中的对局才判负计分。
	if was_active:
		if local_winner == 0:
			if is_host():
				host_wins += 1
			else:
				client_wins += 1
		elif local_winner == 1:
			if is_host():
				client_wins += 1
			else:
				host_wins += 1
	_set_status(reason)
	session_ended.emit(reason, local_winner)

func _set_status(text: String) -> void:
	_status = text
	status_changed.emit(text)

func status_text() -> String:
	return _status

# ---------------- RPC：握手 / 大厅 ----------------

@rpc("any_peer", "call_remote", "reliable")
func _rpc_hello(version: int, nick: String) -> void:
	if not is_host():
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender <= 1 or sender != client_peer_id:
		return
	if version != PROTOCOL_VERSION:
		_rpc_reject.rpc_id(sender, "协议版本不一致（主机 %d / 客机 %d）" % [PROTOCOL_VERSION, version])
		return
	if not LanProtocol.valid_nickname(nick):
		_rpc_reject.rpc_id(sender, "昵称需 1–%d 个字符" % LanProtocol.NICK_MAX)
		return
	remote_nick = LanProtocol.normalize_nickname(nick)
	_rpc_hello_ack.rpc_id(sender, PROTOCOL_VERSION, local_nick, 1, host_wins, client_wins)
	_set_status("已连接（主机）· 客机：%s" % remote_nick)
	peer_ready.emit()
	_broadcast_lobby()

@rpc("authority", "call_remote", "reliable")
func _rpc_hello_ack(version: int, host_nick: String, _client_index: int,
		host_score: int, client_score: int) -> void:
	if not is_client():
		return
	if version != PROTOCOL_VERSION:
		_reset_peer_after_failure()
		connection_failed.emit("协议版本不一致（主机 %d / 客机 %d）" % [version, PROTOCOL_VERSION])
		return
	remote_nick = LanProtocol.normalize_nickname(host_nick)
	local_index = 1
	host_wins = host_score
	client_wins = client_score
	_set_status("已连接（客机）· 主机：%s" % remote_nick)
	peer_ready.emit()

@rpc("authority", "call_remote", "reliable")
func _rpc_reject(reason: String) -> void:
	# 与连接失败同口径：先清 peer/role，再通知 UI，避免选卡页残留“联机中”状态。
	_reset_peer_after_failure()
	_set_status(reason)
	connection_failed.emit(reason)

func enter_lobby() -> void:
	if not is_client():
		return
	if multiplayer.multiplayer_peer != null \
			and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_rpc_lobby_enter.rpc_id(1)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_lobby_enter() -> void:
	if not is_host():
		return
	if multiplayer.get_remote_sender_id() != client_peer_id:
		return
	client_lobby_ready = true
	_broadcast_lobby()

func set_local_selection(char_id: String, yc_name: String) -> void:
	if role == "" or not LanProtocol.valid_selection(char_id, yc_name):
		return
	if is_host():
		host_sel = {"char_id": char_id, "yc_name": yc_name}
		_broadcast_lobby()
	else:
		client_sel = {"char_id": char_id, "yc_name": yc_name}
		if multiplayer.multiplayer_peer != null \
				and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			_rpc_lobby_select.rpc_id(1, char_id, yc_name)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_lobby_select(char_id: String, yc_name: String) -> void:
	if not is_host():
		return
	if multiplayer.get_remote_sender_id() != client_peer_id:
		return
	if not LanProtocol.valid_selection(char_id, yc_name):
		return
	client_sel = {"char_id": char_id, "yc_name": yc_name}
	_broadcast_lobby()

func _broadcast_lobby() -> void:
	if not is_host():
		return
	var state := {
		"version": PROTOCOL_VERSION,
		"host_char_id": str(host_sel.char_id), "host_yc_name": str(host_sel.yc_name),
		"client_char_id": str(client_sel.char_id), "client_yc_name": str(client_sel.yc_name),
		"host_nick": local_nick, "client_nick": remote_nick,
		"host_ready": local_ready(), "client_ready": remote_ready(),
	}
	if client_peer_id != 0:
		_rpc_lobby_state.rpc_id(client_peer_id, state)
	lobby_changed.emit()

@rpc("authority", "call_remote", "reliable")
func _rpc_lobby_state(state: Dictionary) -> void:
	if not is_client():
		return
	if int(state.get("version", -1)) != PROTOCOL_VERSION:
		return
	host_sel = {"char_id": str(state.get("host_char_id", "")), "yc_name": str(state.get("host_yc_name", ""))}
	client_sel = {"char_id": str(state.get("client_char_id", "")), "yc_name": str(state.get("client_yc_name", ""))}
	remote_nick = str(state.get("host_nick", LanProtocol.DEFAULT_NICK))
	lobby_changed.emit()

func host_start() -> String:
	if not is_host():
		return "只有主机可以开始"
	if not can_host_start():
		if both_ready():
			return "客机正在返回选卡…"
		return "双方尚未完成角色/曜彩选择"
	var payload := {
		"version": PROTOCOL_VERSION,
		"char_ids": [str(host_sel.char_id), str(client_sel.char_id)],
		"yc_names": [str(host_sel.yc_name), str(client_sel.yc_name)],
		"nicks": [local_nick, remote_nick],
		"host_index": 0, "client_index": 1,
	}
	if not LanProtocol.payload_ok(payload):
		return "开局数据超过 64 KiB"
	_reset_for_game()
	if client_peer_id != 0:
		_rpc_start.rpc_id(client_peer_id, payload)
	game_active = true
	start_payload = payload
	game_start.emit(payload)
	return ""

func _reset_for_game() -> void:
	game_active = true
	finished = false
	_ended = false
	latest_snapshot = {}
	latest_snapshot_meta = {}
	latest_result = {}
	last_end_reason = ""
	last_end_winner = -2
	snapshot_revision = 0
	action_seq = 0
	last_send_error = ""
	host_rematch_ready = false
	client_rematch_ready = false
	client_lobby_ready = false
	start_payload = {}

@rpc("authority", "call_remote", "reliable")
func _rpc_start(payload: Dictionary) -> void:
	if not is_client():
		return
	if int(payload.get("version", -1)) != PROTOCOL_VERSION:
		connection_failed.emit("开局协议版本不一致")
		return
	_reset_for_game()
	start_payload = payload
	game_active = true
	game_start.emit(payload)

# ---------------- RPC：战斗消息 ----------------

func send_action(action: Dictionary) -> int:
	if not is_client() or not game_active:
		return 0
	action_seq += 1
	var payload := action.duplicate(true)
	payload["seq"] = action_seq
	_rpc_action.rpc_id(1, payload)
	return action_seq

@rpc("any_peer", "call_remote", "reliable")
func _rpc_action(action: Dictionary) -> void:
	if not is_host() or not game_active:
		return
	if multiplayer.get_remote_sender_id() != client_peer_id:
		return
	if not LanProtocol.payload_ok(action):
		send_action_ack(int(action.get("seq", 0)), false, "动作数据过大")
		return
	action_received.emit(action)

# 主机校验客机意图后回执：客机据此清除 pending，或在被拒绝时恢复输入。
func send_action_ack(seq: int, ok: bool, reason: String = "") -> void:
	if not is_host() or seq <= 0:
		return
	if client_peer_id != 0:
		_rpc_action_ack.rpc_id(client_peer_id, seq, ok, reason)

@rpc("authority", "call_remote", "reliable")
func _rpc_action_ack(seq: int, ok: bool, reason: String) -> void:
	if not is_client():
		return
	action_ack.emit(seq, ok, reason)

func send_snapshot(data: Dictionary, revision: int, meta: Dictionary = {}) -> bool:
	last_send_error = ""
	if not is_host() or not game_active:
		last_send_error = "会话未激活"
		return false
	if revision <= snapshot_revision:
		last_send_error = "快照版本过期"
		return false
	if not LanProtocol.payload_ok(data) or not LanProtocol.payload_ok(meta):
		last_send_error = "快照超过 64 KiB"
		push_error("LanSession: snapshot 超过 64 KiB")
		return false
	snapshot_revision = revision
	latest_snapshot = data
	latest_snapshot_meta = meta.duplicate(true)
	if client_peer_id != 0:
		_rpc_snapshot.rpc_id(client_peer_id, revision, data, meta)
	return true

@rpc("authority", "call_remote", "reliable")
func _rpc_snapshot(revision: int, data: Dictionary, meta: Dictionary) -> void:
	if not is_client() or revision <= snapshot_revision:
		return
	if not LanProtocol.payload_ok(data) or not LanProtocol.payload_ok(meta):
		return
	snapshot_revision = revision
	latest_snapshot = data
	latest_snapshot_meta = meta.duplicate(true)
	snapshot_received.emit(data, revision, meta)

func send_result(result: Dictionary) -> void:
	if not is_host():
		return
	if finished:
		return
	var payload := result.duplicate(true)
	payload["version"] = PROTOCOL_VERSION
	if not LanProtocol.payload_ok(payload):
		return
	if int(payload.get("winner", -1)) == 0:
		host_wins += 1
	elif int(payload.get("winner", -1)) == 1:
		client_wins += 1
	game_active = false
	finished = true
	latest_result = payload.duplicate(true)
	if client_peer_id != 0:
		_rpc_result.rpc_id(client_peer_id, payload)
	result_received.emit(payload)

@rpc("authority", "call_remote", "reliable")
func _rpc_result(result: Dictionary) -> void:
	if not is_client() or _ended or finished:
		return
	if int(result.get("version", -1)) != PROTOCOL_VERSION:
		return
	var winner := int(result.get("winner", -1))
	if winner == 0:
		host_wins += 1
	elif winner == 1:
		client_wins += 1
	game_active = false
	finished = true
	latest_result = result.duplicate(true)
	result_received.emit(result)

# ---------------- 再来一局 ----------------

func request_rematch() -> void:
	if role == "" or _ended or not finished or game_active:
		return
	if is_host():
		host_rematch_ready = true
		_broadcast_rematch()
		_maybe_start_rematch()
	else:
		_rpc_rematch_request.rpc_id(1)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_rematch_request() -> void:
	if not is_host() or _ended or not finished or game_active:
		return
	if multiplayer.get_remote_sender_id() != client_peer_id:
		return
	client_rematch_ready = true
	_broadcast_rematch()
	_maybe_start_rematch()

func _broadcast_rematch() -> void:
	if not is_host():
		return
	if client_peer_id != 0:
		_rpc_rematch_state.rpc_id(client_peer_id, host_rematch_ready, client_rematch_ready)
	rematch_state.emit(host_rematch_ready, client_rematch_ready)

@rpc("authority", "call_remote", "reliable")
func _rpc_rematch_state(host_ready: bool, client_ready: bool) -> void:
	if not is_client():
		return
	host_rematch_ready = host_ready
	client_rematch_ready = client_ready
	rematch_state.emit(host_ready, client_ready)

func _maybe_start_rematch() -> void:
	if not is_host() or client_peer_id == 0 or not host_rematch_ready or not client_rematch_ready:
		return
	host_rematch_ready = false
	client_rematch_ready = false
	client_lobby_ready = false
	if client_peer_id != 0:
		_rpc_rematch_go.rpc_id(client_peer_id)
	rematch_go.emit()

@rpc("authority", "call_remote", "reliable")
func _rpc_rematch_go() -> void:
	if not is_client():
		return
	rematch_go.emit()

func send_bye(reason: String) -> void:
	if role == "":
		return
	_rpc_bye.rpc(reason)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_bye(reason: String) -> void:
	if _ended:
		return
	_ended = true
	game_active = false
	last_end_reason = reason
	last_end_winner = -1
	_set_status(reason)
	session_ended.emit(reason, -1)

func close_session(reason: String = "") -> void:
	if reason != "":
		_set_status(reason)
	if multiplayer != null and multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	_peer = null
	role = ""
	game_active = false
	latest_snapshot = {}
	if current == self:
		current = null
	# 立即从 /root 摘除再延迟释放：queue_free 要到帧末才移除节点，若同一帧重新
	# ensure_current()，新节点会因重名被 Godot 改成 @Node@2，两端 RPC 节点路径随之失配。
	if is_inside_tree() and get_parent() != null:
		get_parent().remove_child(self)
	queue_free()
