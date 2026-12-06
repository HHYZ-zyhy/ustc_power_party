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
signal selection_preview_received(ids: Array, round_no: int, phase: String)
signal snapshot_received(snapshot: Dictionary, revision: int, meta: Dictionary)
signal result_received(result: Dictionary)
signal session_ended(reason: String, local_winner: int)
signal connection_failed(reason: String)
signal peer_lost(reason: String)
signal rematch_state(host_ready: bool, client_ready: bool)
signal rematch_go
signal countdown_started(seconds: float)
signal countdown_cancelled
# 战斗内暂停：paused=true 时弹出暂停层；local_ready/remote_ready 分别表示本地/对方
# 是否已点「继续游戏」。主机端由 PAUSE_STATE 广播驱动，客机端按主机状态映射。
signal pause_state_changed(paused: bool, local_ready: bool, remote_ready: bool)

const SESSION_NAME := "LanSession"
const PROTOCOL_VERSION := LanProtocol.VERSION
const PORT := LanProtocol.PORT
# 双方都点「准备」后统一等待 3 秒再开局；倒计时用真实时间，不受动画 time_scale 影响。
const READY_COUNTDOWN_SEC := 3.0
# 连接/握手看门狗：客机 20 秒内未完成 HELLO_ACK、或主机侧已连接但 15 秒内没收到
# HELLO，都视为连接失败并释放客机位，避免 UI 永久忙碌或沉默连接占住唯一客机槽。
const CONNECT_TIMEOUT_SEC := 20.0
const HANDSHAKE_TIMEOUT_SEC := 15.0
# 开局看门狗：START 已发出后客机必须在限定时间内回报战斗场景就绪（BATTLE_READY）。
# 客机场景加载失败/崩溃时主机不能永久停在“等客机就绪”，超时按断线判负收局。
const BATTLE_READY_TIMEOUT_SEC := 20.0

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
var handshake_done: bool = false
var client_battle_ready: bool = false
# 大厅「准备」按钮状态：选角合法后双方各自点击，两个都为 true 才开始 3 秒倒计时。
var host_click_ready: bool = false
var client_click_ready: bool = false
var countdown_active: bool = false
# 战斗内暂停状态（主机权威）：pause_active 期间双方冻结；两个 ready 都为 true 才恢复。
var pause_active: bool = false
var pause_host_ready: bool = false
var pause_client_ready: bool = false

var _peer: ENetMultiplayerPeer
var _status: String = "未连接"
var _ended: bool = false
var _wired: bool = false
var _connect_timer: Timer
var _handshake_timer: Timer
var _countdown_timer: Timer
var _battle_ready_timer: Timer

func _init() -> void:
	_connect_timer = _make_timer(CONNECT_TIMEOUT_SEC, _on_connect_timeout)
	_handshake_timer = _make_timer(HANDSHAKE_TIMEOUT_SEC, _on_handshake_timeout)
	_countdown_timer = _make_timer(READY_COUNTDOWN_SEC, _on_countdown_timeout)
	_countdown_timer.ignore_time_scale = true
	_battle_ready_timer = _make_timer(BATTLE_READY_TIMEOUT_SEC, _on_battle_ready_timeout)
	_battle_ready_timer.ignore_time_scale = true

func _make_timer(sec: float, cb: Callable) -> Timer:
	var t := Timer.new()
	t.one_shot = true
	t.wait_time = sec
	t.timeout.connect(cb)
	add_child(t)
	return t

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

# 大厅准备按钮：与“选角是否合法”分离。双方选角合法后仍要各自点一次准备。
func local_click_ready() -> bool:
	return host_click_ready if is_host() else client_click_ready

func remote_click_ready() -> bool:
	return client_click_ready if is_host() else host_click_ready

func both_click_ready() -> bool:
	return host_click_ready and client_click_ready

func can_click_ready() -> bool:
	if role == "" or _ended or game_active or countdown_active or not handshake_done:
		return false
	if not is_peer_connected():
		return false
	return local_ready()

# 主机开始条件：双方选角合法、都点了准备，且客机已经回到大厅（防止再来一局时
# START 抢在客机 select.tscn 绑定信号之前到达而被丢弃）。
func can_host_start() -> bool:
	return client_peer_id != 0 and both_ready() and both_click_ready() \
		and client_lobby_ready and not game_active and not _ended

func is_peer_connected() -> bool:
	if multiplayer == null or multiplayer.multiplayer_peer == null:
		return false
	return multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED

func has_ended() -> bool:
	return _ended

func can_rematch() -> bool:
	if role == "" or _ended or not finished:
		return false
	if is_host() and client_peer_id == 0:
		return false
	return is_peer_connected()

