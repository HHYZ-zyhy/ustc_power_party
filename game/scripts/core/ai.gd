class_name AIController
extends RefCounted

# AI：通用贪心评分 + 角色专属选骰/重投策略（2026-12-05 强化）。
# 角色策略依据 `参考素材/AI强化参考/*.cpp`（只读）与实测镜像对局：
# 物理按「两段伤害减防」精确估值；化学追全偶数升级；地球追全 6；数学追全 4 洞穿；
# 少年班单颗最高骰（洞穿+连击）；核科学防御追对子瞬伤；其余角色通用评分。
# 无被动条件的角色用「低于/接近期望值就重投」的期望值重投，实测远强于固定阈值。
# 曜彩骰不参与重投（面效果按当前面结算，避免为了点数重掷掉关键面）。

func _combos(pool: Array, k: int) -> Array:
	if k == 0:
		# 攻击等级 0（少年班）：枚举所有非空子集（含曜彩骰最多 6 颗）
		var result: Array = []
		for mask in range(1, 1 << pool.size()):
			var combo: Array = []
			for i in range(pool.size()):
				if mask & (1 << i):
					combo.append(pool[i])
			result.append(combo)
		return result
	return combinations(pool, k)

# 精确 k 组合（k=0 返回一个空组合）；battle_ui 的逐骰提示也用它穷举可能选择
static func combinations(pool: Array, k: int) -> Array:
	var result: Array = []
	_combine_rec(pool, k, 0, [], result)
	return result

static func _combine_rec(pool: Array, k: int, start: int, idx: Array, result: Array) -> void:
	if idx.size() == k:
		var combo: Array = []
		for i in idx:
			combo.append(pool[i])
		result.append(combo)
		return
	for i in range(start, pool.size()):
		idx.append(i)
		_combine_rec(pool, k, i + 1, idx, result)
		idx.pop_back()

func _trigger_bonus(p: Dictionary, combo: Array, phase: String) -> float:
	var values: Array = []
	for d in combo:
		values.append(d.value)
	var sum := Battle.dice_sum(combo)
	var bonus := 0.0
	var ptype := "attack" if phase == "attack" else "defense"
	for pas in p.cfg.passives:
		if pas.t != ptype:
			continue
		# 条件判定与正式结算完全同口径（唯一实现：Battle.eval_cond）
		if not Battle.eval_cond(pas.c, p, combo, {"atk_value": sum}):
			continue
		for fx in pas.fx:
			match fx.op:
				"combo": bonus += sum * 0.5
				"pierce": bonus += sum * 0.6
				"atk_add": bonus += fx.n
				"upgrade_sel": bonus += 4.0
				"hack": bonus += 3.0
				"instant_per_pair": bonus += float(fx.n) * Battle.pairs_count(values)
				"leech": bonus += sum * 0.25
				"unyielding_once":
					if not p.unyielding_used:
						bonus += 6.0
	bonus += _yaocai_bonus(p, combo, sum)
	return bonus

# 曜彩面效果估值（通用评分与核科学专属评分共用；不重复计算角色被动）
func _yaocai_bonus(p: Dictionary, combo: Array, sum: int) -> float:
	var bonus := 0.0
	for d in combo:
		if not d.is_yaocai():
			continue
		var faces: Array = GameData.YAOCAI[d.yaocai].faces
		# 未投出的曜彩骰 face=-1：GDScript 负下标会静默取到最后一面，必须显式跳过，
		# 否则 AI 会把一颗 0 点、还没投的曜彩骰当成有面效果的高价值骰选进去。
		if d.face < 0 or d.face >= faces.size():
			continue
		for fx in faces[d.face].fx:
			match fx.op:
				"combo": bonus += sum * 0.5
				"hack": bonus += 3.0
				"instant": bonus += fx.n
				"heal_same": bonus += d.value * 0.5 if p.hp < p.hp_max else 0.0
				"field": bonus += 8.0
				"unyielding": bonus += 6.0
				"strength": bonus += fx.n * 0.5
	return bonus

# ---------------- 通用选骰 ----------------

# 被动里的规则数值一律从 gamedata 读，AI 不写死：xlsx 改数值后估值不会静默漂移。
# 按「时机 + 条件类型 + 效果 op」定位唯一被动，取效果的 n。
static func _passive_fx_n(p: Dictionary, t: String, cond_t: String, op: String) -> int:
	for pas in p.cfg.passives:
		if str(pas.t) != t:
			continue
		var c: Variant = pas.get("c", null)
		if cond_t != "" and (typeof(c) != TYPE_DICTIONARY or str((c as Dictionary).get("t", "")) != cond_t):
			continue
		for fx in pas.fx:
			if str(fx.op) == op and fx.has("n"):
				return int(fx.n)
	return 0

