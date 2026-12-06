class_name Battle
extends RefCounted

# 分步回合 API：round_open → (yaocai/reroll/commit_selection × 攻防) → settle → round_close
# 同步对局（模拟）用 driver.gd 编排；人类/LAN 对局由 battle_ui.gd 异步编排。
# snapshot()/restore_snapshot() 只传纯数据，供 LAN 主机广播/客机恢复（客机可做视图置换）。

var players: Array = []
var round: int = 1
var attacker: int = 0
var rng: GameRng
var log: Array = []
# 战报事件序号：只增不减（log 达到 LOG_MAX 后会丢弃最旧条目，长度不再变化），
# 界面据此判断“是否有新事件需要重建完整战报列表”。快照随 log 一起传递。
var log_seq: int = 0
var winner: int = -1

var _ctx_a: Dictionary = {}
var _ctx_d: Dictionary = {}
var atk_value: int = 0
var def_value: int = 0
var stats: Array = []
# 逐次掉血事件（界面飘字/闪红用）：{seq: 事件序号, target: 受击方索引, amount: 实际扣血, kind: main/combo/counter/instant/thorns/poison}
# damage() 是唯一扣血入口，事件按发生顺序累积，界面按 seq 判断哪些还没消费
var hits: Array = []
# 逐次回血事件（界面蓝色 +N 飘字用）：{seq: 事件序号, target: 受益方索引, amount: 实际回血}
# heal() 是唯一回血入口；只记录实际增加量（满血/阵亡/KO 后不记录）
var heals: Array = []
# 两条事件流的累计序号（只增不减）。数组按 HP_EVENT_MAX 封顶后长度不再变化，
# 界面不能再用「已消费到第几个下标」判断新事件（封顶后下标会停在上限），必须用 seq。
var hits_seq: int = 0
var heals_seq: int = 0
# 稳定性守卫：每回合 settle/round_close 只允许一次，round_open 重置；
# 提交/投掷的幂等分别由玩家字段 sel（非空=已提交）与 rolled（本回合已 roll_phase）判定
var _settled: bool = false
var _closed: bool = false

const SNAPSHOT_VERSION := 1
# 战报只保留最近 N 条：详细伤害/效果日志会随回合增长，必须有上限，避免 LAN 快照无限膨胀。
const LOG_MAX := 200
# 掉血/回血事件同样只保留最近 N 条：两条流会随回合单调增长，快照每阶段全量重发，
# 不封顶的话超长对局会把包体积推向 64 KiB 上限。界面改用 seq 判断新事件，封顶不影响飘字。
const HP_EVENT_MAX := 200

# 快照玩家行的标量字段：写入前按此表校验类型（与 dice/ctx/stats/hits/heals 同口径），
# 坏包不能把字符串/字典塞进 hp 等字段，再在结算或界面里崩溃。写入阶段复用同一份表，
# 避免「校验的字段」与「写入的字段」两处漂移。
const SNAPSHOT_INT_FIELDS := ["hp", "hp_max", "atk_perm", "def_perm", "atk_set", "toughness",
	"thorns", "poison", "def_pending", "yc_uses", "yc_triggered", "accum", "rerolls"]
const SNAPSHOT_BOOL_FIELDS := ["field", "counter_round", "counter_pending", "unyielding_round",
	"unyielding_used", "leap_perm", "leap_round", "yc_rolled", "rolled", "hack_pending"]
# 快照顶层标量：同样要求 TYPE_INT。原先直接 int() 转换，坏包（浮点/字符串）会在
# 恢复中途被截断或抛错，破坏「失败即不改任何状态」的原子性。
const SNAPSHOT_TOP_INT_FIELDS := ["round", "winner", "attacker", "atk_value", "def_value", "log_seq",
	"hits_seq", "heals_seq"]
const SNAPSHOT_TOP_BOOL_FIELDS := ["_settled", "_closed"]
# 上下文 flags 由 apply_fx 写入（combo_count / pierce / leech），settle 会直接当整数/
# 布尔参与运算。快照恢复必须逐键校验类型；未知键同样拒绝（新增 flag 时同步这里）。
const CTX_FLAG_INT_FIELDS := ["combo_count", "leech"]
const CTX_FLAG_BOOL_FIELDS := ["pierce"]

func _valid_idx(idx: int) -> bool:
	return idx >= 0 and idx < players.size()

# 玩家初始字段（不含骰子）：快照恢复只重建字段与引用，不应再创建一批会被丢弃的 Die。
# _make_player 在此之上按 cfg.pool 建骰；restore_snapshot 直接复用本函数。
func _make_player_base(char_id: String, yc_name: String) -> Dictionary:
	var cfg: Dictionary = GameData.CHARACTERS[char_id]
	return {
		"char_id": char_id, "cfg": cfg, "hp": cfg.hp, "hp_max": cfg.hp, "dice": [],
		"atk_perm": 0, "def_perm": 0, "atk_set": -1,
		"strength": [], "toughness": 0, "thorns": 0, "poison": 0,
		"field": false, "counter_round": false, "def_pending": 0, "counter_pending": false,
		"unyielding_round": false, "unyielding_used": false,
		"leap_perm": false, "leap_round": false,
		"yc_name": yc_name, "yc_uses": cfg.yc, "yc_rolled": false, "yc_triggered": 0,
		"accum": 0, "face_counts": {1: 0, 4: 0},
		"sel": [], "rerolls": 0, "rolled": false, "hack_pending": false,
	}

func _make_player(char_id: String, yc_name: String) -> Dictionary:
	var p := _make_player_base(char_id, yc_name)
	var cfg: Dictionary = p.cfg
	var dice: Array = []
	# pool 允许省略 0 颗的骰型（新增角色时常见写法）；与 select_ui._pool_text 一样用 .get 兜底，
	# 避免缺键时 _make_player 直接裸下标崩溃
	for sides in Die.CHAIN:
		for i in range(int(cfg.pool.get(sides, 0))):
			var d := Die.new()
			d.sides = sides
			dice.append(d)
	p.dice = dice
	return p

func setup(char_ids: Array, yc_names: Array, rng_obj: GameRng) -> bool:
	# 入口校验：非法角色/曜彩/随机源直接拒绝，避免 _make_player 裸下标崩溃
	if rng_obj == null or char_ids.size() != 2 or yc_names.size() != 2:
		return false
	for id in char_ids:
		if not GameData.CHARACTERS.has(str(id)):
			return false
	var safe_yc: Array = []
	for i in range(2):
		var yc: String = str(yc_names[i])
		if yc != "" and not GameData.YAOCAI.has(yc):
			return false
		# 无曜彩角色即使传入曜彩名也不生效（选卡界面正常流程不会传）
		if int(GameData.CHARACTERS[str(char_ids[i])].yc) == 0:
			yc = ""
		safe_yc.append(yc)
	rng = rng_obj
	# 允许在同一对象上重开一局：日志/掉血/回血事件/胜负/回合数全部归零
	log = []
	log_seq = 0
	hits = []
	heals = []
	hits_seq = 0
	heals_seq = 0
	winner = -1
	round = 1
	_settled = false
	_closed = false
	_ctx_a = _empty_ctx()
	_ctx_d = _empty_ctx()
	atk_value = 0
	def_value = 0
	players = [_make_player(str(char_ids[0]), str(safe_yc[0])),
		_make_player(str(char_ids[1]), str(safe_yc[1]))]
	stats = [
		{"dmg_dealt": 0, "dmg_taken": 0, "fx": {}},
		{"dmg_dealt": 0, "dmg_taken": 0, "fx": {}},
	]
	attacker = rng.coin_flip()
	return true

# ---------------- 网络快照：只含普通数据，不序列化 cfg/rng ----------------

func _snapshot_die(d: Die) -> Dictionary:
	return {"id": int(d.id), "sides": int(d.sides), "value": int(d.value),
		"yaocai": d.yaocai, "face": int(d.face)}

func _snapshot_ctx(ctx: Dictionary) -> Dictionary:
	var ids: Array = []
	for d in ctx.get("sel", []):
		ids.append(int(d.id))
	return {
		"flags": ctx.get("flags", {}).duplicate(true),
		"sel_ids": ids,
		"values": ctx.get("values", []).duplicate(true),
		"atk_value": int(ctx.get("atk_value", 0)),
		"bonus": int(ctx.get("bonus", 0)),
		"face_points": int(ctx.get("face_points", 0)),
	}