func host_game(nick: String, port: int = PORT) -> String:
	if role != "":
		return "已有联机会话"
	if not LanProtocol.valid_nickname(nick):
		return "昵称需 1–%d 个字符" % LanProtocol.NICK_MAX
	_stop_timers()
	handshake_done = false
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
	if addr.contains(":") and addr.contains("%"):
		return "暂不支持带 %zone 的 IPv6 地址，请改用双方可路由的全局 IPv6"
	if not LanProtocol.valid_ip(addr):
		return "请输入有效的 IPv4/IPv6 地址"
	_stop_timers()
	handshake_done = false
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
	# connect() 是非阻塞的；从发起连接到收到 HELLO_ACK 的整个阶段都算握手，
	# 不能只看 ENet 的 connected_to_server（它可能已连上但主机迟迟不回 HELLO_ACK）。
	_connect_timer.start()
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
		handshake_done = false
		# 新客机从干净的大厅状态开始：不能继承上一个连接的选角/就绪标记。
		client_sel = {"char_id": "", "yc_name": ""}
		_clear_ready_state()
		# 旧客机已不在，取消倒计时只清本地状态，不要把 CANCEL 发给刚接入的新连接。
		_cancel_countdown(false)
		client_lobby_ready = false
		client_battle_ready = false
		_handshake_timer.start()
		_set_status("客机已连接，等待握手…")
	else:
		# 只允许 1 个客机；多余连接直接断开
		multiplayer.multiplayer_peer.disconnect_peer(id)

func _on_peer_disconnected(id: int) -> void:
	if not is_host() or id != client_peer_id:
		return
	_handshake_timer.stop()
	handshake_done = false
	var was_active := game_active
	client_peer_id = 0
	client_sel = {"char_id": "", "yc_name": ""}
	host_rematch_ready = false
	client_rematch_ready = false
	_clear_ready_state()
	_cancel_countdown()
	client_lobby_ready = false
	client_battle_ready = false
	remote_nick = LanProtocol.DEFAULT_NICK
	if was_active and not _ended and not finished:
		_end_for_disconnect("客机已断开，判客机负", 0)
	else:
		if finished:
			_ended = true
			# 结果已出后客机断开：不再保留监听，避免旧会话接受新客机。
			_shutdown_peer()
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
		_shutdown_peer()
		# finished 已为 true：UI 解除暂停时不会再补应用暂存的旧快照。
		_clear_pause_and_emit()
		_set_status("主机已断开")
		session_ended.emit("主机已断开", -1)
		peer_lost.emit("主机已断开")
		return
	# 断线方判负：主机掉线 = 客机胜（本地 winner=0）。大厅阶段尚未开局，
	# 只结束联机、不判胜负/不计分。
	# 先让 _end_for_disconnect 置 finished/game_active 再清暂停，避免 UI 在暂停解除时
	# 把旧快照补应用回来，覆盖权威断线结果。
	if game_active:
		_end_for_disconnect("主机已断开，判主机负", 0)
	else:
		_end_for_disconnect("主机已断开，联机结束", -1)
	peer_lost.emit("主机已断开")

func _reset_peer_after_failure() -> void:
	# 先标记结束再关 peer：关 peer 可能同步触发 server_disconnected/peer_disconnected，
	# 若此时 _ended 仍为 false，会重复走断线判负/再发一次 session_ended。
	_ended = true
	_stop_timers()
	handshake_done = false
	_clear_ready_state()
	_stop_countdown_local()
	_shutdown_peer()
	role = ""

# 统一关闭 ENet：断线判负后不再保留监听 socket，避免“断线后仍可被新客机接上”
# 或被旧连接状态卡住；需要继续玩时由选卡页重新建房/加入。
func _shutdown_peer() -> void:
	_stop_timers()
	_stop_countdown_local()
	handshake_done = false
	if multiplayer != null and multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	_peer = null

func _stop_timers() -> void:
	if _connect_timer != null:
		_connect_timer.stop()
	if _handshake_timer != null:
		_handshake_timer.stop()
	if _battle_ready_timer != null:
		_battle_ready_timer.stop()

# 开局看门狗：客机迟迟不回报战斗场景就绪（加载失败/崩溃）时按断线判负，避免主机永久等待。
func _on_battle_ready_timeout() -> void:
	if not is_host() or not game_active or client_battle_ready or _ended:
		return
	_end_for_disconnect("客机未进入战斗场景（超时），判客机负", 0)
	peer_lost.emit("客机未进入战斗场景")