# 同上，取条件的 v（all_eq_value 的目标点数等）。
static func _passive_cond_v(p: Dictionary, t: String, cond_t: String) -> int:
	for pas in p.cfg.passives:
		if str(pas.t) != t:
			continue
		var c: Variant = pas.get("c", null)
		if typeof(c) != TYPE_DICTIONARY:
			continue
		var cd: Dictionary = c
		if str(cd.get("t", "")) == cond_t and cd.has("v"):
			return int(cd.v)
	return 0

func choose_selection(p: Dictionary, phase: String, count: int) -> Array:
	if phase == "attack":
		var special := _special_attack_selection(p, count)
		if not special.is_empty():
			return special
	else:
		var defense := _special_defense_selection(p, count)
		if not defense.is_empty():
			return defense
	return _generic_selection(p, phase, count)

# 防御选骰：按角色防御被动分派；无防御被动的角色走「有效防御点最大」。
func _special_defense_selection(p: Dictionary, count: int) -> Array:
	match str(p.char_id):
		"nuclear":
			return _nuclear_pick(p, count, "defense")  # 对子 → 瞬伤（攻防都生效，数值按阶段读取）
	return _max_defense(p, count)

# 通用防御：防御点数 + 防御被动/曜彩面价值；不用通用评分的 14 点封顶，
# 否则 15 点与 18 点同分，会按组合枚举顺序停在中低点数上。
func _max_defense(p: Dictionary, count: int) -> Array:
	var combos := _combos(p.dice, count)
	if combos.is_empty():
		return []
	var best: Array = combos[0]
	var best_score := -1e9
	var best_sum := -1
	for combo in combos:
		var sum := Battle.dice_sum(combo)
		var score := float(sum) + _trigger_bonus(p, combo, "defense")
		if score > best_score or (is_equal_approx(score, best_score) and sum > best_sum):
			best_score = score
			best_sum = sum
			best = combo
	return best

func _generic_selection(p: Dictionary, phase: String, count: int) -> Array:
	var combos := _combos(p.dice, count)
	if combos.is_empty():
		return []
	var best: Array = combos[0]
	var best_score := -1e9
	var opp_est := 3.5 * 3 if phase == "attack" else 3.5 * 4
	for combo in combos:
		var sum := Battle.dice_sum(combo)
		var bonus := _trigger_bonus(p, combo, phase)
		var score: float
		if phase == "attack":
			score = maxf(0.0, sum + bonus - opp_est) + bonus
		else:
			score = -maxf(0.0, opp_est - sum) + bonus
		if score > best_score:
			best_score = score
			best = combo
	return best

# ---------------- 角色专属攻击选骰 ----------------

func _special_attack_selection(p: Dictionary, count: int) -> Array:
	match str(p.char_id):
		"physics":
			return _physics_exact_pick(p, count)
		"chem":
			return _chem_pick(p, count)
		"earth":
			return _earth_pick(p, count)
		"math":
			return _math_pick(p, count)
		"shaonianban":
			return _shaonian_pick(p)
		"life":
			return _life_pick(p, count)
		"cyber":
			return _cyber_pick(p, count)
		"ai":
			return _ai_pick(p, count)
		"management":
			return _management_pick(p, count)
	return []

func _sorted_dice(p: Dictionary, include_yaocai: bool = true) -> Array:
	var out: Array = []
	for d in p.dice:
		if include_yaocai or not d.is_yaocai():
			out.append(d)
	out.sort_custom(func(a: Die, b: Die) -> bool: return a.value > b.value)
	return out

func _top_dice(p: Dictionary, count: int) -> Array:
	var sorted := _sorted_dice(p)
	if count <= 0:
		return []
	return sorted.slice(0, mini(count, sorted.size()))

# 物理精确估值：攻击值 = 点数和 +（满血时 +5）；两组对子触发一次连击（两段伤害减防，预计防御 12）。
const PHYSICS_DEF_EST := 12.0