# 快照只带最近 HP_EVENT_MAX 条掉血/回血事件；seq 保持连续，界面按 seq 判断新事件。
func _tail_events(events: Array) -> Array:
	if events.size() <= HP_EVENT_MAX:
		return events.duplicate(true)
	return events.slice(events.size() - HP_EVENT_MAX).duplicate(true)

func snapshot() -> Dictionary:
	if players.size() != 2:
		return {}
	# 先收集全部 Die：player.dice、player.sel 与两个 ctx.sel 可能引用同一批对象，
	# round_close 后还可能保留“已从 dice 移除但仍在 sel/ctx”的曜彩骰。
	var all := {}
	for p in players:
		for d in p.dice:
			all[int(d.id)] = d
		for d in p.sel:
			all[int(d.id)] = d
	for ctx in [_ctx_a, _ctx_d]:
		for d in ctx.get("sel", []):
			all[int(d.id)] = d
	var dice_rows: Array = []
	var ids: Array = all.keys()
	ids.sort()
	for id in ids:
		dice_rows.append(_snapshot_die(all[id]))
	var player_rows: Array = []
	for p in players:
		var dice_ids: Array = []
		var sel_ids: Array = []
		for d in p.dice:
			dice_ids.append(int(d.id))
		for d in p.sel:
			sel_ids.append(int(d.id))
		player_rows.append({
			"char_id": str(p.char_id),
			"hp": int(p.hp), "hp_max": int(p.hp_max),
			"atk_perm": int(p.atk_perm), "def_perm": int(p.def_perm), "atk_set": int(p.atk_set),
			"strength": p.strength.duplicate(true),
			"toughness": int(p.toughness), "thorns": int(p.thorns), "poison": int(p.poison),
			"field": bool(p.field), "counter_round": bool(p.counter_round),
			"def_pending": int(p.def_pending), "counter_pending": bool(p.counter_pending),
			"unyielding_round": bool(p.unyielding_round), "unyielding_used": bool(p.unyielding_used),
			"leap_perm": bool(p.leap_perm), "leap_round": bool(p.leap_round),
			"yc_name": str(p.yc_name), "yc_uses": int(p.yc_uses), "yc_rolled": bool(p.yc_rolled),
			"yc_triggered": int(p.yc_triggered), "accum": int(p.accum),
			"face_counts": p.face_counts.duplicate(true),
			"dice_ids": dice_ids, "sel_ids": sel_ids,
			"rerolls": int(p.rerolls), "rolled": bool(p.rolled), "hack_pending": bool(p.hack_pending),
		})
	return {
		"version": SNAPSHOT_VERSION,
		"round": int(round), "attacker": int(attacker), "winner": int(winner),
		"players": player_rows, "dice": dice_rows,
		"stats": stats.duplicate(true), "log": log.duplicate(),
		"hits": _tail_events(hits), "heals": _tail_events(heals),
		"log_seq": int(log_seq), "hits_seq": int(hits_seq), "heals_seq": int(heals_seq),
		"atk_value": int(atk_value), "def_value": int(def_value),
		"_settled": _settled, "_closed": _closed,
		"ctx_a": _snapshot_ctx(_ctx_a), "ctx_d": _snapshot_ctx(_ctx_d),
	}

func _restore_ctx(src: Variant, dice_by_id: Dictionary) -> Variant:
	if typeof(src) != TYPE_DICTIONARY:
		return null
	var flags_v: Variant = (src as Dictionary).get("flags", {})
	var ids_v: Variant = (src as Dictionary).get("sel_ids", [])
	var values_v: Variant = (src as Dictionary).get("values", [])
	# restore_snapshot 已做整包校验；这里再自查一次，保证 _restore_ctx 未来被直接调用时
	# 也不会因 typed 赋值/整型转换在坏数据上抛错（失败一律返回 null，由调用方原子拒绝）。
	if typeof(flags_v) != TYPE_DICTIONARY or typeof(ids_v) != TYPE_ARRAY \
			or typeof(values_v) != TYPE_ARRAY:
		return null
	for f in ["atk_value", "bonus", "face_points"]:
		if typeof((src as Dictionary).get(f, 0)) != TYPE_INT:
			return null
	for v in (values_v as Array):
		if typeof(v) != TYPE_INT:
			return null
	var ctx := _empty_ctx()
	ctx.flags = (flags_v as Dictionary).duplicate(true)
	var ids: Array = ids_v
	for raw_id in ids:
		if typeof(raw_id) != TYPE_INT:
			return null
		var id := int(raw_id)
		if not dice_by_id.has(id):
			return null
		ctx.sel.append(dice_by_id[id])
	ctx.values = (values_v as Array).duplicate(true)
	ctx.atk_value = int((src as Dictionary).get("atk_value", 0))
	ctx.bonus = int((src as Dictionary).get("bonus", 0))
	ctx.face_points = int((src as Dictionary).get("face_points", 0))
	return ctx

func _append_log(line: String) -> void:
	# 空行没有信息量，还会浪费快照体积；统一在这里过滤。
	if line.strip_edges() == "":
		return
	log.append(line)
	log_seq += 1
	while log.size() > LOG_MAX:
		log.pop_front()

func _swap_log_view(text: String) -> String:
	# 客机视图置换后，log 里的 player0/player1 与 p0/p1 也要跟着换，
	# 否则战报会把“你/敌方”标反；先换 playerN，再换 pN，避免二次替换。
	var s := text
	s = s.replace("player0", "__P0__").replace("player1", "player0").replace("__P0__", "player1")
	s = s.replace("p0", "__p0__").replace("p1", "p0").replace("__p0__", "p1")
	return s