# 客机看门狗：从 create_client 到 HELLO_ACK 的整个握手阶段都算连接中。
func _on_connect_timeout() -> void:
	if not is_client() or handshake_done or _ended:
		return
	_reset_peer_after_failure()
	_set_status("连接超时")
	connection_failed.emit("连接超时：请检查主机地址、防火墙与 UDP %d" % PORT)

# 主机看门狗：ENet 已连上但迟迟不发 HELLO 的客机不能永久占用唯一客机位。
func _on_handshake_timeout() -> void:
	if not is_host() or client_peer_id == 0 or handshake_done or _ended:
		return
	var id := client_peer_id
	# 先释放客机位并通知 UI，再断开旧连接：清理期间若恰好有新客机接入，
	# 不能因为 client_peer_id 仍指向旧连接而把新客机误判为“多余连接”踢掉。
	_on_peer_disconnected(id)
	if multiplayer != null and multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.disconnect_peer(id)
	_set_status("客机握手超时，已断开")

# 客机本地不可恢复错误（连续快照恢复失败）：按断线收局并通知主机。
# 主机看到 peer 断开后按既有规则判客机负，避免主机继续等到 60 秒超时、
# 本地却已经显示“状态同步失败”的双方结果分裂。
func abort_local_sync(reason: String) -> void:
	if not is_client() or _ended or not game_active:
		return
	_end_for_disconnect(reason, 1)

func _end_for_disconnect(reason: String, local_winner: int) -> void:
	if _ended:
		return
	var was_active := game_active
	_ended = true
	game_active = false
	finished = true
	_clear_ready_state()
	_cancel_countdown(false)
	_clear_pause_and_emit()
	last_end_reason = reason
	last_end_winner = local_winner
	# 断线判负后立即停掉监听/连接；不保留旧 ENet 等待“重连”。
	_shutdown_peer()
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
	# 与其他主机 RPC 同口径：已开局/已结束的会话不再接受重复 HELLO，
	# 否则异常客机重发握手会重置昵称并重播 peer_ready 与大厅广播。
	if not is_host() or _ended or game_active or finished or handshake_done:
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
	handshake_done = true
	_handshake_timer.stop()
	_rpc_hello_ack.rpc_id(sender, PROTOCOL_VERSION, local_nick, 1, host_wins, client_wins)
	_set_status("已连接（主机）· 客机：%s" % remote_nick)
	peer_ready.emit()
	_broadcast_lobby()

@rpc("authority", "call_remote", "reliable")
func _rpc_hello_ack(version: int, host_nick: String, _client_index: int,
		host_score: int, client_score: int) -> void:
	if not is_client() or _ended or finished or handshake_done:
		return
	if version != PROTOCOL_VERSION:
		_reset_peer_after_failure()
		connection_failed.emit("协议版本不一致（主机 %d / 客机 %d）" % [version, PROTOCOL_VERSION])
		return
	remote_nick = LanProtocol.normalize_nickname(host_nick)
	local_index = 1
	host_wins = host_score
	client_wins = client_score
	handshake_done = true
	_connect_timer.stop()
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
	if not is_host() or not handshake_done or game_active or finished:
		return
	if multiplayer.get_remote_sender_id() != client_peer_id:
		return
	_on_client_lobby_enter()

# 客机进入大厅的纯状态处理（RPC 校验后调用；单测可直接调用，不依赖真实 peer）。
func _on_client_lobby_enter() -> void:
	client_lobby_ready = true
	# 客机每次（重新）进入大厅都要求重新点准备：清掉上一轮/上一次大厅可能残留的
	# 客机 READY，避免只有主机一方点击准备时因旧标记直接开始倒计时。
	client_click_ready = false
	if countdown_active:
		_cancel_countdown()
	_broadcast_lobby()
	_maybe_begin_countdown()

func set_local_selection(char_id: String, yc_name: String) -> void:
	if role == "" or not LanProtocol.valid_selection(char_id, yc_name):
		return
	if is_host():
		if str(host_sel.char_id) == char_id and str(host_sel.yc_name) == yc_name:
			return
		# 选角变化必须撤销准备，避免用“准备时看到的旧角色”开局。
		if host_click_ready:
			host_click_ready = false
			_cancel_countdown()
		host_sel = {"char_id": char_id, "yc_name": yc_name}
		_broadcast_lobby()
	else:
		if str(client_sel.char_id) == char_id and str(client_sel.yc_name) == yc_name:
			return
		if client_click_ready:
			client_click_ready = false
			if multiplayer.multiplayer_peer != null \
					and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
				_rpc_lobby_ready.rpc_id(1, false)
		client_sel = {"char_id": char_id, "yc_name": yc_name}
		if multiplayer.multiplayer_peer != null \
				and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			_rpc_lobby_select.rpc_id(1, char_id, yc_name)
		lobby_changed.emit()

