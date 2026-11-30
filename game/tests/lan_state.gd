extends SceneTree

# 局域网快照层单测：Battle.snapshot()/restore_snapshot() 的字段完整性、
# Die 引用一致性、客机视图置换、非法快照原子性。无网络、无 UI。

var _checks: int = 0
var _fails: int = 0

func _check(name: String, cond: bool, detail: String = "") -> void:
	_checks += 1
	if cond:
		return
	_fails += 1
	print("LAN_STATE_FAIL ", name, " ", detail)

func _init() -> void:
	_check("昵称去空白", LanProtocol.normalize_nickname("  小明  ") == "小明")
	_check("空昵称回退", LanProtocol.normalize_nickname("   ") == LanProtocol.DEFAULT_NICK)
	_check("昵称上限", LanProtocol.valid_nickname("1234567890123456")
		and not LanProtocol.valid_nickname("12345678901234567"))
	_check("IPv4 合法", LanProtocol.valid_ip("127.0.0.1"))
	_check("IPv6 合法", LanProtocol.valid_ip("::1"))
	_check("IPv6 方括号", LanProtocol.normalize_ip("[::1]") == "::1" and LanProtocol.valid_ip("[::1]"))
	_check("非法地址", not LanProtocol.valid_ip("localhost") and not LanProtocol.valid_ip("")
		and not LanProtocol.valid_ip("*"))
	_check("选角校验", LanProtocol.valid_selection("physics", "网络渗透")
		and not LanProtocol.valid_selection("physics", "不存在的曜彩"))
	_check("同角色同曜彩合法", LanProtocol.valid_selection("physics", "网络渗透"))
	_check("64KiB 上限", LanProtocol.payload_ok({"x": 1})
		and not LanProtocol.payload_ok({"x": "a".repeat(LanProtocol.MAX_PACKET_BYTES)}))
	var b := _make_state()
	var snap := b.snapshot()
	_check("snapshot 版本", int(snap.get("version", -1)) == Battle.SNAPSHOT_VERSION)
	_check("snapshot 大小 <64KiB", LanProtocol.payload_ok(snap), str(LanProtocol.payload_bytes(snap)))

	var b2 := Battle.new()
	_check("round-trip 成功", b2.restore_snapshot(snap, 0))
	_check("round-trip 快照一致", var_to_str(b2.snapshot()) == var_to_str(snap))
	_check("Die 选择引用一致", b2.players[0].sel[0] == b2.players[0].dice[0] \
		or b2.players[0].sel[0] in b2.players[0].dice)
	_check("ctx sel 引用一致", b2._ctx_a.sel[0] in b2.players[0].dice)

	var b3 := Battle.new()
	_check("view 置换成功", b3.restore_snapshot(snap, 1))
	_check("view 角色互换", str(b3.players[0].char_id) == str(b.players[1].char_id) \
		and str(b3.players[1].char_id) == str(b.players[0].char_id))
	_check("view 攻守互换", b3.attacker == 1 - b.attacker, "%d/%d" % [b3.attacker, b.attacker])
	_check("view 统计互换", int(b3.stats[0].dmg_taken) == int(b.stats[1].dmg_taken))
	_check("view 日志换位", var_to_str(b3.log) == var_to_str(_swap_logs(b.log)))
	_check("view Die 选择", b3.players[0].sel[0] in b3.players[0].dice)

	# round_close 后曜彩骰已从 dice 移除，但 sel/ctx 仍可能引用它；快照必须保留。
	var b4 := _make_state()
	b4.settle()
	_check("settle 成功", b4._settled)
	_check("round_close 成功", b4.round_close())
	var snap4 := b4.snapshot()
	var b5 := Battle.new()
	_check("闭回合快照恢复", b5.restore_snapshot(snap4, 0))
	_check("闭回合保留残留曜彩选择", _has_yaocai_in_sel(b5.players[0]) \
		or _has_yaocai_in_sel(b5.players[1]))

	# 非法快照必须不改变当前状态（原子性）。
	var before := var_to_str(b5.snapshot())
	var bad := b5.snapshot().duplicate(true)
	bad["version"] = 999
	_check("拒绝错误版本", not b5.restore_snapshot(bad, 0))
	_check("错误版本不污染状态", var_to_str(b5.snapshot()) == before)
	var bad2 := b5.snapshot().duplicate(true)
	bad2["dice"].append((bad2["dice"][0] as Dictionary).duplicate(true))
	_check("拒绝重复 Die id", not b5.restore_snapshot(bad2, 0))
	_check("重复 id 不污染状态", var_to_str(b5.snapshot()) == before)
	var bad3 := b5.snapshot().duplicate(true)
	bad3["players"][0]["char_id"] = "bogus"
	_check("拒绝非法角色", not b5.restore_snapshot(bad3, 0))
	_check("非法角色不污染状态", var_to_str(b5.snapshot()) == before)

	# 断线计分口径：大厅（未开局）断线不计会话胜负；进行中对局断线才判负。
	var lobby_s := LanSession.new()
	lobby_s.role = "host"
	lobby_s.game_active = false
	lobby_s._end_for_disconnect("测试大厅断线", 0)
	_check("大厅断线不计分", lobby_s.host_wins == 0 and lobby_s.client_wins == 0)
	_check("大厅断线结束会话", lobby_s.finished and lobby_s._ended and not lobby_s.game_active)
	var game_s := LanSession.new()
	game_s.role = "host"
	game_s.game_active = true
	game_s._end_for_disconnect("测试对局断线", 0)
	_check("对局断线计分", game_s.host_wins == 1 and game_s.client_wins == 0)
	var no_peer_s := LanSession.new()
	no_peer_s.role = "host"
	no_peer_s.finished = true
	_check("无客机不可再来一局", not no_peer_s.can_rematch())
	no_peer_s.host_sel = {"char_id": "physics", "yc_name": "网络渗透"}
	no_peer_s.client_sel = {"char_id": "life", "yc_name": "实验防护"}
	no_peer_s.client_lobby_ready = true
	_check("无客机不可开始", not no_peer_s.can_host_start())
	# 断线方判负：主机掉线时客机本地应胜；客机掉线时主机本地应胜。
	var client_lost_host := LanSession.new()
	client_lost_host.role = "client"
	client_lost_host.game_active = true
	client_lost_host._on_server_disconnected()
	_check("主机掉线判客机胜", client_lost_host.client_wins == 1 and client_lost_host.host_wins == 0)
	_check("主机掉线结束会话", client_lost_host.finished and client_lost_host._ended)
	var host_lost_client := LanSession.new()
	host_lost_client.role = "host"
	host_lost_client.client_peer_id = 7
	host_lost_client.game_active = true
	host_lost_client._on_peer_disconnected(7)
	_check("客机掉线判主机胜", host_lost_client.host_wins == 1 and host_lost_client.client_wins == 0)
	_check("客机掉线结束会话", host_lost_client.finished and host_lost_client._ended)
	var lobby_lost_client := LanSession.new()
	lobby_lost_client.role = "client"
	lobby_lost_client.game_active = false
	lobby_lost_client._on_server_disconnected()
	_check("大厅主机掉线不判胜负", lobby_lost_client.last_end_winner == -1
		and lobby_lost_client.host_wins == 0 and lobby_lost_client.client_wins == 0)
	_check("大厅主机掉线结束会话", lobby_lost_client.finished and lobby_lost_client._ended)
	var finished_s := LanSession.new()
	finished_s.role = "client"
	finished_s.finished = true
	finished_s.host_wins = 1
	finished_s.client_wins = 1
	var ended_seen := {"winner": -99}
	finished_s.session_ended.connect(
		func(_reason: String, winner: int) -> void:
			ended_seen["winner"] = winner
	)
	finished_s._on_server_disconnected()
	_check("终局后主机断开不记分", finished_s.host_wins == 1 and finished_s.client_wins == 1
		and ended_seen["winner"] == -1)
	lobby_s.free()
	game_s.free()
	no_peer_s.free()
	client_lost_host.free()
	host_lost_client.free()
	lobby_lost_client.free()
	finished_s.free()

	# 会话生命周期：同一帧 close + ensure 必须继续占用固定的 /root/LanSession，
	# 否则 Godot 会重命名新节点，两端 RPC 节点路径失配。
	# 先等一帧让 SceneTree 真正进入树，_init 阶段 root 尚未完成进入。
	await process_frame
	var root_s := LanSession.ensure_current(self)
	_check("会话节点固定名", root_s.name == LanSession.SESSION_NAME)
	root_s.role = "client"
	root_s.finished = true
	root_s.close_session()
	var root_s2 := LanSession.ensure_current(self)
	_check("同帧重建仍为固定名", root_s2.name == LanSession.SESSION_NAME and root_s2 != root_s)
	_check("重建会话无残留角色", root_s2.role == "" and not root_s2.finished)
	var fail_s := LanSession.ensure_current(self)
	fail_s.role = "client"
	var seen := {"role": "unset"}
	fail_s.connection_failed.connect(
		func(_reason: String) -> void:
			seen["role"] = fail_s.role
	)
	fail_s._on_connection_failed()
	_check("连接失败通知前已清角色", seen["role"] == "" and fail_s.role == "",
		"seen=%s role=%s" % [seen["role"], fail_s.role])
	fail_s.close_session()
	root_s2.close_session()

	print("LAN_STATE %s checks=%d fails=%d" % ["OK" if _fails == 0 else "FAIL", _checks, _fails])
	quit(0 if _fails == 0 else 1)