func restore_snapshot(data: Dictionary, view_idx: int = 0) -> bool:
	if view_idx < 0 or view_idx > 1:
		return false
	if typeof(data.get("version", null)) != TYPE_INT or int(data["version"]) != SNAPSHOT_VERSION:
		return false
	# 顶层容器先验类型：typed 变量赋值 Dictionary/字符串/整数到 Array 会在运行时抛
	# "Trying to assign value..." 并中断函数，坏包就不再是「原子拒绝」而是错误刷屏。
	var src_players_v: Variant = data.get("players", [])
	var src_dice_v: Variant = data.get("dice", [])
	var src_stats_v: Variant = data.get("stats", [])
	if typeof(src_players_v) != TYPE_ARRAY or typeof(src_dice_v) != TYPE_ARRAY \
			or typeof(src_stats_v) != TYPE_ARRAY:
		return false
	var src_players: Array = src_players_v
	var src_dice: Array = src_dice_v
	var src_stats: Array = src_stats_v
	if src_players.size() != 2 or src_stats.size() != 2:
		return false

	# 先校验并建立 id -> 骰面规格，全部校验通过后才改现有 Die / players，
	# 避免坏快照在校验中途污染当前状态（restore_snapshot 必须原子）。
	var existing := {}
	if players.size() == 2:
		for p in players:
			for d in p.dice:
				existing[int(d.id)] = d
			for d in p.sel:
				existing[int(d.id)] = d
	var specs_by_id := {}
	for row in src_dice:
		if typeof(row) != TYPE_DICTIONARY:
			return false
		var rd: Dictionary = row
		# 骰行内所有参与数值运算的字段必须先验类型：直接 int()/str() 一个字典/数组
		# 会抛 "Invalid call" 并中断校验函数，坏包就不再是「原子拒绝」而是错误刷屏。
		var did_v: Variant = rd.get("id", -1)
		var sides_v: Variant = rd.get("sides", 0)
		var face_v: Variant = rd.get("face", -1)
		var value_v: Variant = rd.get("value", 0)
		if typeof(did_v) != TYPE_INT or typeof(sides_v) != TYPE_INT \
				or typeof(face_v) != TYPE_INT or typeof(value_v) != TYPE_INT:
			return false
		var did := int(did_v)
		if did <= 0 or specs_by_id.has(did):
			return false
		var sides := int(sides_v)
		if not Die.CHAIN.has(sides):
			return false
		var yc := str(rd.get("yaocai", ""))
		if yc != "" and not GameData.YAOCAI.has(yc):
			return false
		var face := int(face_v)
		if yc != "":
			var faces: Array = GameData.YAOCAI[yc].faces
			if face < -1 or face >= faces.size():
				return false
		elif face != -1:
			return false
		var value := int(value_v)
		if value < 0 or (yc == "" and value > sides):
			return false
		# 未投掷的曜彩骰点数必须为 0；否则 AI/结算会把一颗“还没投”的骰当高点数用。
		if yc != "" and face < 0 and value != 0:
			return false
		if yc != "" and face >= 0 and value != int(GameData.YAOCAI[yc].faces[face].points):
			return false
		specs_by_id[did] = {"sides": sides, "value": value, "yaocai": yc, "face": face}

	# 先校验双方玩家行与骰 id 引用；此时仍不创建/修改 Die 或玩家对象。
	# 快照里的 dice_ids/sel_ids/strength/face_counts、ctx/stats/hits 全部类型正确后
	# 才进入写入阶段，坏快照不会留下“改了一半”的骰子。
	var player_src: Array = []
	var player_chars: Array = []
	var player_ycs: Array = []
	var player_dice_ids: Array = []
	var player_sel_ids: Array = []
	var dice_owner := {}   # die id -> 所属玩家（同一颗骰不能被双方同时拥有/选中）
	for view_i in range(2):
		var src_i: int = view_idx if view_i == 0 else 1 - view_idx
		var sp_raw: Variant = src_players[src_i]
		if typeof(sp_raw) != TYPE_DICTIONARY:
			return false
		var sp: Dictionary = sp_raw
		var char_id := str(sp.get("char_id", ""))
		if not GameData.CHARACTERS.has(char_id):
			return false
		var yc_name := str(sp.get("yc_name", ""))
		if yc_name != "" and not GameData.YAOCAI.has(yc_name):
			return false
		var cfg_row: Dictionary = GameData.CHARACTERS[char_id]
		if int(cfg_row.yc) == 0 and yc_name != "":
			return false   # 无曜彩角色不能携带曜彩骰
		if int(cfg_row.yc) > 0 and yc_name == "":
			return false   # 有曜彩角色必须选一个曜彩骰（setup 同口径）
		var dice_ids: Variant = sp.get("dice_ids", [])
		var sel_ids: Variant = sp.get("sel_ids", [])
		if typeof(dice_ids) != TYPE_ARRAY or typeof(sel_ids) != TYPE_ARRAY:
			return false
		var seen_dice := {}
		for raw_id in dice_ids:
			# id 列表元素必须是整数：int(字典/数组) 会抛错，绕过「失败即不改状态」约定。
			if typeof(raw_id) != TYPE_INT:
				return false
			var did := int(raw_id)
			if not specs_by_id.has(did) or seen_dice.has(did) or dice_owner.has(did):
				return false
			seen_dice[did] = true
			dice_owner[did] = view_i
		for raw_id in sel_ids:
			if typeof(raw_id) != TYPE_INT:
				return false
			if not specs_by_id.has(int(raw_id)):
				return false
		var strength: Variant = sp.get("strength", [])
		var face_counts: Variant = sp.get("face_counts", {1: 0, 4: 0})
		if typeof(strength) != TYPE_ARRAY or typeof(face_counts) != TYPE_DICTIONARY:
			return false
		# 力量项与面数统计会被界面（strength_total/状态栏）和结算直接读取，嵌套结构
		# 也必须校验；否则坏快照能通过原子性检查，之后在 UI 里裸下标/属性访问崩溃。
		for e in strength:
			if typeof(e) != TYPE_DICTIONARY:
				return false
			var es: Dictionary = e
			if typeof(es.get("n", null)) != TYPE_INT or typeof(es.get("expire", null)) != TYPE_INT:
				return false
		for fk in face_counts:
			if typeof(fk) != TYPE_INT or typeof(face_counts[fk]) != TYPE_INT:
				return false
		for f in SNAPSHOT_INT_FIELDS:
			# 快照/写入阶段都使用同一张字段表；整型字段必须是 TYPE_INT。
			# 不接受 float：hp=30.5 这类包会让后续 HP 文本、筛选和结算出现半格状态。
			if sp.has(f) and typeof(sp[f]) != TYPE_INT:
				return false
		for f in SNAPSHOT_BOOL_FIELDS:
			if sp.has(f) and typeof(sp[f]) != TYPE_BOOL:
				return false
		# 语义范围：HP 上限必须等于角色配置，当前 HP 在 [0, 上限]；
		# 否则会出现永远打不死（hp<0）或超出条形的僵尸状态。
		var hp_v := int(sp.get("hp", int(cfg_row.hp)))
		var hp_max_v := int(sp.get("hp_max", int(cfg_row.hp)))
		if hp_max_v != int(cfg_row.hp) or hp_v < 0 or hp_v > hp_max_v:
			return false
		var yc_uses_v := int(sp.get("yc_uses", 0))
		if yc_uses_v < 0 or yc_uses_v > int(cfg_row.yc):
			return false
		player_src.append(sp)
		player_chars.append(char_id)
		player_ycs.append(yc_name)
		player_dice_ids.append(dice_ids)
		player_sel_ids.append(sel_ids)

	# 选骰归属要在双方 dice_ids 全部登记后再检查：否则 player0 的 sel 指向 player1 的骰
	# 会因为 player1 尚未登记而漏过。重复 id 同样拒绝（会造成同一颗骰重复计分）。
	var sel_owner := {}   # die id -> 选中它的玩家（跨双方查重）
	for view_i in range(2):
		var seen_sel := {}
		for raw_id in player_sel_ids[view_i]:
			if typeof(raw_id) != TYPE_INT:
				return false
			var sid := int(raw_id)
			# sel 可以引用已被移出骰池的曜彩骰，但必须仍是快照里登记过的 Die；
			# 未知 id 若拖到写入阶段才由 dice_by_id[...] 抛错，会破坏原子拒绝。
			if not specs_by_id.has(sid):
				return false
			if seen_sel.has(sid):
				return false
			seen_sel[sid] = true
			if dice_owner.has(sid) and int(dice_owner[sid]) != view_i:
				return false
			# 回合收尾被移出骰池的曜彩骰不在任何 dice_ids 里，归属只能靠选骰表判断：
			# 同一颗骰同时进双方选骰会让 settle 把它同时计入攻防值。
			if sel_owner.has(sid):
				return false
			sel_owner[sid] = view_i

	# 选骰表里不在本方正选骰池的骰，只允许是 round_close 后残留的本方曜彩骰；
	# 普通骰凭空加入 sel 会直接参与 settle 的点数求和，必须拒绝。
	for view_i in range(2):
		var own_dice := {}
		for raw_owned in player_dice_ids[view_i]:
			own_dice[int(raw_owned)] = true
		for raw_sel in player_sel_ids[view_i]:
			var sel_id := int(raw_sel)
			if own_dice.has(sel_id):
				continue
			var sel_spec: Dictionary = specs_by_id[sel_id]
			var sel_yc := str(sel_spec.get("yaocai", ""))
			if sel_yc == "" or sel_yc != str(player_ycs[view_i]):
				return false

	if typeof(src_stats[0]) != TYPE_DICTIONARY or typeof(src_stats[1]) != TYPE_DICTIONARY:
		return false
	# 战绩页会直接读 stats[i].dmg_dealt/dmg_taken 与 fx 的键值；嵌套字段同样先校验，
	# 避免坏快照恢复成功后在 _show_summary/_summary_text 里崩溃。
	for raw_st in src_stats:
		var st: Dictionary = raw_st
		if typeof(st.get("dmg_dealt", null)) != TYPE_INT \
				or typeof(st.get("dmg_taken", null)) != TYPE_INT:
			return false
		var st_fx: Variant = st.get("fx", null)
		if typeof(st_fx) != TYPE_DICTIONARY:
			return false
		for op in st_fx:
			if typeof(op) != TYPE_STRING and typeof(op) != TYPE_STRING_NAME:
				return false
			if typeof((st_fx as Dictionary)[op]) != TYPE_INT:
				return false
	var raw_hits: Variant = data.get("hits", [])
	var raw_heals: Variant = data.get("heals", [])
	var raw_log: Variant = data.get("log", [])
	if typeof(raw_hits) != TYPE_ARRAY or typeof(raw_heals) != TYPE_ARRAY \
			or typeof(raw_log) != TYPE_ARRAY:
		return false
	for h in raw_hits:
		if typeof(h) != TYPE_DICTIONARY:
			return false
		var hd: Dictionary = h
		if typeof(hd.get("target", null)) != TYPE_INT or typeof(hd.get("amount", null)) != TYPE_INT \
				or typeof(hd.get("seq", null)) != TYPE_INT:
			return false
		var hit_target := int(hd["target"])
		var hit_amount := int(hd["amount"])
		if hit_target < 0 or hit_target > 1 or hit_amount < 0:
			return false
	for h in raw_heals:
		if typeof(h) != TYPE_DICTIONARY:
			return false
		var hl: Dictionary = h
		if typeof(hl.get("target", null)) != TYPE_INT or typeof(hl.get("amount", null)) != TYPE_INT \
				or typeof(hl.get("seq", null)) != TYPE_INT:
			return false
		var heal_target := int(hl["target"])
		var heal_amount := int(hl["amount"])
		if heal_target < 0 or heal_target > 1 or heal_amount < 0:
			return false
	for f in SNAPSHOT_TOP_INT_FIELDS:
		if data.has(f) and typeof(data[f]) != TYPE_INT:
			return false
	# 事件 seq 必须连续并以 hits_seq/heals_seq 结尾：界面用「总数 - 长度 + 1」反推未消费
	# 事件的起点，跳号或倒序的坏包会让飘字重复或漏播。
	var hits_total := int(data.get("hits_seq", raw_hits.size()))
	var heals_total := int(data.get("heals_seq", raw_heals.size()))
	if hits_total < 0 or heals_total < 0:
		return false
	if hits_total < raw_hits.size() or heals_total < raw_heals.size():
		return false
	for i in range(raw_hits.size()):
		if int((raw_hits[i] as Dictionary)["seq"]) != hits_total - (raw_hits.size() - 1 - i):
			return false
	for i in range(raw_heals.size()):
		if int((raw_heals[i] as Dictionary)["seq"]) != heals_total - (raw_heals.size() - 1 - i):
			return false
	# _settled/_closed 会被 round_close/settle 幂等守卫直接读取；bool() 一个字典同样会抛错。
	for f in SNAPSHOT_TOP_BOOL_FIELDS:
		if data.has(f) and typeof(data[f]) != TYPE_BOOL:
			return false
	var new_winner := int(data.get("winner", -1))
	var new_attacker := int(data.get("attacker", 0))
	if new_winner < -1 or new_winner > 1:
		return false
	if new_attacker < 0 or new_attacker > 1:
		return false
	if view_idx == 1:
		if new_winner >= 0:
			new_winner = 1 - new_winner
		new_attacker = 1 - new_attacker

	# ctx 校验放在写入阶段之前，并且必须覆盖 _restore_ctx 的全部失败条件：
	# 写入阶段会先改写被复用的 Die，之后才调用 _restore_ctx；若它在这些校验之外失败，
	# 就会留下「新点数 + 旧血量/旧选骰」的错位状态，破坏「失败即不改状态」。
	# 归属不能用当前 attacker 判断：round_close 会翻转 attacker，而 _ctx_a/_ctx_d 仍指向
	# 上一回合的选骰，闭回合快照里 ctx_a 属于「旧攻击方」。因此只校验「同一 ctx 的骰
	# 必须同属一方，且攻防两个 ctx 不能同属一方」。
	var ctx_seen := {}     # die id -> 引用它的 ctx（同一颗骰不能被两个 ctx 同时引用）
	var ctx_owner := {}    # ctx_key -> 归属 view（该 ctx 的骰都判不出归属时为 -1）
	for ctx_key in ["ctx_a", "ctx_d"]:
		var src_ctx: Variant = data.get(ctx_key, {})
		if typeof(src_ctx) != TYPE_DICTIONARY:
			return false
		var rc: Dictionary = src_ctx
		var flags: Variant = rc.get("flags", {})
		var values: Variant = rc.get("values", [])
		var ctx_ids: Variant = rc.get("sel_ids", [])
		if typeof(flags) != TYPE_DICTIONARY or typeof(values) != TYPE_ARRAY \
				or typeof(ctx_ids) != TYPE_ARRAY:
			return false
		# flags 的取值会被 settle 直接参与整数/布尔运算：字符串/字典混进来会在
		# 「int(combo_count)」或「leech > 0」处抛错；未知键也不接受（结构必须严格）。
		var flag_dict: Dictionary = flags
		for key in flag_dict:
			if typeof(key) != TYPE_STRING and typeof(key) != TYPE_STRING_NAME:
				return false
			var fk := str(key)
			var fv: Variant = flag_dict[key]
			if fk in CTX_FLAG_INT_FIELDS:
				if typeof(fv) != TYPE_INT or int(fv) < 0:
					return false
			elif fk in CTX_FLAG_BOOL_FIELDS:
				if typeof(fv) != TYPE_BOOL:
					return false
			else:
				return false
		# values 参与瞬伤按对结算，只接受整数（快照由 Battle 生成，不会出现其他类型）。
		for v in values:
			if typeof(v) != TYPE_INT:
				return false
		var owner := -1
		for raw_id in ctx_ids:
			if typeof(raw_id) != TYPE_INT or not specs_by_id.has(int(raw_id)):
				return false
			var cid := int(raw_id)
			if ctx_seen.has(cid):
				return false
			ctx_seen[cid] = ctx_key
			# 骰池里的骰看 dice_owner；被移出骰池的曜彩骰只能看选骰表；都判不出就不参与归属校验。
			var o := -1
			if dice_owner.has(cid):
				o = int(dice_owner[cid])
			elif sel_owner.has(cid):
				o = int(sel_owner[cid])
			if o < 0:
				# ctx 里不在任何骰池/选骰表的骰只能是 round_close 后残留的曜彩骰；
				# 普通骰如果凭空出现会参与 eval_cond/点数求和，必须拒绝。
				var cspec: Dictionary = specs_by_id[cid]
				if str(cspec.get("yaocai", "")) == "":
					return false
			else:
				if owner >= 0 and owner != o:
					return false
				owner = o
		ctx_owner[ctx_key] = owner
		for f in ["atk_value", "bonus", "face_points"]:
			if typeof(rc.get(f, 0)) != TYPE_INT:
				return false
	if int(ctx_owner["ctx_a"]) >= 0 and int(ctx_owner["ctx_d"]) >= 0 \
			and int(ctx_owner["ctx_a"]) == int(ctx_owner["ctx_d"]):
		return false

	# 全部校验通过：此时才复用/创建 Die，并写回玩家骰子引用。
	var dice_by_id := {}
	for did in specs_by_id:
		var spec: Dictionary = specs_by_id[did]
		var d: Die = existing.get(did, null)
		if d == null:
			d = Die.new()
			Die.reserve_id(int(did))
			d.id = int(did)
		d.sides = int(spec.sides)
		d.value = int(spec.value)
		d.yaocai = str(spec.yaocai)
		d.face = int(spec.face)
		dice_by_id[int(did)] = d
	# 玩家对象也放在全部校验通过后创建。这里用 _make_player_base 而不是 _make_player：
	# 快照里的骰子按 id 复用/创建，不能再生成一批立刻被覆盖、且会推进 Die._next_id 的骰子。
	var new_players: Array = []
	var fields: Array = SNAPSHOT_INT_FIELDS + SNAPSHOT_BOOL_FIELDS
	for view_i in range(2):
		var sp: Dictionary = player_src[view_i]
		var p := _make_player_base(str(player_chars[view_i]), str(player_ycs[view_i]))
		for f in fields:
			if sp.has(f):
				p[f] = sp[f]
		p.strength = (sp.get("strength", []) as Array).duplicate(true)
		p.face_counts = (sp.get("face_counts", {1: 0, 4: 0}) as Dictionary).duplicate(true)
		var dice_arr: Array = []
		for raw_id in player_dice_ids[view_i]:
			dice_arr.append(dice_by_id[int(raw_id)])
		p.dice = dice_arr
		var sel_arr: Array = []
		for raw_id in player_sel_ids[view_i]:
			sel_arr.append(dice_by_id[int(raw_id)])
		p.sel = sel_arr
		new_players.append(p)

	var ctx_a: Variant = _restore_ctx(data.get("ctx_a", {}), dice_by_id)
	var ctx_d: Variant = _restore_ctx(data.get("ctx_d", {}), dice_by_id)
	if ctx_a == null or ctx_d == null:
		return false
	# 视图置换必须连同攻/防上下文与最终攻防值一起换边：attacker 已翻转，
	# 客机看到的 _ctx_a 必须是当前（镜像后）攻击方的上下文。
	var out_atk := int(data.get("atk_value", 0))
	var out_def := int(data.get("def_value", 0))
	if view_idx == 1:
		var swap_v := out_atk
		out_atk = out_def
		out_def = swap_v
		var swap_ctx: Variant = ctx_a
		ctx_a = ctx_d
		ctx_d = swap_ctx
	var new_stats: Array = [
		(src_stats[view_idx] as Dictionary).duplicate(true),
		(src_stats[1 - view_idx] as Dictionary).duplicate(true),
	]
	var new_hits: Array = []
	for h in data.get("hits", []):
		var row: Dictionary = (h as Dictionary).duplicate(true)
		if view_idx == 1:
			row["target"] = 1 - int(row.get("target", 0))
		new_hits.append(row)
	while new_hits.size() > HP_EVENT_MAX:
		new_hits.pop_front()
	var new_heals: Array = []
	for h in data.get("heals", []):
		var row: Dictionary = (h as Dictionary).duplicate(true)
		if view_idx == 1:
			row["target"] = 1 - int(row.get("target", 0))
		new_heals.append(row)
	while new_heals.size() > HP_EVENT_MAX:
		new_heals.pop_front()
	var new_log: Array = []
	for line in data.get("log", []):
		var s := str(line)
		new_log.append(_swap_log_view(s) if view_idx == 1 else s)
	# 恢复侧同样按 LOG_MAX 封顶：被改坏/伪造的超长日志不能撑爆客机内存与后续快照体积。
	while new_log.size() > LOG_MAX:
		new_log.pop_front()

	players = new_players
	stats = new_stats
	hits = new_hits
	heals = new_heals
	hits_seq = hits_total
	heals_seq = heals_total
	log = new_log
	# log_seq 是累计计数，至少不能小于当前保留条数，否则界面会误判“没有新事件”。
	log_seq = maxi(int(data.get("log_seq", new_log.size())), new_log.size())
	round = maxi(1, int(data.get("round", 1)))
	attacker = new_attacker
	winner = new_winner
	atk_value = out_atk
	def_value = out_def
	_settled = bool(data.get("_settled", false))
	_closed = bool(data.get("_closed", false))
	_ctx_a = ctx_a
	_ctx_d = ctx_d
	return true