@rpc("any_peer", "call_remote", "reliable")
func _rpc_lobby_select(char_id: String, yc_name: String) -> void:
	if not is_host() or not handshake_done or game_active or finished:
		return
	if multiplayer.get_remote_sender_id() != client_peer_id:
		return
	if not LanProtocol.valid_selection(char_id, yc_name):
		return
	if str(client_sel.char_id) == char_id and str(client_sel.yc_name) == yc_name:
		return
	if client_click_ready:
		client_click_ready = false
		_cancel_countdown()
	client_sel = {"char_id": char_id, "yc_name": yc_name}
	_broadcast_lobby()

# 大厅准备：双方选角合法后各自点击；主机收到客机 READY 后广播，
# 两个标记都为 true 时由主机启动 3 秒倒计时（客机同步显示）。
func set_local_click_ready(ready: bool) -> String:
	if role == "" or _ended:
		return "联机未就绪"
	if game_active:
		return "对局已开始"
	if countdown_active:
		return "倒计时中，即将开始"
	if ready and not local_ready():
		return "请先选择角色/曜彩骰"
	if ready and not handshake_done:
		return "正在与对手握手…"
	if ready and not is_peer_connected():
		return "对手尚未连接"
	if local_click_ready() == ready:
		return ""
	if is_host():
		host_click_ready = ready
		_broadcast_lobby()
		if ready:
			_maybe_begin_countdown()
	else:
		client_click_ready = ready
		if multiplayer.multiplayer_peer != null \
				and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			_rpc_lobby_ready.rpc_id(1, ready)
		lobby_changed.emit()
	return ""

@rpc("any_peer", "call_remote", "reliable")
func _rpc_lobby_ready(ready: bool) -> void:
	if not is_host() or not handshake_done or game_active or _ended or finished:
		return
	if multiplayer.get_remote_sender_id() != client_peer_id:
		return
	if countdown_active:
		return
	if ready and not LanProtocol.valid_selection(str(client_sel.char_id), str(client_sel.yc_name)):
		return
	client_click_ready = ready
	_broadcast_lobby()
	if ready:
		_maybe_begin_countdown()

func _broadcast_lobby() -> void:
	if not is_host():
		return
	var state := {
		"version": PROTOCOL_VERSION,
		"host_char_id": str(host_sel.char_id), "host_yc_name": str(host_sel.yc_name),
		"client_char_id": str(client_sel.char_id), "client_yc_name": str(client_sel.yc_name),
		"host_nick": local_nick, "client_nick": remote_nick,
		"host_ready": local_ready(), "client_ready": remote_ready(),
		"host_click_ready": host_click_ready, "client_click_ready": client_click_ready,
	}
	if client_peer_id != 0:
		_rpc_lobby_state.rpc_id(client_peer_id, state)
	lobby_changed.emit()

@rpc("authority", "call_remote", "reliable")
func _rpc_lobby_state(state: Dictionary) -> void:
	if not is_client() or _ended or game_active or finished:
		return
	var version: Variant = state.get("version", -1)
	if typeof(version) != TYPE_INT or int(version) != PROTOCOL_VERSION:
		return
	host_sel = {"char_id": str(state.get("host_char_id", "")), "yc_name": str(state.get("host_yc_name", ""))}
	client_sel = {"char_id": str(state.get("client_char_id", "")), "yc_name": str(state.get("client_yc_name", ""))}
	remote_nick = str(state.get("host_nick", LanProtocol.DEFAULT_NICK))
	if countdown_active:
		# 倒计时期间不采纳迟到/乱序的“未准备”状态，避免按钮/状态行回退。
		host_click_ready = true
		client_click_ready = true
	else:
		# bool() 对字典/数组会抛错（与快照 meta 同口径），只接受真正的布尔值。
		var h_ready: Variant = state.get("host_click_ready", false)
		var c_ready: Variant = state.get("client_click_ready", false)
		host_click_ready = bool(h_ready) if typeof(h_ready) == TYPE_BOOL else false
		client_click_ready = bool(c_ready) if typeof(c_ready) == TYPE_BOOL else false
	lobby_changed.emit()

# 双方都点了准备后，主机启动 3 秒倒计时；客机通过 RPC 同步开始显示。
func _can_begin_countdown() -> bool:
	return both_click_ready() and both_ready() and client_lobby_ready and client_peer_id != 0

func _maybe_begin_countdown() -> void:
	if not is_host() or countdown_active or game_active or _ended:
		return
	if not _can_begin_countdown():
		return
	countdown_active = true
	if _countdown_timer != null:
		_countdown_timer.start(READY_COUNTDOWN_SEC)
	if client_peer_id != 0:
		_rpc_countdown_start.rpc_id(client_peer_id, READY_COUNTDOWN_SEC)
	countdown_started.emit(READY_COUNTDOWN_SEC)
	lobby_changed.emit()