func _physics_exact_pick(p: Dictionary, count: int) -> Array:
	var combos := _combos(p.dice, count)
	if combos.is_empty():
		return []
	var full_hp_add := _passive_fx_n(p, "attack", "full_hp", "atk_add")
	var best: Array = combos[0]
	var best_score := -1e9
	var best_sum := -1
	for combo in combos:
		var values: Array = []
		for d in combo:
			values.append(d.value)
		var sum := Battle.dice_sum(combo)
		var atk := sum + (full_hp_add if p.hp == p.hp_max else 0)
		var seg := 2.0 if Battle.pairs_count(values) >= 2 else 1.0
		var score := seg * maxf(0.0, float(atk) - PHYSICS_DEF_EST)
		score += _yaocai_bonus(p, combo, sum) * 0.5
		if score > best_score or (is_equal_approx(score, best_score) and sum > best_sum):
			best_score = score
			best_sum = sum
			best = combo
	return best

# 化学：有足够偶数就取最高的一批偶数（全偶数触发升级），否则取最高点数。
# 普通骰全部满级后升级已无收益，改取最高点数（参考代码 fl==1 分支）。
func _chem_pick(p: Dictionary, count: int) -> Array:
	if _chem_at_max(p):
		return _top_dice(p, count)
	var evens: Array = []
	for d in _sorted_dice(p):
		if d.value % 2 == 0:
			evens.append(d)
	if evens.size() >= count and count > 0:
		return evens.slice(0, count)
	return _top_dice(p, count)

func _chem_at_max(p: Dictionary) -> bool:
	for d in p.dice:
		if not d.is_yaocai() and d.sides < 12:
			return false
	return true

# 地球：能凑够 6 点就全取 6（全 6 = 100% 力量 + 治愈 6），否则取最高点数。
func _earth_pick(p: Dictionary, count: int) -> Array:
	var target := _passive_cond_v(p, "attack_after", "all_eq_value")
	if target <= 0:
		return _top_dice(p, count)
	var sixes: Array = []
	for d in _sorted_dice(p):
		if d.value == target:
			sixes.append(d)
	if sixes.size() >= count and count > 0:
		return sixes.slice(0, count)
	return _top_dice(p, count)

# 数学：凑够当前攻击等级数量的 4 点就全取（全 4 = 洞穿 + 攻击等级 +1），否则取最高点数。
func _math_pick(p: Dictionary, count: int) -> Array:
	var target := _passive_cond_v(p, "attack", "all_eq_value")
	if target <= 0:
		return _top_dice(p, count)
	var fours: Array = []
	for d in _sorted_dice(p):
		if d.value == target:
			fours.append(d)
	if fours.size() >= count and count > 0:
		return fours.slice(0, count)
	return _top_dice(p, count)

# 少年班（自由选骰）：攻击用「预计伤害」穷举所有非空子集。
# 1 颗 = 洞穿 + 连击（两段都无视防御），2~3 颗 = 连击（两段减防），4~5 颗 = 单段减防。
const SHAONIAN_DEF_EST := 20.0

func _shaonian_pick(p: Dictionary) -> Array:
	var combos := _combos(p.dice, 0)
	if combos.is_empty():
		return []
	var best: Array = combos[0]
	var best_score := -1e9
	var best_sum := -1
	for combo in combos:
		var sum := Battle.dice_sum(combo)
		var dmg: float
		if combo.size() == 1:
			dmg = 2.0 * sum
		elif combo.size() <= 3:
			dmg = 2.0 * maxf(0.0, float(sum) - SHAONIAN_DEF_EST)
		else:
			dmg = maxf(0.0, float(sum) - SHAONIAN_DEF_EST)
		# 曜彩面附带效果只做轻量加分（避免把「顶刊论文」等已由点数主导的面重复放大）
		var score := dmg + _yaocai_bonus(p, combo, sum) * 0.5
		if score > best_score or (is_equal_approx(score, best_score) and sum > best_sum):
			best_score = score
			best_sum = sum
			best = combo
	return best

# 核科学：攻击/防御都按「点数和 + 每对瞬伤」评组合，优先凑对子。
func _nuclear_pick(p: Dictionary, count: int, phase: String = "attack") -> Array:
	var combos := _combos(p.dice, count)
	if combos.is_empty():
		return []
	var per_pair := float(_passive_fx_n(p, phase, "pairs_ge", "instant_per_pair"))
	var best: Array = combos[0]
	var best_score := -1e9
	var best_sum := -1
	for combo in combos:
		var values: Array = []
		for d in combo:
			values.append(d.value)
		var sum := Battle.dice_sum(combo)
		var score := float(sum) + per_pair * Battle.pairs_count(values)
		score += _yaocai_bonus(p, combo, sum)
		if score > best_score or (is_equal_approx(score, best_score) and sum > best_sum):
			best_score = score
			best_sum = sum
			best = combo
	return best