# 普通骰总数：攻/防等级上限与选骰数封顶的唯一口径。
# 只统计 Die.CHAIN 中的骰型（与 _make_player 建骰口径一致）；pool 缺键按 0 处理，
# 未知键不计入，避免数据写错时等级上限与实际骰数不一致。
static func pool_count(p: Dictionary) -> int:
	var n := 0
	for sides in Die.CHAIN:
		n += int(p.cfg.pool.get(sides, 0))
	return n

# 攻击等级的唯一口径（静态，结算/界面/AI 共用）：atk_set 优先，否则 cfg.atk + atk_perm，
# 再按普通骰数封顶（用户裁决 2026-10-13）。AI 此前自行相加不封顶，口径会漂移。
static func atk_level(p: Dictionary) -> int:
	var base: int = int(p.atk_set) if int(p.atk_set) >= 0 else int(p.cfg.atk) + int(p.atk_perm)
	return mini(base, pool_count(p))

func atk_eff(p: Dictionary) -> int:
	return atk_level(p)

func def_eff(p: Dictionary) -> int:
	return mini(p.cfg.def + p.def_perm, pool_count(p))

func strength_total(p: Dictionary) -> int:
	var s := 0
	for e in p.strength:
		s += e.n
	return s

func heal(p: Dictionary, n: int, idx: int = -1, kind: String = "heal") -> int:
	if winner >= 0:
		return 0   # KO 后所有效果停止（含治疗）
	if n <= 0 or p.hp <= 0:
		return 0   # 已阵亡不复活（KO 后所有效果停止）
	var before: int = p.hp
	p.hp = mini(p.hp + n, p.hp_max)
	var actual: int = p.hp - before
	if actual > 0:
		# 结算内部调用都传入明确的玩家索引；可选参数只兼容测试/外部旧调用，
		# 避免两名玩家字典内容相同时 players.find() 命中错误目标。
		var target: int = idx if _valid_idx(idx) else players.find(p)
		if target >= 0:
			heals_seq += 1
			heals.append({"seq": heals_seq, "target": target, "amount": actual})
			while heals.size() > HP_EVENT_MAX:
				heals.pop_front()
			_append_log("heal target player%d amount %d kind %s" % [target, actual, kind])
	return actual