func _on_countdown_timeout() -> void:
	if not is_host() or not countdown_active or _ended:
		return
	if not can_host_start():
		_cancel_countdown()
		return
	# host_start 内的 _reset_for_game() 会停掉倒计时并清空准备标记，再发 START。
	var err := host_start()
	if err != "":
		_cancel_countdown()
		_set_status(err)
		lobby_changed.emit()

func _stop_countdown_local() -> void:
	countdown_active = false
	if _countdown_timer != null:
		_countdown_timer.stop()

# 准备标记成对清空：断线、换客机、开局、重赛、取消倒计时都走这里，避免漏清一半状态。
func _clear_ready_state() -> void:
	host_click_ready = false
	client_click_ready = false

# notify_client=false 用于开局/关闭会话，调用方随后会发 START 或断线结果；
# 其余撤销（选角变化、应用层取消）要同步通知客机收起倒计时。
func _cancel_countdown(notify_client: bool = true) -> void:
	var was_active := countdown_active
	_stop_countdown_local()
	if not was_active:
		return
	_clear_ready_state()
	if notify_client and is_host() and client_peer_id != 0:
		_rpc_countdown_cancel.rpc_id(client_peer_id)
	countdown_cancelled.emit()
	lobby_changed.emit()

@rpc("authority", "call_remote", "reliable")
func _rpc_countdown_start(seconds: float) -> void:
	if not is_client() or _ended or game_active or finished:
		return
	if not is_finite(seconds) or seconds <= 0.0 or seconds > 10.0:
		return
	countdown_active = true
	# 倒计时开始即代表双方都已准备，避免本地 READY 回包乱序时状态行短暂显示“未准备”。
	host_click_ready = true
	client_click_ready = true
	countdown_started.emit(seconds)
	lobby_changed.emit()

@rpc("authority", "call_remote", "reliable")
func _rpc_countdown_cancel() -> void:
	if not is_client() or _ended or game_active or finished:
		return
	if not countdown_active:
		return
	_stop_countdown_local()
	_clear_ready_state()
	countdown_cancelled.emit()
	lobby_changed.emit()

func host_start() -> String:
	if not is_host():
		return "只有主机可以开始"
	if game_active:
		return "对局已开始"
	if not both_click_ready():
		return "双方都点击准备后才能开始"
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
		# 客机进入战斗场景后必须回报 BATTLE_READY；超时按断线判负，避免主机永久等待。
		_battle_ready_timer.start()
	game_active = true
	start_payload = payload
	game_start.emit(payload)
	return ""

# 开局与重赛共用的对局状态清空（快照/结果/revision/动作序号/准备与就绪标记）。
# 原先两处各写一份，新增字段时容易漏清一边，故收敛到这里。
func _reset_round_state() -> void:
	finished = false
	_ended = false
	latest_snapshot = {}
	latest_snapshot_meta = {}
	latest_result = {}
	last_end_reason = ""
	last_end_winner = -2
	snapshot_revision = 0
	action_seq = 0
	host_rematch_ready = false
	client_rematch_ready = false
	_clear_ready_state()
	_stop_countdown_local()
	client_lobby_ready = false
	client_battle_ready = false
	_clear_pause_state()
	start_payload = {}
	if _battle_ready_timer != null:
		_battle_ready_timer.stop()

func _reset_for_game() -> void:
	_reset_round_state()
	game_active = true
	last_send_error = ""

@rpc("authority", "call_remote", "reliable")
func _rpc_start(payload: Dictionary) -> void:
	if not is_client() or _ended or finished:
		return
	var version: Variant = payload.get("version", -1)
	if typeof(version) != TYPE_INT or int(version) != PROTOCOL_VERSION:
		# 与握手拒绝同口径：清掉半开会话再通知选卡页，避免残留“联机中”状态。
		_reset_peer_after_failure()
		connection_failed.emit("开局协议版本不一致")
		return
	var chars: Variant = payload.get("char_ids", [])
	var ycs: Variant = payload.get("yc_names", [])
	if typeof(chars) != TYPE_ARRAY or typeof(ycs) != TYPE_ARRAY \
			or (chars as Array).size() != 2 or (ycs as Array).size() != 2 \
			or not LanProtocol.valid_selection(str((chars as Array)[0]), str((ycs as Array)[0])) \
			or not LanProtocol.valid_selection(str((chars as Array)[1]), str((ycs as Array)[1])):
		_reset_peer_after_failure()
		connection_failed.emit("开局数据无效")
		return
	_reset_for_game()
	start_payload = payload
	game_active = true
	game_start.emit(payload)

