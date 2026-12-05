extends SceneTree

# 局域网快照层单测：Battle.snapshot()/restore_snapshot() 的字段完整性、
# Die 引用一致性、客机视图置换、非法快照原子性。无网络、无 UI。

# 只记录主机发出的 ACK（不回真实 RPC），用于验证“暂停期间动作包被拒绝且回了拒绝 ACK”。
class AckSpySession extends LanSession:
	var acks: Array = []
	func send_action_ack(seq: int, ok: bool, reason: String = "") -> void:
		acks.append([seq, ok, reason])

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
		and not LanProtocol.valid_ip("*") and not LanProtocol.valid_ip("fe80::1%12"))
	_check("选角校验", LanProtocol.valid_selection("physics", "网络渗透")
		and not LanProtocol.valid_selection("physics", "不存在的曜彩"))
	_check("同角色同曜彩合法", LanProtocol.valid_selection("physics", "网络渗透"))
	_check("有曜彩角色不可空曜彩", not LanProtocol.valid_selection("physics", "")
		and LanProtocol.valid_selection("chem", ""))
	_check("64KiB 上限", LanProtocol.payload_ok({"x": 1})
		and not LanProtocol.payload_ok({"x": "a".repeat(LanProtocol.MAX_PACKET_BYTES)}))
	# 实时选骰预览只接受正整数 id，去重/限长；UI 提示不参与结算
	_check("选骰预览过滤", LanProtocol.valid_preview_ids([1, "x", 2, 2, -3, 0]) == [1, 2])
	_check("选骰预览上限", LanProtocol.valid_preview_ids(range(1, 30)).size() == 16)
	_check("选骰预览类型", LanProtocol.valid_preview_ids("bad").is_empty()
		and LanProtocol.valid_preview_ids(null).is_empty())
	# 战斗意图结构校验：seq/type/phase/round 类型不对时主机必须回 ACK 拒绝，
	# 不能让 int() 在主机编排协程里抛错（2026-12-05 加固）。
	var act_ok := {"seq": 3, "type": LanProtocol.ACTION_COMMIT,
		"phase": "attack", "round": 2, "die_ids": [4, 5]}
	_check("动作结构合法", LanProtocol.valid_action(act_ok))
	_check("动作 seq 必须正整数", not LanProtocol.valid_action(
		{"seq": 0, "type": LanProtocol.ACTION_COMMIT, "phase": "attack", "round": 2}))
	_check("动作 type 必须字符串", not LanProtocol.valid_action(
		{"seq": 1, "type": {}, "phase": "attack", "round": 2}))
	_check("动作 phase 必须字符串", not LanProtocol.valid_action(
		{"seq": 1, "type": LanProtocol.ACTION_COMMIT, "phase": 2, "round": 2}))
	_check("动作 round 必须整数", not LanProtocol.valid_action(
		{"seq": 1, "type": LanProtocol.ACTION_COMMIT, "phase": "attack", "round": 2.5}))
	_check("动作 die_ids 必须整数数组", not LanProtocol.valid_action(
		{"seq": 1, "type": LanProtocol.ACTION_REROLL, "phase": "attack", "round": 2,
		 "die_ids": [1, "x"]}))
	_check("动作缺 die_ids 合法", LanProtocol.valid_action(
		{"seq": 1, "type": LanProtocol.ACTION_YAOCAI, "phase": "attack", "round": 2}))
	_check("动作 seq 安全提取", LanProtocol.action_seq({"seq": 9}) == 9
		and LanProtocol.action_seq({"seq": {}}) == 0
		and LanProtocol.action_seq("bad") == 0)
	# 主机地址文案必须同时给出 IPv4 与公网 IPv6 分组（具体地址随机器/网卡变化）
	var addr_text := LanUi.host_addresses_text()
	_check("主机地址分组", addr_text.contains("IPv4（局域网）") and addr_text.contains("公网 IPv6"))
	var b := _make_state()
	_check("伤害事件", b.hits.size() == 1 and int(b.hits[0].amount) == 4)
	_check("回血事件", b.heals.size() == 1 and int(b.heals[0].amount) == 2)
	# 战报核心格式：伤害记录实际掉血与来源/类型，回血记录实际回血量；客机视图随后整体换位
	_check("战报伤害条目", _has_log(b.log, "dmg dealer player1 target player0 amount 4 kind main"))
	_check("战报回血条目", _has_log(b.log, "heal target player0 amount 2 kind heal"))
	var cap_battle := Battle.new()
	for i in range(Battle.LOG_MAX + 12):
		cap_battle._append_log("dmg dealer player0 target player1 amount %d kind main" % (i + 1))
	_check("战报上限", cap_battle.log.size() == Battle.LOG_MAX)
	_check("战报上限保留最新", str(cap_battle.log[-1]).contains("amount %d " % (Battle.LOG_MAX + 12))
		and str(cap_battle.log[0]).contains("amount 13 "))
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
	_check("view 伤害事件换位", int(b3.hits[0].target) == 1 - int(b.hits[0].target))
	_check("view 回血事件换位", int(b3.heals[0].target) == 1 - int(b.heals[0].target))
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
	# 骰面本身合法、但玩家行非法：旧实现会先改现有 Die 再拒绝，必须保持原子
	var bad4 := b5.snapshot().duplicate(true)
	_check("构造合法骰面变更", _bump_die_value(bad4))
	bad4["players"][0]["char_id"] = "bogus"
	_check("拒绝“骰面合法+玩家非法”", not b5.restore_snapshot(bad4, 0))
	_check("骰面不被坏快照改写", var_to_str(b5.snapshot()) == before)
	# ctx 非法同样要在写 Die 之前拒绝
	var bad5 := b5.snapshot().duplicate(true)
	_check("构造 ctx 污染用例", _bump_die_value(bad5))
	bad5["ctx_a"] = "bad"
	_check("拒绝非法 ctx", not b5.restore_snapshot(bad5, 0))
	_check("ctx 非法不污染 Die", var_to_str(b5.snapshot()) == before)
	# attacker/winner 的校验也必须在写 Die 之前
	var bad6 := b5.snapshot().duplicate(true)
	_check("构造 attacker 污染用例", _bump_die_value(bad6))
	bad6["attacker"] = 2
	_check("拒绝非法 attacker", not b5.restore_snapshot(bad6, 0))
	_check("attacker 非法不污染 Die", var_to_str(b5.snapshot()) == before)
	var bad7 := b5.snapshot().duplicate(true)
	_check("构造 winner 污染用例", _bump_die_value(bad7))
	bad7["winner"] = 2
	_check("拒绝非法 winner", not b5.restore_snapshot(bad7, 0))
	_check("winner 非法不污染 Die", var_to_str(b5.snapshot()) == before)
	# HP 事件也必须做目标/数值守卫：坏快照不能让界面给不存在的角色飘字。
	var bad_hit := b5.snapshot().duplicate(true)
	(bad_hit["hits"] as Array)[0]["target"] = 2
	_check("拒绝非法伤害目标", not b5.restore_snapshot(bad_hit, 0))
	_check("非法伤害事件不污染状态", var_to_str(b5.snapshot()) == before)
	var bad_heal := b5.snapshot().duplicate(true)
	(bad_heal["heals"] as Array)[0]["amount"] = -1
	_check("拒绝非法回血数值", not b5.restore_snapshot(bad_heal, 0))
	_check("非法回血事件不污染状态", var_to_str(b5.snapshot()) == before)
	# 力量项/面数统计/战绩嵌套字段会被界面直接读取：坏包必须整包拒绝，
	# 不能在 restore 成功后才在 strength_total/_summary_text 里崩溃。
	var bad_strength := b5.snapshot().duplicate(true)
	bad_strength["players"][0]["strength"] = [1]
	_check("拒绝非法力量项", not b5.restore_snapshot(bad_strength, 0))
	_check("非法力量项不污染状态", var_to_str(b5.snapshot()) == before)
	var bad_face_counts := b5.snapshot().duplicate(true)
	bad_face_counts["players"][0]["face_counts"] = {"1": 0}
	_check("拒绝非法面数统计", not b5.restore_snapshot(bad_face_counts, 0))
	_check("非法面数统计不污染状态", var_to_str(b5.snapshot()) == before)
	var bad_stats := b5.snapshot().duplicate(true)
	bad_stats["stats"][0]["fx"] = [1]
	_check("拒绝非法战绩效果表", not b5.restore_snapshot(bad_stats, 0))
	_check("非法战绩效果表不污染状态", var_to_str(b5.snapshot()) == before)
	# 骰 id 重复/跨玩家归属/选骰重复：快照层必须拒绝，避免同一颗骰被重复计算
	var bad8 := b5.snapshot().duplicate(true)
	var p0_dice: Array = bad8["players"][0]["dice_ids"]
	if not p0_dice.is_empty():
		p0_dice.append(p0_dice[0])
	_check("构造同玩家重复骰 id", not p0_dice.is_empty())
	_check("拒绝同玩家重复骰 id", not b5.restore_snapshot(bad8, 0))
	_check("重复骰 id 不污染状态", var_to_str(b5.snapshot()) == before)
	var bad9 := b5.snapshot().duplicate(true)
	var p1_dice: Array = bad9["players"][1]["dice_ids"]
	if not p1_dice.is_empty():
		(bad9["players"][0]["dice_ids"] as Array).append(p1_dice[0])
	_check("构造跨玩家骰归属", not p1_dice.is_empty())
	_check("拒绝跨玩家骰归属", not b5.restore_snapshot(bad9, 0))
	_check("跨玩家归属不污染状态", var_to_str(b5.snapshot()) == before)
	var bad10 := b5.snapshot().duplicate(true)
	var p0_sel: Array = bad10["players"][0]["sel_ids"]
	if not p0_sel.is_empty():
		p0_sel.append(p0_sel[0])
	_check("构造重复选骰 id", not p0_sel.is_empty())
	_check("拒绝重复选骰 id", not b5.restore_snapshot(bad10, 0))
	_check("重复选骰不污染状态", var_to_str(b5.snapshot()) == before)
	var bad11 := b5.snapshot().duplicate(true)
	var p1_first_die: int = int((bad11["players"][1]["dice_ids"] as Array)[0])
	bad11["players"][0]["sel_ids"] = [p1_first_die]
	_check("拒绝选择对方骰", not b5.restore_snapshot(bad11, 0))
	_check("跨玩家选骰不污染状态", var_to_str(b5.snapshot()) == before)
	# 顶层标量与事件字段的类型守卫：坏包不能靠 int() 截断蒙混过关。
	var bad_round := b5.snapshot().duplicate(true)
	bad_round["round"] = 2.5
	_check("拒绝非法 round 类型", not b5.restore_snapshot(bad_round, 0))
	_check("非法 round 类型不污染状态", var_to_str(b5.snapshot()) == before)
	var bad_hit_type := b5.snapshot().duplicate(true)
	var bad_hits_arr: Array = bad_hit_type["hits"]
	if bad_hits_arr.is_empty():
		bad_hits_arr.append({"target": 0, "amount": 1, "kind": "main"})
	bad_hits_arr[0]["amount"] = 1.5
	_check("拒绝非法伤害事件类型", not b5.restore_snapshot(bad_hit_type, 0))
	# 同一颗骰同时进双方选骰（且不在任何骰池里）必须拒绝，否则 settle 会把它同时计入攻防值。
	var bad_sel_both := b5.snapshot().duplicate(true)
	var orphan_id := 9001
	(bad_sel_both["dice"] as Array).append(
		{"id": orphan_id, "sides": 6, "value": 3, "yaocai": "", "face": -1})
	bad_sel_both["players"][0]["sel_ids"] = [orphan_id]
	bad_sel_both["players"][1]["sel_ids"] = [orphan_id]
	_check("拒绝同一颗骰进双方选骰", not b5.restore_snapshot(bad_sel_both, 0))
	# 恢复侧同样按 LOG_MAX 封顶：超长日志不能撑爆客机内存与后续快照体积。
	var b_log := Battle.new()
	var long_snap := b5.snapshot().duplicate(true)
	var long_log: Array = []
	for i in range(Battle.LOG_MAX + 20):
		long_log.append("dmg dealer player0 target player1 amount 1 kind main")
	long_snap["log"] = long_log
	_check("恢复日志按 LOG_MAX 封顶", b_log.restore_snapshot(long_snap, 0)
		and b_log.log.size() == Battle.LOG_MAX and b_log.log_seq >= Battle.LOG_MAX)
	# 玩家行标量字段类型同样先校验再写入：坏包把字符串塞进 hp、整数塞进布尔标记时
	# 必须整包拒绝，否则结算/界面会在之后崩溃（与 dice/ctx/hits 同口径的原子性）。
	var bad_hp := b5.snapshot().duplicate(true)
	bad_hp["players"][0]["hp"] = "30"
	_check("拒绝非法 hp 类型", not b5.restore_snapshot(bad_hp, 0))
	_check("非法 hp 类型不污染状态", var_to_str(b5.snapshot()) == before)
	var bad_hp_float := b5.snapshot().duplicate(true)
	bad_hp_float["players"][0]["hp"] = 30.5
	_check("拒绝 float hp 类型", not b5.restore_snapshot(bad_hp_float, 0))
	_check("非法 hp 浮点不污染状态", var_to_str(b5.snapshot()) == before)
	var bad_flag := b5.snapshot().duplicate(true)
	bad_flag["players"][1]["field"] = 1
	_check("拒绝非法布尔标记类型", not b5.restore_snapshot(bad_flag, 0))
	_check("非法布尔标记不污染状态", var_to_str(b5.snapshot()) == before)
	var bad_rerolls := b5.snapshot().duplicate(true)
	bad_rerolls["players"][0]["rerolls"] = {"n": 2}
	_check("拒绝非法重投次数类型", not b5.restore_snapshot(bad_rerolls, 0))
	_check("非法重投次数不污染状态", var_to_str(b5.snapshot()) == before)
	# 深层数值字段同样先验类型再 int()/bool()：字典/数组混进来会抛 "Invalid call"，
	# 让校验函数中途中断而不是原子拒绝（2026-12-05 探针复现）。
	var bad_die_id := b5.snapshot().duplicate(true)
	bad_die_id["dice"][0]["id"] = {}
	_check("拒绝非整数骰 id", not b5.restore_snapshot(bad_die_id, 0))
	var bad_die_value := b5.snapshot().duplicate(true)
	bad_die_value["dice"][0]["value"] = "3"
	_check("拒绝非整数骰点", not b5.restore_snapshot(bad_die_value, 0))
	var bad_die_face := b5.snapshot().duplicate(true)
	bad_die_face["dice"][0]["face"] = []
	_check("拒绝非整数曜彩面", not b5.restore_snapshot(bad_die_face, 0))
	var bad_id_elem := b5.snapshot().duplicate(true)
	bad_id_elem["players"][0]["dice_ids"] = [{}]
	_check("拒绝非整数骰 id 列表项", not b5.restore_snapshot(bad_id_elem, 0))
	var bad_ctx_ids := b5.snapshot().duplicate(true)
	bad_ctx_ids["ctx_a"]["sel_ids"] = ["x"]
	_check("拒绝非整数上下文选骰 id", not b5.restore_snapshot(bad_ctx_ids, 0))
	var bad_ctx_scalar := b5.snapshot().duplicate(true)
	bad_ctx_scalar["ctx_a"]["atk_value"] = {}
	_check("拒绝非整数上下文攻击值", not b5.restore_snapshot(bad_ctx_scalar, 0))
	var bad_flags := b5.snapshot().duplicate(true)
	bad_flags["ctx_a"] = (bad_flags["ctx_a"] as Dictionary).duplicate(true)
	bad_flags["ctx_a"]["flags"] = {"combo_count": {}}
	_check("拒绝非整数连击段数", not b5.restore_snapshot(bad_flags, 0))
	var bad_leech := b5.snapshot().duplicate(true)
	bad_leech["ctx_a"] = (bad_leech["ctx_a"] as Dictionary).duplicate(true)
	bad_leech["ctx_a"]["flags"] = {"leech": "50"}
	_check("拒绝非整数虹吸比例", not b5.restore_snapshot(bad_leech, 0))
	var bad_pierce := b5.snapshot().duplicate(true)
	bad_pierce["ctx_a"] = (bad_pierce["ctx_a"] as Dictionary).duplicate(true)
	bad_pierce["ctx_a"]["flags"] = {"pierce": 1}
	_check("拒绝非布尔洞穿标记", not b5.restore_snapshot(bad_pierce, 0))
	var bad_flag_key := b5.snapshot().duplicate(true)
	bad_flag_key["ctx_a"] = (bad_flag_key["ctx_a"] as Dictionary).duplicate(true)
	bad_flag_key["ctx_a"]["flags"] = {"unknown": 1}
	_check("拒绝未知上下文标记", not b5.restore_snapshot(bad_flag_key, 0))
	# 顶层 players/dice/stats 必须先是数组：typed 变量直接接收 Dictionary/字符串
	# 会在赋值处抛错，绕过「失败即不改状态」的原子拒绝（2026-12-05 探针复现）。
	var bad_players_type := b5.snapshot().duplicate(true)
	bad_players_type["players"] = {}
	_check("拒绝非数组玩家表", not b5.restore_snapshot(bad_players_type, 0))
	var bad_dice_type := b5.snapshot().duplicate(true)
	bad_dice_type["dice"] = "x"
	_check("拒绝非数组骰表", not b5.restore_snapshot(bad_dice_type, 0))
	var bad_stats_type := b5.snapshot().duplicate(true)
	bad_stats_type["stats"] = 1
	_check("拒绝非数组战绩表", not b5.restore_snapshot(bad_stats_type, 0))
	var bad_ctx_values := b5.snapshot().duplicate(true)
	bad_ctx_values["ctx_a"] = (bad_ctx_values["ctx_a"] as Dictionary).duplicate(true)
	bad_ctx_values["ctx_a"]["values"] = ["x"]
	_check("拒绝非整数上下文点数列表", not b5.restore_snapshot(bad_ctx_values, 0))
	var bad_settled := b5.snapshot().duplicate(true)
	bad_settled["_settled"] = {}
	_check("拒绝非布尔结算标记", not b5.restore_snapshot(bad_settled, 0))
	_check("深层坏包不污染状态", var_to_str(b5.snapshot()) == before)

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
	# 大厅准备：双方选角合法且都点准备，主机才允许开始（3 秒倒计时由 UI/计时器驱动）
	var ready_s := LanSession.new()
	ready_s.role = "host"
	ready_s.client_peer_id = 7
	ready_s.handshake_done = true
	ready_s.client_lobby_ready = true
	ready_s.host_sel = {"char_id": "physics", "yc_name": "网络渗透"}
	ready_s.client_sel = {"char_id": "life", "yc_name": "实验防护"}
	_check("主机未准备不可开始", not ready_s.can_host_start())
	ready_s.host_click_ready = true
	_check("客机未准备不可开始", not ready_s.can_host_start())
	ready_s.client_click_ready = true
	_check("双方准备后可开始", ready_s.can_host_start())
	_check("双方准备标记", ready_s.both_click_ready()
		and ready_s.local_click_ready() and ready_s.remote_click_ready())
	ready_s._prepare_rematch_lobby()
	_check("再来一局清空准备", not ready_s.host_click_ready and not ready_s.client_click_ready)
	_check("再来一局后不可直接开始", not ready_s.can_host_start())
	# 客机（重新）进入大厅必须重新点准备：上一轮残留的 READY 不能在主机
	# 只点了一方准备时直接触发倒计时。
	var enter_s := LanSession.new()
	enter_s.role = "host"
	enter_s.handshake_done = true
	enter_s.client_peer_id = 0
	enter_s.host_sel = {"char_id": "physics", "yc_name": "网络渗透"}
	enter_s.client_sel = {"char_id": "life", "yc_name": "实验防护"}
	enter_s.host_click_ready = true
	enter_s.client_click_ready = true
	enter_s._on_client_lobby_enter()
	_check("重新进大厅清客机准备", enter_s.client_lobby_ready
		and not enter_s.client_click_ready and enter_s.host_click_ready)
	enter_s.client_peer_id = 7
	_check("仅主机准备不开始倒计时", not enter_s._can_begin_countdown())
	enter_s.client_click_ready = true
	_check("双方准备才开始倒计时", enter_s._can_begin_countdown())
	# 客机倒计时消息：开始/取消都只改本地展示状态，不自行开局
	var cd_s := LanSession.new()
	cd_s.role = "client"
	cd_s._rpc_countdown_start(3.0)
	_check("客机收到倒计时", cd_s.countdown_active
		and cd_s.host_click_ready and cd_s.client_click_ready)
	cd_s._rpc_countdown_cancel()
	_check("客机倒计时取消并清准备", not cd_s.countdown_active
		and not cd_s.host_click_ready and not cd_s.client_click_ready)
	# 主机侧取消倒计时同样要清掉双方准备标记（例如选角变化/开局失败）
	var cd_host := LanSession.new()
	cd_host.role = "host"
	cd_host.host_click_ready = true
	cd_host.client_click_ready = true
	cd_host.countdown_active = true
	cd_host._cancel_countdown(false)
	_check("主机取消倒计时清准备", not cd_host.countdown_active
		and not cd_host.host_click_ready and not cd_host.client_click_ready)
	cd_host.free()
	# 大厅广播里的准备标记必须被客机采纳，否则双方按钮状态会不一致
	var lobby_c := LanSession.new()
	lobby_c.role = "client"
	lobby_c._rpc_lobby_state({
		"version": LanProtocol.VERSION,
		"host_char_id": "physics", "host_yc_name": "网络渗透",
		"client_char_id": "life", "client_yc_name": "实验防护",
		"host_nick": "主机", "client_nick": "客机",
		"host_click_ready": true, "client_click_ready": true,
	})
	_check("客机采纳准备状态", lobby_c.host_click_ready and lobby_c.client_click_ready)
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
	var rem_s := LanSession.new()
	rem_s.role = "host"
	rem_s.finished = true
	rem_s.host_wins = 2
	rem_s.client_wins = 1
	rem_s.host_sel = {"char_id": "physics", "yc_name": "网络渗透"}
	rem_s.client_sel = {"char_id": "life", "yc_name": "实验防护"}
	rem_s.latest_result = {"winner": 0}
	rem_s._prepare_rematch_lobby()
	_check("重赛清空选角", not rem_s.finished
		and rem_s.host_sel.char_id == "" and rem_s.client_sel.char_id == "")
	_check("重赛保留比分", rem_s.host_wins == 2 and rem_s.client_wins == 1)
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
	# 客机比分以主机 RESULT 的 score 为准；缺失/非法时才按 winner 本地累加。
	var score_s := LanSession.new()
	score_s.role = "client"
	score_s._rpc_result({"version": LanProtocol.VERSION, "winner": 1,
		"score": [3, 5], "reason": "测试"})
	_check("结果比分采用主机 score", score_s.host_wins == 3 and score_s.client_wins == 5)
	_check("结果比分结束会话", score_s.finished and not score_s.game_active)
	var score_old := LanSession.new()
	score_old.role = "client"
	score_old._rpc_result({"version": LanProtocol.VERSION, "winner": 0})
	_check("旧结果无 score 时按 winner 累加", score_old.host_wins == 1 and score_old.client_wins == 0)
	var score_bad := LanSession.new()
	score_bad.role = "client"
	score_bad._rpc_result({"version": LanProtocol.VERSION, "winner": 1, "score": ["x", -1]})
	_check("非法 score 回退 winner", score_bad.host_wins == 0 and score_bad.client_wins == 1)
	# 结果包 winner 类型错误直接忽略：不能让 int(字典) 在战斗页 UI 路径抛错。
	var result_bad := LanSession.new()
	result_bad.role = "client"
	result_bad._rpc_result({"version": LanProtocol.VERSION, "winner": {}, "reason": "x"})
	_check("非法结果 winner 被忽略", not result_bad.finished
		and result_bad.host_wins == 0 and result_bad.client_wins == 0)
	var result_ver := LanSession.new()
	result_ver.role = "client"
	result_ver._rpc_result({"version": [], "winner": 0, "reason": "x"})
	_check("非法结果版本被忽略", not result_ver.finished)
	result_bad.free()
	result_ver.free()
	# 大厅状态里的版本/布尔字段类型错误时安全降级（host_click_ready 字典 → 按未准备处理）。
	var lobby_bad := LanSession.new()
	lobby_bad.role = "client"
	lobby_bad._rpc_lobby_state({"version": {}})
	_check("非法大厅版本被忽略", lobby_bad.host_sel.char_id == ""
		and not lobby_bad.host_click_ready)
	lobby_bad._rpc_lobby_state({
		"version": LanProtocol.VERSION,
		"host_char_id": "physics", "host_yc_name": "网络渗透",
		"client_char_id": "life", "client_yc_name": "实验防护",
		"host_nick": "主机", "client_nick": "客机",
		"host_click_ready": {}, "client_click_ready": [1],
	})
	_check("非法大厅布尔安全降级", lobby_bad.host_sel.char_id == "physics"
		and not lobby_bad.host_click_ready and not lobby_bad.client_click_ready)
	lobby_bad.free()
	# START 版本类型错误按协议不一致收局，而不是在 int(字典) 处抛错。
	var start_bad := LanSession.new()
	start_bad.role = "client"
	var start_fail := {"v": ""}
	start_bad.connection_failed.connect(func(reason: String) -> void: start_fail.v = reason)
	start_bad._rpc_start({"version": {}, "char_ids": ["physics", "chem"],
		"yc_names": ["网络渗透", ""]})
	_check("非法 START 版本安全收局", start_bad.role == "" and start_bad.has_ended()
		and start_fail.v.contains("版本"))
	start_bad.free()
	# 终局后迟到的握手/大厅/倒计时/START 必须全部忽略：不能把已结束的对局
	# 重新拉回大厅或重置 start_payload（2026-12-02 复查补强）。
	var late_s := LanSession.new()
	late_s.role = "client"
	late_s.finished = true
	late_s.host_wins = 2
	late_s._rpc_hello_ack(LanProtocol.VERSION, "迟到主机", 1, 9, 9)
	_check("终局后忽略迟到 HELLO_ACK", not late_s.handshake_done and late_s.host_wins == 2)
	late_s._rpc_lobby_state({
		"version": LanProtocol.VERSION,
		"host_char_id": "physics", "host_yc_name": "网络渗透",
		"client_char_id": "life", "client_yc_name": "实验防护",
		"host_nick": "主机", "client_nick": "客机",
		"host_click_ready": true, "client_click_ready": true,
	})
	_check("终局后忽略迟到大厅状态",
		late_s.host_sel.char_id == "" and not late_s.host_click_ready and not late_s.client_click_ready)
	late_s._rpc_countdown_start(3.0)
	_check("终局后忽略迟到倒计时", not late_s.countdown_active)
	late_s._rpc_start({"version": LanProtocol.VERSION,
		"char_ids": ["physics", "chem"], "yc_names": ["网络渗透", ""]})
	_check("终局后忽略迟到 START", late_s.start_payload.is_empty() and not late_s.game_active)
	lobby_s.free()
	game_s.free()
	no_peer_s.free()
	ready_s.free()
	enter_s.free()
	cd_s.free()
	lobby_c.free()
	client_lost_host.free()
	host_lost_client.free()
	lobby_lost_client.free()
	rem_s.free()
	finished_s.free()
	score_s.free()
	score_old.free()
	score_bad.free()
	late_s.free()

	# 连接/握手看门狗（纯状态机，不建立 ENet 连接）
	var hs := LanSession.new()
	hs.role = "host"
	hs.client_peer_id = 7
	hs._on_handshake_timeout()
	_check("握手超时释放客机位", hs.client_peer_id == 0 and not hs.handshake_done)
	_check("握手超时提示", hs.status_text().contains("握手超时"))
	hs.free()
	var ct := LanSession.new()
	ct.role = "client"
	var ct_reason := {"v": ""}
	ct.connection_failed.connect(func(reason: String) -> void: ct_reason.v = reason)
	ct._on_connect_timeout()
	_check("客机连接超时清角色", ct.role == "" and ct.has_ended())
	_check("客机连接超时通知", ct_reason.v.contains("连接超时"))
	ct.free()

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

	# 战斗内暂停：主机单方暂停；只有双方都继续后才恢复。真网络同步另由双进程探针验证。
	var ph := LanSession.new()
	ph.role = "host"
	ph.handshake_done = true
	ph.game_active = true
	var pseen: Array = []
	ph.pause_state_changed.connect(func(paused: bool, local_ready: bool, remote_ready: bool) -> void:
		pseen.append([paused, local_ready, remote_ready]))
	ph.send_pause()
	_check("主机暂停广播", ph.pause_active and pseen[-1] == [true, false, false])
	ph.send_pause_ready()
	_check("仅主机继续仍暂停", ph.pause_active and ph.pause_host_ready
		and not ph.pause_client_ready and pseen[-1] == [true, true, false])
	ph._rpc_pause_ready()
	_check("双方继续后恢复", not ph.pause_active and not ph.pause_host_ready
		and not ph.pause_client_ready and pseen[-1] == [false, false, false])
	ph.free()

	var pc := LanSession.new()
	pc.role = "client"
	pc.handshake_done = true
	pc.game_active = true
	var cseen: Array = []
	pc.pause_state_changed.connect(func(paused: bool, local_ready: bool, remote_ready: bool) -> void:
		cseen.append([paused, local_ready, remote_ready]))
	pc._rpc_pause_state(true, false, false)
	_check("客机接收暂停", pc.pause_active and cseen[-1] == [true, false, false])
	# 未连接时点「继续游戏」不能记 ready：RPC 发不出去，主机会永远等不到恢复。
	pc.send_pause_ready()
	_check("客机未连接不记继续", not pc.pause_client_ready and pc.pause_active
		and cseen[-1] == [true, false, false])
	pc._rpc_pause_state(true, true, false)
	_check("客机收到对方已继续", pc.pause_active and pc.pause_host_ready
		and not pc.pause_client_ready and cseen[-1] == [true, false, true])
	pc._rpc_pause_state("bad", false, false)
	_check("暂停状态坏包忽略", pc.pause_active and cseen[-1] == [true, false, true])
	pc._rpc_pause_state(false, false, false)
	_check("客机接收恢复", not pc.pause_active and cseen[-1] == [false, false, false])
	pc.free()

	# ---- 暂停期间的意图/预览/结果守卫（2026-12-05 复查修复）----
	# 主机侧 RPC 要过发送者校验，需要真实节点；无 peer 时 get_remote_sender_id() 为 0，
	# 与 client_peer_id=0 一致即可走完守卫链（发送侧 ACK 由 AckSpySession 记录）。
	var spy := AckSpySession.new()
	spy.name = LanSession.SESSION_NAME
	root.add_child(spy)
	spy.role = "host"
	spy.handshake_done = true
	spy.game_active = true
	spy.client_peer_id = 0
	spy.pause_active = true
	var act_seen := {"n": 0}
	spy.action_received.connect(func(_a: Dictionary) -> void: act_seen["n"] += 1)
	var prev_seen := {"n": 0}
	spy.selection_preview_received.connect(
		func(_ids: Array, _r: int, _p: String) -> void: prev_seen["n"] += 1)
	var spy_pause: Array = []
	spy.pause_state_changed.connect(func(paused: bool, local_ready: bool, remote_ready: bool) -> void:
		spy_pause.append([paused, local_ready, remote_ready]))
	var pause_act := {"seq": 5, "type": LanProtocol.ACTION_COMMIT,
		"phase": "attack", "round": 1, "die_ids": [1, 2]}
	spy._rpc_action(pause_act)
	_check("暂停期间动作包不触发", act_seen["n"] == 0)
	_check("暂停期间动作回拒绝 ACK", spy.acks.size() == 1
		and spy.acks[0] == [5, false, "对局已暂停"], str(spy.acks))
	spy._rpc_selection_preview([1, 2], 1, "attack")
	_check("暂停期间预览包被丢弃", prev_seen["n"] == 0)
	# 恢复后同一批包正常放行，证明上面的拒绝确实来自暂停而不是其它门槛。
	spy.pause_active = false
	spy._rpc_action(pause_act)
	_check("恢复后动作包被接受", act_seen["n"] == 1 and spy.acks.size() == 1)
	spy._rpc_selection_preview([1, 2], 1, "attack")
	_check("恢复后预览包被接受", prev_seen["n"] == 1)
	# 暂停中出结果：必须解除暂停并通知界面，否则战绩页被暂停层盖住。
	spy.pause_active = true
	spy.pause_host_ready = true
	spy.send_result({"winner": 0, "reason": "测试结果"})
	_check("结果后解除暂停", not spy.pause_active and not spy.pause_host_ready
		and spy_pause[-1] == [false, false, false], str(spy_pause))
	_check("结果仍正常计分", spy.finished and spy.host_wins == 1 and spy.client_wins == 0)
	spy.close_session()

	# 主机侧 winner 类型守卫：坏包不能让 int(字典) 抛错，也不能把对局结算掉。
	var bad_res := LanSession.new()
	bad_res.role = "host"
	bad_res.send_result({"winner": {}, "reason": "x"})
	_check("主机非法 winner 不结算", not bad_res.finished and bad_res.host_wins == 0
		and bad_res.client_wins == 0 and bad_res.latest_result.is_empty())
	bad_res.free()

	# 暂停中断线：解除暂停并发出 paused=false。
	var disc := LanSession.new()
	disc.role = "host"
	disc.game_active = true
	disc.pause_active = true
	disc.pause_client_ready = true
	var dseen: Array = []
	disc.pause_state_changed.connect(func(paused: bool, local_ready: bool, remote_ready: bool) -> void:
		dseen.append([paused, local_ready, remote_ready]))
	disc._end_for_disconnect("测试断线", 0)
	_check("断线后解除暂停", not disc.pause_active and not disc.pause_client_ready
		and dseen[-1] == [false, false, false], str(dseen))
	disc.free()

	var host_gone := LanSession.new()
	host_gone.role = "client"
	host_gone.game_active = true
	host_gone.pause_active = true
	var hseen: Array = []
	host_gone.pause_state_changed.connect(func(paused: bool, local_ready: bool, remote_ready: bool) -> void:
		hseen.append([paused, local_ready, remote_ready]))
	host_gone._on_server_disconnected()
	_check("主机掉线后解除暂停", not host_gone.pause_active and hseen[-1] == [false, false, false]
		and host_gone.finished, str(hseen))
	host_gone.free()

	# 未完成握手时暂停状态/继续都不可信：半开连接不能推进暂停状态机。
	var nohs := LanSession.new()
	nohs.role = "client"
	nohs.game_active = true
	var nseen: Array = []
	nohs.pause_state_changed.connect(func(paused: bool, local_ready: bool, remote_ready: bool) -> void:
		nseen.append([paused, local_ready, remote_ready]))
	nohs._rpc_pause_state(true, false, false)
	_check("未握手忽略暂停状态", not nohs.pause_active and nseen.is_empty())
	nohs.pause_active = true   # 手工模拟已暂停，验证「继续游戏」入口的握手门槛
	nohs.send_pause_ready()
	_check("未握手不记继续", not nohs.pause_client_ready and not nohs.pause_host_ready)
	nohs.handshake_done = true
	nohs.pause_active = false
	nohs._rpc_pause_state(true, false, false)
	_check("握手后采纳暂停状态", nohs.pause_active and nseen[-1] == [true, false, false])
	nohs.free()

	print("LAN_STATE %s checks=%d fails=%d" % ["OK" if _fails == 0 else "FAIL", _checks, _fails])
	quit(0 if _fails == 0 else 1)

func _make_state() -> Battle:
	var b := Battle.new()
	if not b.setup(["physics", "life"], ["网络渗透", "实验防护"], GameRng.new()):
		_check("setup", false)
		return b
	# 制造一笔实际伤害 + 一次实际回血，验证 hits/heals 两套事件都能进快照并随视图置换
	b.damage(b.players[0], 4, 0, 1, "main")
	b.heal(b.players[0], 2)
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

# 选一颗普通骰改成另一个合法点数，用于验证坏快照不会先污染 Die 再失败。
func _bump_die_value(snap: Dictionary) -> bool:
	var rows: Array = snap.get("dice", [])
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY or str(row.get("yaocai", "")) != "":
			continue
		var cur := int(row.get("value", 0))
		row["value"] = 1 if cur != 1 else 2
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

func _has_log(lines: Array, want: String) -> bool:
	for line in lines:
		if str(line) == want:
			return true
	return false