func damage(p: Dictionary, n: int, idx: int, dealer: int = -1, kind: String = "") -> int:
	if not _valid_idx(idx):
		return 0
	if dealer >= 0 and not _valid_idx(dealer):
		return 0
	if winner >= 0:
		return 0
	if n <= 0 or p.hp <= 0:
		return 0
	var before: int = p.hp
	if p.unyielding_round and p.hp - n <= 0:
		p.hp = 1
	else:
		p.hp = maxi(0, p.hp - n)
	var actual: int = before - p.hp
	# 战绩统计与实际扣血同口径（溢出击杀、不屈保命时名义伤害 ≠ 实际掉血），
	# 与 hits 掉血事件、界面飘字、战绩统计一致
	stats[idx].dmg_taken += actual
	if dealer >= 0:
		stats[dealer].dmg_dealt += actual
	if actual > 0:
		hits_seq += 1
		hits.append({"seq": hits_seq, "target": idx, "amount": actual, "kind": kind})
		while hits.size() > HP_EVENT_MAX:
			hits.pop_front()
		var log_kind: String = kind if kind != "" else "main"
		var dealer_txt: String = "none" if dealer < 0 else "player%d" % dealer
		_append_log("dmg dealer %s target player%d amount %d kind %s" % [
			dealer_txt, idx, actual, log_kind])
	if p.hp <= 0 and winner < 0:
		winner = 1 - idx
		_append_log("KO: player%d" % idx)
	return actual

# 骰点总和：结算、AI、界面预览/总计共用的唯一口径
static func dice_sum(dice: Array) -> int:
	var s := 0
	for d in dice:
		s += d.value
	return s

# 对子数（按值分组后每组 floor(数量/2) 之和）：结算与 AI 估值共用的唯一口径
static func pairs_count(values: Array) -> int:
	var counts := {}
	for v in values:
		counts[v] = counts.get(v, 0) + 1
	var pairs := 0
	for v in counts:
		pairs += int(counts[v]) / 2
	return pairs

# 纯函数：只读条件定义、玩家状态、本次选择与上下文；AI 估值与界面预期效果共用
static func eval_cond(c: Dictionary, p: Dictionary, sel: Array, ctx: Dictionary) -> bool:
	var values: Array = []
	for d in sel:
		values.append(d.value)
	match c.t:
		"always": return true
		"count_le": return sel.size() <= c.n
		"count_eq": return sel.size() == c.n
		"all_eq_value":
			for v in values:
				if v != c.v:
					return false
			return values.size() > 0
		"not_all_eq_value":
			for v in values:
				if v != c.v:
					return true
			return false
		"pairs_ge": return pairs_count(values) >= c.n
		"full_hp": return p.hp == p.hp_max
		"all_even":
			for v in values:
				if v % 2 != 0:
					return false
			return values.size() > 0
		"has_pair": return pairs_count(values) >= 1
		"all_same":
			for v in values:
				if v != values[0]:
					return false
			return values.size() > 0
		"sum_ge": return ctx.get("atk_value", 0) >= c.n
		"dmg_ge": return ctx.get("dmg", 0) >= c.n
		"dmg_le": return ctx.get("dmg", 0) >= 1 and ctx.get("dmg", 0) <= c.n
		"yc_triggered_ge": return p.yc_triggered >= c.n
		"accum_ge": return p.accum >= c.n
	return false

func _log_fx(holder_idx: int, op: String, n: int = 0, pct: int = 0) -> void:
	_append_log("fx holder player%d op %s n %d pct %d" % [holder_idx, op, n, pct])