# ---------------- RPC：战斗消息 ----------------

# 客机战斗场景就绪：主机收到后才开始第一轮投骰，避免客机场景尚未挂好
# snapshot_received 时主机已经播完前几段动画，两端演出数量不一致。
func send_battle_ready() -> void:
	if not is_client() or not game_active:
		return
	_rpc_battle_ready.rpc_id(1)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_battle_ready() -> void:
	if not is_host() or not handshake_done or not game_active:
		return
	if multiplayer.get_remote_sender_id() != client_peer_id:
		return
	client_battle_ready = true
	if _battle_ready_timer != null:
		_battle_ready_timer.stop()

func send_action(action: Dictionary) -> int:
	# 暂停期间本端界面已冻结，不应再把意图发给主机（主机同样会回 ACK 拒绝）。
	if not is_client() or not game_active or pause_active:
		return 0
	action_seq += 1
	var payload := action.duplicate(true)
	payload["seq"] = action_seq
	# 本地先卡 64 KiB：超限包不应交给 ENet 分片后再等主机拒绝。
	if not LanProtocol.payload_ok(payload):
		last_send_error = "动作数据过大"
		return 0
	_rpc_action.rpc_id(1, payload)
	return action_seq

@rpc("any_peer", "call_remote", "reliable")
func _rpc_action(action: Dictionary) -> void:
	if not is_host() or not handshake_done or not game_active or finished:
		return
	if multiplayer.get_remote_sender_id() != client_peer_id:
		return
	# 暂停期间双方都冻结：再改权威状态会让两端画面/结算错位，统一回 ACK 拒绝，
	# 客机收到后恢复输入（与“阶段已变化”的拒绝同口径），不把动作排进主机编排。
	if pause_active:
		send_action_ack(LanProtocol.action_seq(action), false, "对局已暂停")
		return
	# 结构先校验再入队：seq/round/die_ids 的类型错误如果拖到 battle_ui 里 int()，
	# 会在主机编排协程中抛错并中断整局；这里统一回 ACK 拒绝，客机可重新操作。
	if not LanProtocol.valid_action(action):
		send_action_ack(LanProtocol.action_seq(action), false, "动作数据格式错误")
		return
	if not LanProtocol.payload_ok(action):
		send_action_ack(LanProtocol.action_seq(action), false, "动作数据过大")
		return
	action_received.emit(action)

# 战斗内实时选骰预览：双方在对手选骰过程中显示其实时合计。
# 仅 UI 提示，不参与权威结算；主机仍以 ACTION 里的完整 die_ids 校验提交。
func send_selection_preview(ids: Array, round_no: int, phase: String) -> void:
	if role == "" or _ended or finished or not handshake_done or not game_active:
		return
	if pause_active:
		return
	if round_no <= 0 or not is_peer_connected():
		return
	if phase != "attack" and phase != "defense":
		return
	var clean: Array = LanProtocol.valid_preview_ids(ids)
	if is_host():
		if client_peer_id == 0:
			return
		_rpc_selection_preview.rpc_id(client_peer_id, clean, round_no, phase)
	else:
		_rpc_selection_preview.rpc_id(1, clean, round_no, phase)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_selection_preview(ids: Array, round_no: int, phase: String) -> void:
	if _ended or finished or not handshake_done or not game_active:
		return
	# 暂停期间双方骰行都冻结，迟到的预览包直接丢弃，避免暂停层下继续跳动合计。
	if pause_active:
		return
	if round_no <= 0 or (phase != "attack" and phase != "defense"):
		return
	var sender := multiplayer.get_remote_sender_id()
	if is_host():
		if sender != client_peer_id:
			return
	elif sender != 1:
		return
	selection_preview_received.emit(LanProtocol.valid_preview_ids(ids), round_no, phase)

# ---------------- RPC：战斗内暂停 ----------------
# 客机请求暂停；主机收到后统一开始并广播，避免客机单方面冻结。
func request_pause() -> void:
	if not is_client() or _ended or finished or not handshake_done or not game_active:
		return
	if pause_active or not is_peer_connected():
		return
	_rpc_pause_request.rpc_id(1)

# 主机暂停入口：立即广播给客机；若已暂停则只重发当前状态（重复点击/迟到请求）。
func send_pause() -> void:
	if not is_host() or _ended or finished or not handshake_done or not game_active:
		return
	if not pause_active:
		pause_active = true
		pause_host_ready = false
		pause_client_ready = false
		_broadcast_pause_state(true, false, false)
	else:
		_broadcast_pause_state(true, pause_host_ready, pause_client_ready)
	_emit_pause_state()