# 生命攻击：虹吸与点数和同向，通用评分（含曜彩面）已能选出最高收益。
func _life_pick(p: Dictionary, count: int) -> Array:
	return _generic_selection(p, "attack", count)

# 网安：攻击只需总点尽量高（≥19 触发下次防御 +3 与反击），通用评分与最大点数同向。
func _cyber_pick(p: Dictionary, count: int) -> Array:
	return _generic_selection(p, "attack", count)

# AI 学院：攻击无选骰条件，取通用评分的高点数组合；受伤被动不反向操控卖血。
func _ai_pick(p: Dictionary, count: int) -> Array:
	return _generic_selection(p, "attack", count)

# 管理：攻击无选骰条件，取通用评分的高点数组合（曜彩次数由回合结束被动补充）。
func _management_pick(p: Dictionary, count: int) -> Array:
	return _generic_selection(p, "attack", count)

# ---------------- 重投 ----------------

func choose_reroll(p: Dictionary) -> Array:
	if p.rerolls <= 0:
		return []
	match str(p.char_id):
		"chem":
			return _chem_reroll(p)
		"earth":
			return _earth_reroll(p)
		"math":
			return _math_reroll(p)
		"shaonianban":
			return _shaonian_reroll(p)
	return _generic_reroll(p)

func _generic_reroll(p: Dictionary) -> Array:
	# 无角色条件时，点数越高越好。info/nuclear 用「低于期望值」阈值；
	# 其余角色实测再激进一点（同时重投等于/略高于期望的骰）收益更高。
	var extra := 2
	match str(p.char_id):
		"info", "nuclear":
			extra = 0
	# 等价阈值：d6 留 4+（extra=0 时留 4+，extra=2 时 5+ 才留）。
	var picks: Array = []
	for d in p.dice:
		if d.is_yaocai():
			continue
		if 2 * d.value <= d.sides + extra:
			picks.append(d)
	return picks

# 化学：未满级只重投奇数（保留全部偶数追全偶数升级）；满级后重投下半区。
func _chem_reroll(p: Dictionary) -> Array:
	var at_max := _chem_at_max(p)
	var picks: Array = []
	for d in p.dice:
		if d.is_yaocai():
			continue
		if at_max:
			if 2 * d.value <= d.sides:
				picks.append(d)
		elif d.value % 2 != 0:
			picks.append(d)
	return picks

# 地球：重投所有非 6 的普通骰，追全 6。
func _earth_reroll(p: Dictionary) -> Array:
	var target := _passive_cond_v(p, "attack_after", "all_eq_value")
	if target <= 0:
		return []
	var picks: Array = []
	for d in p.dice:
		if not d.is_yaocai() and d.value != target:
			picks.append(d)
	return picks

# 数学：4 点够当前攻击等级就停；否则保留 6+ 高点作保底，重投其余非 4，继续追全 4。
func _math_reroll(p: Dictionary) -> Array:
	var target := _passive_cond_v(p, "attack", "all_eq_value")
	if target <= 0:
		return []
	var fours := 0
	for d in p.dice:
		if d.value == target:
			fours += 1
	if fours >= Battle.atk_level(p):
		return []
	var picks: Array = []
	for d in p.dice:
		if not d.is_yaocai() and d.value != target and d.value < 6:
			picks.append(d)
	return picks

# 少年班：已有 7/8 就停；否则按高低位阈值（5 / 4）重投低点，为单颗最高骰服务。
func _shaonian_reroll(p: Dictionary) -> Array:
	var sorted := _sorted_dice(p, false)
	if not sorted.is_empty() and (sorted[0] as Die).value >= 7:
		return []
	var picks: Array = []
	for i in range(sorted.size()):
		var d: Die = sorted[i]
		var need := 5 if i == 0 else 4
		if d.value < need:
			picks.append(d)
	return picks

func choose_yaocai(p: Dictionary, phase: String) -> bool:
	if p.yc_name == "" or p.yc_uses <= 0:
		return false
	# 管理学院靠曜彩触发次数叠跃升，能投就投；其余角色按面平均点数判断。
	if str(p.char_id) == "management":
		return true
	var faces: Array = GameData.YAOCAI[p.yc_name].faces
	var avg := 0.0
	for f in faces:
		avg += f.points
	avg /= faces.size()
	# 略低于 3.5：重复试验平均 2.5，但多一颗骰且 2/6 面带连击，仍值得投。
	if str(p.yc_name) == "重复试验":
		return true
	return avg >= 3.5