func apply_fx(fx: Dictionary, holder: Dictionary, holder_idx: int, opp: Dictionary, ctx: Dictionary) -> void:
	# ctx 允许是最小上下文（on_damaged/round_end 不建完整 commit 上下文）：缺键补默认值
	if not ctx.has("flags"):
		ctx["flags"] = {}
	var flags: Dictionary = ctx.flags
	stats[holder_idx].fx[fx.op] = stats[holder_idx].fx.get(fx.op, 0) + 1
	var fx_n: int = int(fx.get("n", 0))
	var fx_pct: int = int(fx.get("pct", 0))
	match fx.op:
		# 多来源连击叠加（用户裁决 2026-11-11）：每个来源各记 1 段，settle() 逐段结算
		"combo":
			flags.combo_count = flags.get("combo_count", 0) + 1
			_log_fx(holder_idx, "combo", fx_n)
		"pierce":
			flags.pierce = true
			_log_fx(holder_idx, "pierce", fx_n)
		"atk_add":
			ctx.bonus = ctx.get("bonus", 0) + fx_n
			_log_fx(holder_idx, "atk_add", fx_n)
		"upgrade_sel":
			for d in ctx.get("sel", []):
				if not d.is_yaocai():
					d.upgrade()
			_log_fx(holder_idx, "upgrade_sel", fx_n)
		"hack":
			holder.hack_pending = true
			_log_fx(holder_idx, "hack", fx_n)
		"instant":
			damage(opp, fx_n, 1 - holder_idx, holder_idx, "instant")
		"instant_per_pair":
			damage(opp, pairs_count(ctx.get("values", [])) * fx_n, 1 - holder_idx, holder_idx, "instant")
		"thorns":
			holder.thorns += fx_n
			_log_fx(holder_idx, "thorns", fx_n)
		"field":
			holder.field = true
			_log_fx(holder_idx, "field", fx_n)
		"unyielding":
			holder.unyielding_round = true
			_log_fx(holder_idx, "unyielding", fx_n)
		"unyielding_once":
			if not holder.unyielding_used:
				holder.unyielding_used = true
				holder.unyielding_round = true
				_log_fx(holder_idx, "unyielding_once", fx_n)
		"heal_same":
			heal(holder, int(ctx.get("face_points", 0)), holder_idx, "heal_same")
		"heal":
			heal(holder, fx_n, holder_idx, "heal")
		"strength":
			holder.strength.append({"n": fx_n, "expire": round + 1})
			_log_fx(holder_idx, "strength", fx_n)
		"strength_set":
			holder.strength = [{"n": int(int(ctx.get("atk_value", 0)) * fx_pct / 100.0), "expire": -1}]
			_log_fx(holder_idx, "strength_set", fx_n, fx_pct)
		"leech":
			flags.leech = fx_pct
			_log_fx(holder_idx, "leech", fx_n, fx_pct)
		"yaocai_use_add":
			if not holder.yc_rolled:
				holder.yc_uses += fx_n
				_log_fx(holder_idx, "yaocai_use_add", fx_n)
		"leap_perm":
			holder.leap_perm = true
			_log_fx(holder_idx, "leap_perm", fx_n)
		"atk_level_add":
			holder.atk_perm += fx_n
			_log_fx(holder_idx, "atk_level_add", fx_n)
		"def_level_add":
			if fx.get("dur", "") == "next_defense":
				holder.def_pending += fx_n
			else:
				holder.def_perm += fx_n
			_log_fx(holder_idx, "def_level_add", fx_n)
		"counter":
			holder.counter_pending = true
			_log_fx(holder_idx, "counter", fx_n)
		"atk_level_set":
			holder.atk_set = fx_n
			_log_fx(holder_idx, "atk_level_set", fx_n)
		"mingding":
			pass

# 可用性判定唯一实现：yaocai_reason() 返回 "" 即当前可用。
# 旧实现两份条件链（布尔版/中文原因版）容易在新增使用条件时漂移。
func yaocai_usable(idx: int, phase: String) -> bool:
	return yaocai_reason(idx, phase) == ""

# 不可用原因（中文，供界面提示）；返回 "" 表示当前可用
func yaocai_reason(idx: int, phase: String) -> String:
	if not _valid_idx(idx):
		return "无效玩家"
	if winner >= 0:
		return "对局已结束"
	var p: Dictionary = players[idx]
	if not p.sel.is_empty():
		return "本回合已提交"
	if p.yc_name == "":
		return "无曜彩骰"
	if not GameData.YAOCAI.has(p.yc_name):
		return "曜彩配置无效"
	if p.yc_uses <= 0:
		return "次数已用完"
	if p.yc_rolled:
		return "本回合已投过"
	var use: Dictionary = GameData.YAOCAI[p.yc_name].use
	var phase_txt: String = ""
	if use.has("phase") and phase != use.phase:
		phase_txt = "仅%s时可用" % ("防御" if use.phase == "defense" else "攻击")
	match use.t:
		"any": return ""
		"phase": return phase_txt
		"round_ge":
			if phase_txt != "":
				return phase_txt
			if round < use.n:
				return "第%d回合起" % use.n
			return ""
		"round_le":
			if phase_txt != "":
				return phase_txt
			if round > use.n:
				return "仅前%d回合" % use.n
			return ""
		"accum_face":
			if phase_txt != "":
				return phase_txt
			var cnt: int = p.face_counts.get(use.v, 0)
			if cnt < use.n:
				return "需累计%d次%d点" % [use.n, use.v]
			return ""
	return "当前不可用"

func roll_yaocai(idx: int, phase: String) -> bool:
	# 兜底：次数/本回合已投/使用条件/胜负任一不满足都不消耗、不入池
	if _settled or _closed:
		return false
	if not yaocai_usable(idx, phase):
		return false
	var p: Dictionary = players[idx]
	var d := Die.new()
	d.yaocai = p.yc_name
	d.roll(rng)
	p.dice.append(d)
	p.yc_uses -= 1
	p.yc_rolled = true
	stats[idx].fx["yaocai"] = stats[idx].fx.get("yaocai", 0) + 1
	_append_log("yc roll p%d %s face%d=%d" % [idx, p.yc_name, d.face, d.value])
	return true

func rerolls_left(idx: int) -> int:
	if not _valid_idx(idx):
		return 0
	return players[idx].rerolls

func do_reroll(idx: int, dice: Array) -> Array:
	if not _valid_idx(idx) or winner >= 0 or idx != attacker or _settled or _closed:
		return []
	var p: Dictionary = players[idx]
	if not p.sel.is_empty():
		return []   # 已提交：选骰点数锁定，不能再重投改写
	if dice.is_empty() or p.rerolls <= 0:
		return []
	# 严格只接受本方骰子；传入对方骰/非骰对象直接拒绝，避免重投对方骰
	var picks: Array = []
	for d in dice:
		if not p.dice.has(d):
			return []
		if not picks.has(d):
			picks.append(d)
	# 命定曜彩骰无法取消选中：只要发生重投，就必须把它一起重投（用户 2026-11-11 澄清）。
	# 返回值是实际重投的骰子，调用方应以它驱动 3D 演出，避免漏演强制加入的命定骰。
	for d in p.dice:
		if is_mingding(d) and not picks.has(d):
			picks.append(d)
	if picks.is_empty():
		return []
	for d in picks:
		d.roll(rng)
	p.rerolls -= 1
	stats[idx].fx["reroll"] = stats[idx].fx.get("reroll", 0) + 1
	return picks

func selection_count(idx: int, phase: String) -> int:
	if not _valid_idx(idx) or (phase != "attack" and phase != "defense"):
		return 0
	var p: Dictionary = players[idx]
	var n: int
	if phase == "attack":
		n = atk_eff(p)
	else:
		n = def_eff(p) + p.def_pending
	# 等级增加上限 = 普通骰子数量（用户裁决 2026-10-13）；再钳制到本回合实际可用骰数
	# （被动可令攻/防等级无限累积——数学洞穿+1、AI学院受伤+1，超池则人类软锁、AI 枚举越界）
	n = mini(n, pool_count(p))
	return mini(n, p.dice.size())

# 曜彩面表下标守卫：面数由 GameData.YAOCAI 数据驱动（当前均为 6 面），
# 非法曜彩/面号返回 false，避免各处重复写 face < 0 or face >= 6
func _yaocai_face_valid(d: Die) -> bool:
	if not d.is_yaocai() or not GameData.YAOCAI.has(d.yaocai):
		return false
	var faces: Array = GameData.YAOCAI[d.yaocai].faces
	return d.face >= 0 and d.face < faces.size()