# 点击「继续游戏」：主机/客机各自记录 ready；主机在两个 ready 都到齐后广播恢复。
func send_pause_ready() -> void:
	if _ended or finished or not game_active or not pause_active or not handshake_done:
		return
	if is_host():
		if pause_host_ready:
			return
		pause_host_ready = true
		if pause_client_ready:
			_resume_pause()
		else:
			_broadcast_pause_state(true, true, false)
			_emit_pause_state()
	elif is_client():
		if pause_client_ready:
			return
		# 只有 RPC 真的发出去才记 ready：未连接时置位会让主机永远等不到恢复。
		if not is_peer_connected():
			return
		pause_client_ready = true
		_rpc_pause_ready.rpc_id(1)
		_emit_pause_state()

func _resume_pause() -> void:
	pause_active = false
	pause_host_ready = false
	pause_client_ready = false
	_broadcast_pause_state(false, false, false)
	_emit_pause_state()

func _broadcast_pause_state(paused: bool, host_ready: bool, client_ready: bool) -> void:
	if client_peer_id != 0 and is_peer_connected():
		_rpc_pause_state.rpc_id(client_peer_id, paused, host_ready, client_ready)

func _clear_pause_state() -> void:
	pause_active = false
	pause_host_ready = false
	pause_client_ready = false

# 出结果/断线时收掉暂停层：界面只认 pause_state_changed(paused=false)，
# 不清状态的话战绩页/断线提示会被暂停面板盖住，双方也会永远停在暂停态。
func _clear_pause_and_emit() -> void:
	if not pause_active:
		return
	_clear_pause_state()
	_emit_pause_state()

func _emit_pause_state() -> void:
	if is_client():
		pause_state_changed.emit(pause_active, pause_client_ready, pause_host_ready)
	else:
		pause_state_changed.emit(pause_active, pause_host_ready, pause_client_ready)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_pause_request() -> void:
	if not is_host() or _ended or finished or not handshake_done or not game_active:
		return
	var sender := 0
	if multiplayer != null:
		sender = multiplayer.get_remote_sender_id()
	if sender != client_peer_id:
		return
	# 置标志 + 广播 + emit 与 send_pause() 完全相同，统一走主机暂停入口，避免两处漏改。
	send_pause()

@rpc("any_peer", "call_remote", "reliable")
func _rpc_pause_ready() -> void:
	if not is_host() or _ended or finished or not handshake_done or not game_active \
			or not pause_active:
		return
	var sender := 0
	if multiplayer != null:
		sender = multiplayer.get_remote_sender_id()
	if sender != client_peer_id:
		return
	if pause_client_ready:
		return
	pause_client_ready = true
	if pause_host_ready:
		_resume_pause()
	else:
		_broadcast_pause_state(true, false, true)
		_emit_pause_state()

@rpc("authority", "call_remote", "reliable")
func _rpc_pause_state(paused: Variant, host_ready: Variant, client_ready: Variant) -> void:
	if not is_client() or _ended or finished or not game_active or not handshake_done:
		return
	if typeof(paused) != TYPE_BOOL or typeof(host_ready) != TYPE_BOOL \
			or typeof(client_ready) != TYPE_BOOL:
		return
	pause_active = bool(paused)
	pause_host_ready = bool(host_ready)
	pause_client_ready = bool(client_ready)
	_emit_pause_state()

# 主机校验客机意图后回执：客机据此清除 pending，或在被拒绝时恢复输入。
func send_action_ack(seq: int, ok: bool, reason: String = "") -> void:
	if not is_host() or seq <= 0:
		return
	if client_peer_id != 0:
		_rpc_action_ack.rpc_id(client_peer_id, seq, ok, reason)

@rpc("authority", "call_remote", "reliable")
func _rpc_action_ack(seq: int, ok: bool, reason: String) -> void:
	if not is_client() or _ended or finished:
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
	if not is_client() or _ended or finished:
		return
	if revision <= snapshot_revision:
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
	# 与 _rpc_result 同口径：winner 会被战斗页直接读取，坏包不能让 int(字典) 在这里抛错。
	var winner_v: Variant = payload.get("winner", -1)
	if typeof(winner_v) != TYPE_INT:
		return
	var result_winner := int(winner_v)
	# 与客机 _rpc_result 同口径：非法 winner/reason 不能先把主机会话标成 finished，
	# 否则客机拒收 RESULT，两边一个已结束、一个还在等。
	if result_winner < -1 or result_winner > 1:
		return
	if typeof(payload.get("reason", "")) != TYPE_STRING:
		return
	if result_winner == 0:
		host_wins += 1
	elif result_winner == 1:
		client_wins += 1
	# 先计分再回填，latest_result/RESULT 里的 score 与会话统计保持一致。
	payload["score"] = [host_wins, client_wins]
	game_active = false
	finished = true
	latest_result = payload.duplicate(true)
	# 结果已出：暂停层最后解除；先置 finished，让客机 UI 在 paused=false 回调里
	# 看到会话已结束，不再补应用暂停期间暂存的旧快照。
	_clear_pause_and_emit()
	if client_peer_id != 0:
		_rpc_result.rpc_id(client_peer_id, payload)
	result_received.emit(payload)