func _make_state() -> Battle:
	var b := Battle.new()
	if not b.setup(["physics", "life"], ["网络渗透", "实验防护"], GameRng.new()):
		_check("setup", false)
		return b
	b.attacker = 0
	b.round_open()
	b.roll_phase(0)
	b.roll_phase(1)
	for i in range(b.players[0].dice.size()):
		b.players[0].dice[i].value = i + 1
	for i in range(b.players[1].dice.size()):
		b.players[1].dice[i].value = i + 1
	# 加入一颗真实曜彩骰并让它占选骰名额
	var yc := Die.new()
	yc.sides = 6
	yc.yaocai = "网络渗透"
	yc.face = 0
	yc.value = int(GameData.YAOCAI[yc.yaocai].faces[0].points)
	b.players[0].dice.append(yc)
	var atk_need: int = b.selection_count(0, "attack")
	var atk_sel: Array = b.players[0].dice.slice(0, atk_need)
	if not atk_sel.has(yc):
		atk_sel[atk_sel.size() - 1] = yc
	_check("攻击 commit", b.commit_selection(0, "attack", atk_sel))
	var def_need: int = b.selection_count(1, "defense")
	_check("防御 commit", b.commit_selection(1, "defense", b.players[1].dice.slice(0, def_need)))
	b.players[0].strength = [{"n": 2, "expire": -1}, {"n": 3, "expire": b.round + 1}]
	b.players[0].toughness = 1
	b.players[0].thorns = 2
	b.players[0].poison = 1
	b.players[0].counter_pending = true
	b.players[1].field = true
	b.players[1].unyielding_used = true
	return b

func _has_yaocai_in_sel(p: Dictionary) -> bool:
	for d in p.sel:
		if d.is_yaocai():
			return true
	return false

func _swap_logs(lines: Array) -> Array:
	var out: Array = []
	for line in lines:
		var s := str(line)
		s = s.replace("player0", "__P0__").replace("player1", "player0").replace("__P0__", "player1")
		s = s.replace("p0", "__p0__").replace("p1", "p0").replace("__p0__", "p1")
		out.append(s)
	return out