# 曜彩骰当前面是否带「命定」：投出后必须被选中，且重投时不能被排除在外
func is_mingding(d: Die) -> bool:
	if not _yaocai_face_valid(d):
		return false
	for fx in GameData.YAOCAI[d.yaocai].faces[d.face].fx:
		if fx.op == "mingding":
			return true
	return false

func _enforce_mingding(p: Dictionary, sel: Array, count: int) -> Array:
	# 命定骰全部强制入选；等级截断只允许牺牲非命定骰（当前每回合最多 1 颗曜彩骰，
	# 多命定 + count 过小的数据组合不可达；真出现时保留全部命定，不互相挤掉）
	for d in p.dice:
		if is_mingding(d) and not sel.has(d):
			sel.append(d)
	if count > 0:
		while sel.size() > count:
			var worst: Die = null
			for cand in sel:
				if is_mingding(cand):
					continue
				if worst == null or cand.value < worst.value:
					worst = cand
			if worst == null:
				break
			sel.erase(worst)
	return sel

func commit_selection(idx: int, phase: String, sel_in: Array) -> bool:
	if not _valid_idx(idx):
		return false
	# 回合已结算/已关闭后不再接受任何选骰：迟到的 commit 会绕过结算顺序，
	# 在 settle 之后追加瞬伤/被动/攻防值，破坏权威快照与幂等边界。
	if _settled or _closed:
		return false
	# 注：KO 后本入口仍接受提交（keywords `_t_ko_commit_stop` 用它验证“被击倒方 commit 不结算效果”），
	# 但下方曜彩面/攻防被动/瞬伤等所有效果都由 winner<0 守卫跳过；不要误加入口级 KO 拒绝。
	if phase != "attack" and phase != "defense":
		return false
	if phase != ("attack" if idx == attacker else "defense"):
		return false
	var p: Dictionary = players[idx]
	if not p.sel.is_empty():
		return false   # 本回合已提交：禁止二次提交（防双击/网络重放二次触发瞬伤、治愈、被动）
	var opp: Dictionary = players[1 - idx]
	var count := selection_count(idx, phase)
	# 严格只接受本方骰子；重复项/对方骰/非骰对象直接拒绝
	var sel: Array = []
	for d in sel_in:
		if not p.dice.has(d) or sel.has(d):
			return false
		sel.append(d)
	if count > 0:
		while sel.size() > count:
			sel.pop_back()
		while sel.size() < count:
			var added := false
			for die in p.dice:
				if not sel.has(die):
					sel.append(die)
					added = true
					break
			if not added:
				break
	elif sel.is_empty() and not p.dice.is_empty():
		# 少年班自由选骰的规则下限是「至少 1 颗」；空选会让 count_le 误触发连击
		sel.append(p.dice[0])
	sel = _enforce_mingding(p, sel, count)
	# 曜彩面效果表下标守卫（非法曜彩/面号直接拒绝，避免 faces[face] 越界）
	for d in sel:
		if d.is_yaocai() and not _yaocai_face_valid(d):
			return false
	if phase == "defense":
		p.counter_round = p.counter_pending
		p.counter_pending = false
		p.def_pending = 0
	p.sel = sel
	var values: Array = []
	for d in sel:
		values.append(d.value)
		if d.value == 1 or d.value == 4:
			p.face_counts[d.value] = p.face_counts.get(d.value, 0) + 1
		if d.is_yaocai():
			var face_fx: Array = GameData.YAOCAI[d.yaocai].faces[d.face].fx
			if face_fx.size() > 0:
				p.yc_triggered += 1
	var ctx := {"flags": {}, "sel": sel, "values": values, "atk_value": 0, "bonus": 0, "face_points": 0}
	# 一方 KO 后所有效果不再结算（用户裁决 2026-10-16）：commit 阶段的曜彩面效果
	# 与攻防被动（含瞬伤）全部跳过——被击倒方的瞬伤不再打到已获胜方
	if winner < 0:
		for d in sel:
			if winner >= 0:
				break
			if d.is_yaocai():
				ctx.face_points = d.value
				for fx in GameData.YAOCAI[d.yaocai].faces[d.face].fx:
					if winner >= 0:
						break
					apply_fx(fx, p, idx, opp, ctx)
		for pas in p.cfg.passives:
			if winner >= 0:
				break
			# 第一轮只评估非 sum_ge 的 attack 被动；sum_ge 依赖攻击值，留到下面攻击值算出后评估，
			# 避免条件 n≤0 时被提前触发一次
			if pas.t == phase and not (phase == "attack" and pas.c.t == "sum_ge") and eval_cond(pas.c, p, sel, ctx):
				for fx in pas.fx:
					if winner >= 0:
						break
					apply_fx(fx, p, idx, opp, ctx)
	if phase == "attack":
		atk_value = dice_sum(sel) + strength_total(p) + ctx.get("bonus", 0)
		ctx.atk_value = atk_value
		if winner < 0:
			for pas in p.cfg.passives:
				if winner >= 0:
					break
				# 「攻击时·攻击值≥N」类被动必须在此判定（条件依赖本次攻击值，效果只给下次防御加成）；
				# 「攻击后」被动不在这里结算——见 settle() 中攻击结算之后（用户裁决 2026-11-11：不参与本次伤害）
				if pas.t == "attack" and pas.c.t == "sum_ge" and eval_cond(pas.c, p, sel, ctx):
					for fx in pas.fx:
						if winner >= 0:
							break
						apply_fx(fx, p, idx, opp, ctx)
			# sum_ge 效果若写入 ctx.bonus（未来数据带 atk_add），重算一次，保证 commit 的
			# atk_value 与 settle 用同一 bonus 口径；当前网安只有 def_level_add/counter，数值不变
			atk_value = dice_sum(sel) + strength_total(p) + int(ctx.get("bonus", 0))
			ctx.atk_value = atk_value
		_ctx_a = ctx
	else:
		def_value = dice_sum(sel) + p.toughness + ctx.get("bonus", 0)
		_ctx_d = ctx
	return true

func round_open() -> void:
	if players.size() != 2:
		return
	if attacker < 0 or attacker >= players.size():
		push_error("Battle.round_open: attacker 越界 %d，重置为 0" % attacker)
		attacker = 0
	_settled = false
	_closed = false
	# 清掉上一回合的上下文，避免防御阶段被跳过（攻方 commit 瞬伤致胜）时
	# settle 仍读到上一回合的 bonus/攻防值
	_ctx_a = _empty_ctx()
	_ctx_d = _empty_ctx()
	atk_value = 0
	def_value = 0
	for p in players:
		p.leap_round = p.leap_perm
		p.sel = []
		p.rerolls = 0   # 防守方/上回合残留的重投次数不得带进新回合
		p.rolled = false   # 每回合每人只允许 roll_phase 一次
		p.hack_pending = false   # 骇入仅在授予它的那一回合结算，KO 等跳过路径不得残留到下一回合
	players[attacker].rerolls = 2

func roll_phase(idx: int) -> void:
	if not _valid_idx(idx) or winner >= 0 or _settled or _closed:
		return
	var p: Dictionary = players[idx]
	if p.rolled:
		return   # 重复投掷：点数已确定，不得再次随机改写
	p.rolled = true
	for die in p.dice:
		if not die.is_yaocai():
			die.roll(rng)

func _apply_leap(idx: int) -> void:
	var p: Dictionary = players[idx]
	if not p.leap_round:
		return
	var best_v := -1
	var targets: Array = []
	for d in p.sel:
		if d.is_yaocai():
			continue
		if best_v < 0 or d.value < best_v:
			best_v = d.value
			targets = [d]
		elif d.value == best_v:
			targets.append(d)
	if targets.size() > 0:
		var pick: Die = targets[rng.randi_range(0, targets.size() - 1)]
		pick.value = pick.sides
		_log_fx(idx, "leap_apply", pick.sides)

# 结算前骇入：把对手已选骰中点数最大的一颗（并列随机取）变为 2；不作用于曜彩骰
func _apply_hacks() -> void:
	for i in range(players.size()):
		var p: Dictionary = players[i]
		if not p.hack_pending:
			continue
		p.hack_pending = false
		var best_v := -1
		var targets: Array = []
		for die in players[1 - i].sel:
			if die.is_yaocai():
				continue
			if die.value > best_v:
				best_v = die.value
				targets = [die]
			elif die.value == best_v:
				targets.append(die)
		if targets.size() > 0:
			var pick: Die = targets[rng.randi_range(0, targets.size() - 1)]
			pick.value = 2
			_log_fx(i, "hack_apply", 2)