@rpc("authority", "call_remote", "reliable")
func _rpc_result(result: Dictionary) -> void:
	if not is_client() or _ended or finished:
		return
	var version: Variant = result.get("version", -1)
	if typeof(version) != TYPE_INT or int(version) != PROTOCOL_VERSION:
		return
	# winner/reason 会被战斗页直接读取：先验类型，坏包不能让 int()/str() 在 UI 路径抛错。
	var winner_v: Variant = result.get("winner", -1)
	if typeof(winner_v) != TYPE_INT:
		return
	var winner := int(winner_v)
	if winner < -1 or winner > 1:
		return
	if typeof(result.get("reason", "")) != TYPE_STRING:
		return
	# 比分以主机 RESULT 里的 score 为准（主机是会话计分的权威）；旧包没有 score 时
	# 才按 winner 本地累加，避免客机在漏掉上一局结果时与主机比分长期不一致。
	var synced := false
	var score: Variant = result.get("score", [])
	if typeof(score) == TYPE_ARRAY and (score as Array).size() == 2 \
			and _score_value_ok((score as Array)[0]) and _score_value_ok((score as Array)[1]):
		host_wins = int((score as Array)[0])
		client_wins = int((score as Array)[1])
		synced = true
	if not synced:
		if winner == 0:
			host_wins += 1
		elif winner == 1:
			client_wins += 1
	game_active = false
	finished = true
	_clear_pause_and_emit()
	latest_result = result.duplicate(true)
	result_received.emit(result)

func _score_value_ok(v: Variant) -> bool:
	if typeof(v) == TYPE_INT:
		return int(v) >= 0
	if typeof(v) == TYPE_FLOAT:
		var f := float(v)
		return is_finite(f) and f >= 0.0
	return false

# ---------------- 再来一局 ----------------

func request_rematch() -> void:
	if not can_rematch():
		return
	if is_host():
		host_rematch_ready = true
		_broadcast_rematch()
		_maybe_start_rematch()
	else:
		_rpc_rematch_request.rpc_id(1)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_rematch_request() -> void:
	if not is_host() or not handshake_done or _ended or not finished or game_active:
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
	if not is_client() or _ended:
		return
	host_rematch_ready = host_ready
	client_rematch_ready = client_ready
	rematch_state.emit(host_ready, client_ready)

func _maybe_start_rematch() -> void:
	if not is_host() or client_peer_id == 0 or not host_rematch_ready or not client_rematch_ready:
		return
	_prepare_rematch_lobby()
	if client_peer_id != 0:
		_rpc_rematch_go.rpc_id(client_peer_id)
	rematch_go.emit()

# 双方确认再来一局后回到选卡页：清空上一局的选角/状态，防止主机在客机新选择
# 尚未送达时用旧 client_sel 直接开局；比分保留。
func _prepare_rematch_lobby() -> void:
	_reset_round_state()
	game_active = false
	host_sel = {"char_id": "", "yc_name": ""}
	client_sel = {"char_id": "", "yc_name": ""}

@rpc("authority", "call_remote", "reliable")
func _rpc_rematch_go() -> void:
	if not is_client() or _ended:
		return
	_prepare_rematch_lobby()
	rematch_go.emit()

func close_session(reason: String = "") -> void:
	if is_queued_for_deletion():
		return
	# 与 reset 同理：先结束标记，避免 _shutdown_peer() 触发的断线信号在本会话
	# 正在关闭时又走一次 session_ended。
	_ended = true
	if reason != "":
		_set_status(reason)
	_shutdown_peer()
	role = ""
	game_active = false
	_clear_pause_state()
	latest_snapshot = {}
	if current == self:
		current = null
	# 立即从 /root 摘除再延迟释放：queue_free 要到帧末才移除节点，若同一帧重新
	# ensure_current()，新节点会因重名被 Godot 改成 @Node@2，两端 RPC 节点路径随之失配。
	if is_inside_tree() and get_parent() != null:
		get_parent().remove_child(self)
	queue_free()