func _empty_summary() -> Dictionary:
	return {"dmg": 0, "dmg2": 0, "combo_n": 0, "counter": 0, "atk": 0, "def": 0, "pierce": false}

# 主伤害与每段连击共用的有效伤害公式：洞穿取攻击值并无视防御/力场，力场挡下普通伤害
func _damage_after_defense(atk: int, def: int, pierce: bool, field: bool) -> int:
	if pierce:
		return atk
	if field:
		return 0
	return maxi(0, atk - def)

func _empty_ctx() -> Dictionary:
	# settle 在 commit 前被调用（非法/异常路径）时也要有可读的 flags，不能是空字典
	return {"flags": {}, "sel": [], "values": [], "atk_value": 0, "bonus": 0, "face_points": 0}

# 结算顺序：跃升/骇入先改点 → 重算攻防值 → 荆棘 → 主伤害/连击/洞穿/反击 → 攻击后被动 → 中毒
# 跃升与骇入同时结算时先跃升后骇入（用户裁决 2026-10-16）：骇入会把跃升刚升上来的骰打掉
# 任何改骰点数的效果必须放在求和之前，否则伤害用旧值（骇入曾因此失效）
func settle() -> Dictionary:
	if players.size() != 2 or not _valid_idx(attacker):
		return _empty_summary()
	if _settled:
		return _empty_summary()   # 同一回合重复 settle 不二次结算
	_settled = true
	var a := attacker
	var d := 1 - a
	var A: Dictionary = players[a]
	var D: Dictionary = players[d]
	var summary := _empty_summary()
	# commit 阶段瞬伤可能已分出胜负：跃升/骇入也属于「效果」，KO 后不得再改点
	if winner < 0:
		_apply_leap(a)
		_apply_leap(d)
		_apply_hacks()
	atk_value = dice_sum(A.sel) + strength_total(A) + _ctx_a.get("bonus", 0)
	def_value = dice_sum(D.sel) + D.toughness + _ctx_d.get("bonus", 0)
	summary.atk = atk_value
	summary.def = def_value
	summary.pierce = _ctx_a.flags.get("pierce", false)
	for i in range(players.size()):
		var p: Dictionary = players[i]
		# 一方 KO 后所有效果不再结算（用户裁决 2026-10-16）：荆棘与连击/反击/中毒口径一致
		# （commit 阶段瞬伤致死时 winner 已定，荆棘不扣血、层数保留）
		if winner < 0 and p.thorns > 0:
			var t: int = p.thorns
			p.thorns = 0
			damage(p, t, i, -1, "thorns")
	if winner >= 0:
		return summary
	var dmg := _damage_after_defense(atk_value, def_value, _ctx_a.flags.get("pierce", false), D.field)
	summary.dmg = dmg
	damage(D, dmg, d, a, "main")
	# 被击倒后不再触发受伤被动（与连击/反击的 winner 守卫一致；用户裁决 2026-10-15）
	if winner < 0:
		_eval_on_damaged(D, d, A, dmg)
	# 一方 KO 后所有效果不再结算（用户裁决 2026-10-16）：虹吸/中毒与连击/反击/受伤被动口径一致
	if winner < 0 and _ctx_a.flags.get("leech", 0) > 0:
		heal(A, int(dmg * _ctx_a.flags.leech / 100.0), a, "leech")
	# 多来源连击叠加（用户裁决 2026-11-11）：N 个来源 = 主伤害之后再结算 N 段连击
	# （少年班/物理学院被动 + 重复试验面 4+连击可同时触发）；每段独立判定 KO/受伤被动/虹吸
	var combo_n: int = int(_ctx_a.flags.get("combo_count", 0))
	for _ci in range(combo_n):
		if winner >= 0:
			break
		var dmg2 := _damage_after_defense(atk_value, def_value, _ctx_a.flags.get("pierce", false), D.field)
		summary.dmg2 += dmg2
		summary.combo_n += 1
		damage(D, dmg2, d, a, "combo")
		if winner < 0:
			_eval_on_damaged(D, d, A, dmg2)
		if winner < 0 and _ctx_a.flags.get("leech", 0) > 0:
			heal(A, int(dmg2 * _ctx_a.flags.leech / 100.0), a, "leech")
	# 洞穿无视一切防御（用户 2026-11-10 重申）：防御值不参与伤害，也不满足「防御值更大」的反击条件，
	# 带洞穿的攻击不再触发对方反击
	if winner < 0 and D.counter_round and def_value > atk_value and not summary.pierce:
		summary.counter = def_value - atk_value
		damage(A, summary.counter, a, d, "counter")
	# 地球「攻击后：力量层数设置为本次攻击值的 50%/100%」在攻击结算（主伤害/连击/反击）之后、
	# 中毒之前生效（用户裁决 2026-11-11：不得反过来抬升本次伤害；治愈同样在攻击结算后）。
	# 之前放在 commit 里，strength_set 写入的新力量会被 settle 重算攻击值时吃进本次伤害。
	if winner < 0:
		_ctx_a.atk_value = atk_value   # 跃升/骇入可能已改点，按最终攻击值取百分比
		for pas in A.cfg.passives:
			if winner >= 0:
				break
			if pas.t == "attack_after" and eval_cond(pas.c, A, A.sel, _ctx_a):
				for fx in pas.fx:
					if winner >= 0:
						break
					apply_fx(fx, A, a, D, _ctx_a)
	# 中毒同口径：一方 KO 后不再结算（含层数递减）；先结算方毒发致死后，
	# 后结算方的中毒也不再扣血/减层（与荆棘循环的逐迭代 winner 守卫一致）
	if winner < 0:
		for i in range(players.size()):
			var p: Dictionary = players[i]
			if winner < 0 and p.poison > 0:
				damage(p, p.poison, i, -1, "poison")
				p.poison -= 1
	return summary

# 「受到伤害」类被动：仅防御时、仅正式结算伤害（主伤害与每段连击逐次判定），
# 不含荆棘/中毒/反击/瞬伤等其他掉血（用户裁决 2026-10-13）
func _eval_on_damaged(D: Dictionary, d: int, A: Dictionary, dmg: int) -> void:
	for pas in D.cfg.passives:
		if winner >= 0:
			break
		if pas.t == "on_damaged" and eval_cond(pas.c, D, D.sel, {"dmg": dmg}):
			for fx in pas.fx:
				if winner >= 0:
					break
				# instant / 等级成长等统一走 apply_fx：保证战绩「触发」统计与 commit 阶段同口径
				apply_fx(fx, D, d, A, {"flags": {}, "sel": D.sel, "values": [], "atk_value": 0, "bonus": 0})

func round_close() -> bool:
	if players.size() != 2 or not _valid_idx(attacker):
		return false
	if not _settled:
		return false   # 必须先 settle 再关回合：避免 accum 吃旧攻防值/在无结算情况下推进回合
	if _closed:
		return false   # 同一回合重复 round_close 不二次加 accum/触发被动/增回合
	_closed = true
	var a := attacker
	var d := 1 - a
	players[a].accum += atk_value
	players[d].accum += def_value
	for idx in [a, d]:
		var p: Dictionary = players[idx]
		var opp: Dictionary = players[1 - idx]
		# 回合结束被动同口径：一方 KO 后不再结算（用户裁决 2026-10-16）
		if winner < 0:
			for pas in p.cfg.passives:
				if winner >= 0:
					break
				if pas.t == "round_end" and eval_cond(pas.c, p, p.sel, {"atk_value": atk_value}):
					for fx in pas.fx:
						if winner >= 0:
							break
						apply_fx(fx, p, idx, opp, {"flags": {}, "sel": [], "values": [], "atk_value": atk_value, "bonus": 0})
	for p in players:
		var keep: Array = []
		for e in p.strength:
			if e.expire < 0 or e.expire > round:
				keep.append(e)
		p.strength = keep
		p.field = false
		p.unyielding_round = false
		p.counter_round = false
		p.yc_rolled = false
		p.leap_round = false
		var keep_dice: Array = []
		for die in p.dice:
			if not die.is_yaocai():
				keep_dice.append(die)
		p.dice = keep_dice
	attacker = 1 - attacker
	round += 1
	return true
