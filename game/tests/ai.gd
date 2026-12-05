extends SceneTree

# AI 角色策略回归：最终选骰/防御/期望值重投/曜彩口径。
# 摆定骰面、无随机，断言物理两段精确估值、化学全偶数、地球双 6、数学全 4、
# 少年班单颗洞穿+连击、核科学防御对子、九院最大防御，以及各角色重投阈值。
# godot --headless -s res://tests/ai.gd

var _pass := 0
var _fail := 0

func _check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		_pass += 1
	else:
		_fail += 1
		print("FAIL  %s  %s" % [name, detail])

func _mk(id: String, yc: String = "") -> Dictionary:
	var b := Battle.new()
	if not b.setup([id, "ai"], [yc, ""], GameRng.new()):
		_check(false, "setup " + id)
		return {}
	return b.players[0]

func _set_values(p: Dictionary, values: Array) -> void:
	for i in range(mini(values.size(), p.dice.size())):
		p.dice[i].value = int(values[i])

func _vals(sel: Array) -> Array:
	var out: Array = []
	for d in sel:
		out.append(int(d.value))
	out.sort()
	return out

func _sum(sel: Array) -> int:
	return Battle.dice_sum(sel)

func _has_pair(sel: Array) -> bool:
	var seen := {}
	for d in sel:
		if seen.has(d.value):
			return true
		seen[d.value] = true
	return false

func _all_even(sel: Array) -> bool:
	for d in sel:
		if int(d.value) % 2 != 0:
			return false
	return true

func _init() -> void:
	var ai := AIController.new()

	# ---------------- 攻击选骰 ----------------
	# 物理：能凑两组对子就取两组（6/6 + 5/5），而不是单看最高四颗。
	var p := _mk("physics")
	_set_values(p, [6, 6, 5, 5, 1])
	var sel: Array = ai.choose_selection(p, "attack", 4)
	_check(_vals(sel) == [5, 5, 6, 6], "物理取两组对子", str(_vals(sel)))

	# 物理：对子不足时退回最高 4 颗。
	_set_values(p, [6, 5, 4, 3, 2])
	sel = ai.choose_selection(p, "attack", 4)
	_check(_vals(sel) == [3, 4, 5, 6], "物理无两组对子取最高4", str(_vals(sel)))

	# 信息：对子 + 高点填充能触发骇入，且点数损失在阈值内时取对子。
	p = _mk("info")
	_set_values(p, [6, 5, 4, 1, 1])
	sel = ai.choose_selection(p, "attack", 4)
	_check(sel.size() == 4 and _has_pair(sel) and _vals(sel) == [1, 1, 5, 6],
		"信息对子+填充触发骇入", str(_vals(sel)))

	# 信息：没有对子时取最高 4 颗。
	_set_values(p, [6, 5, 4, 3, 2])
	sel = ai.choose_selection(p, "attack", 4)
	_check(_vals(sel) == [3, 4, 5, 6], "信息无对子取最高4", str(_vals(sel)))

	# 化学：够 4 个偶数就全取偶数（触发全偶数升级）。
	p = _mk("chem")
	_set_values(p, [6, 4, 2, 2, 1])
	sel = ai.choose_selection(p, "attack", 4)
	_check(sel.size() == 4 and _all_even(sel), "化学取四个偶数", str(_vals(sel)))

	# 化学：普通骰全部满级后升级无收益，改取最高 4 颗（参考 fl==1 分支）。
	_set_values(p, [6, 6, 5, 5, 4])
	for d in p.dice:
		d.sides = 12
	sel = ai.choose_selection(p, "attack", 4)
	_check(_vals(sel) == [5, 5, 6, 6], "化学满级后取最高4", str(_vals(sel)))
	_check(not _all_even(sel), "化学满级后不再强追偶数", str(_vals(sel)))

	# 地球：两个 6 就取两个 6（全 6 触发 100% 力量 + 治愈）。
	p = _mk("earth")
	_set_values(p, [6, 6, 3, 2, 1])
	sel = ai.choose_selection(p, "attack", 2)
	_check(_vals(sel) == [6, 6], "地球取两个6", str(_vals(sel)))
	_set_values(p, [6, 5, 4, 3, 2])
	sel = ai.choose_selection(p, "attack", 2)
	_check(_vals(sel) == [5, 6], "地球不足两个6取最高2", str(_vals(sel)))

	# 工程：未进化取最高 3；进化后攻击等级 5，取满 5 颗。
	p = _mk("engineering")
	_set_values(p, [6, 5, 4, 3, 2])
	sel = ai.choose_selection(p, "attack", 3)
	_check(_vals(sel) == [4, 5, 6], "工程未进化取最高3", str(_vals(sel)))
	p.atk_set = 5
	sel = ai.choose_selection(p, "attack", 5)
	_check(sel.size() == 5, "工程进化后取满5", str(sel.size()))

	# 数学：够当前攻击等级的 4 点就全取 4（洞穿 + 攻击等级+1）。
	p = _mk("math")
	_set_values(p, [4, 4, 6, 3, 2])
	sel = ai.choose_selection(p, "attack", 2)
	_check(_vals(sel) == [4, 4], "数学取两个4", str(_vals(sel)))
	_set_values(p, [4, 6, 5, 3, 2])
	sel = ai.choose_selection(p, "attack", 2)
	_check(_vals(sel) == [5, 6], "数学不足4取最高2", str(_vals(sel)))

	# 少年班：单颗即触发洞穿+连击（两段都无视防御），所以除极端高总点外都取最高单颗。
	p = _mk("shaonianban")
	_set_values(p, [8, 3, 2, 1, 1])
	sel = ai.choose_selection(p, "attack", 0)
	_check(_vals(sel) == [8], "少年班单颗8", str(_vals(sel)))
	_set_values(p, [6, 5, 4, 1, 1])
	sel = ai.choose_selection(p, "attack", 0)
	_check(_vals(sel) == [6], "少年班单颗最高骰", str(_vals(sel)))
	_set_values(p, [4, 4, 4, 4, 3])
	sel = ai.choose_selection(p, "attack", 0)
	_check(_vals(sel) == [4], "少年班不为凑数放弃单颗洞穿", str(_vals(sel)))
	# 自由选骰枚举无 4 颗上限：5 颗普通骰共有 2^5-1 个非空子集。
	_check(ai._combos(p.dice, 0).size() == 31, "少年班子集枚举完整",
		str(ai._combos(p.dice, 0).size()))

	# 防御不再是「14 点封顶」的通用评分：高防组合必须取到最高点数。
	p = _mk("physics")
	_set_values(p, [6, 5, 4, 6, 6])
	sel = ai.choose_selection(p, "defense", 3)
	_check(_vals(sel) == [6, 6, 6], "防御取最高有效点数（不被14点封顶）", str(_vals(sel)))

	# ---------------- 后补角色：核科学 / 生命 / 网安 / AI / 管理 ----------------
	# 核科学：攻击优先两组对子（每对 3 点瞬伤）。
	p = _mk("nuclear")
	_set_values(p, [6, 6, 5, 5, 1])
	sel = ai.choose_selection(p, "attack", 4)
	_check(_vals(sel) == [5, 5, 6, 6], "核科学攻击取两组对子", str(_vals(sel)))

	# 核科学：防御凑一对 + 高点，触发 3 点瞬伤。
	p = _mk("nuclear")
	_set_values(p, [6, 5, 4, 4, 3])
	sel = ai.choose_selection(p, "defense", 3)
	_check(_vals(sel) == [4, 4, 6] and _has_pair(sel), "核科学防御取对子+高点",
		str(_vals(sel)))

	# 生命：攻击与虹吸同向，取最高 4。
	p = _mk("life")
	_set_values(p, [6, 5, 4, 3, 2])
	sel = ai.choose_selection(p, "attack", 4)
	_check(_vals(sel) == [3, 4, 5, 6], "生命攻击取最高4", str(_vals(sel)))

	# 生命：防御不屈未用且能凑对子时优先对子；用过之后取最高 2。
	p = _mk("life")
	_set_values(p, [5, 5, 6, 3, 2])
	sel = ai.choose_selection(p, "defense", 2)
	_check(_vals(sel) == [5, 5], "生命防御优先对子触发不屈", str(_vals(sel)))
	p.unyielding_used = true
	sel = ai.choose_selection(p, "defense", 2)
	_check(_vals(sel) == [5, 6], "生命不屈已用改取最高2", str(_vals(sel)))

	# 网安：攻击取最高总点，尽量触发 ≥19 的防御+3/反击。
	p = _mk("cyber")
	_set_values(p, [6, 6, 5, 4, 3])
	sel = ai.choose_selection(p, "attack", 4)
	_check(sel.size() == 4 and _sum(sel) >= 19, "网安攻击取高总点", str(_vals(sel)))

	# AI 学院 / 管理：攻击无选骰条件，取最高总点。
	for id in ["ai", "management"]:
		p = _mk(id)
		_set_values(p, [6, 5, 4, 3, 2])
		sel = ai.choose_selection(p, "attack", 3)
		_check(sel.size() == 3 and _sum(sel) == 15, "%s 攻击取最高3" % id,
			str(_vals(sel)))

	# 无防御被动的角色：全部取最高有效防御。
	for id in ["physics", "chem", "earth", "engineering", "math", "shaonianban",
			"cyber", "ai", "management"]:
		p = _mk(id)
		_set_values(p, [6, 5, 4, 6, 6])
		sel = ai.choose_selection(p, "defense", 2)
		_check(sel.size() == 2 and _sum(sel) == 12, "%s 防御取最高2" % id,
			str(_vals(sel)))

	# ---------------- 重投 ----------------
	# 物理：走期望值重投（不再为保对子保留低点），低点继续重投。
	p = _mk("physics")
	p.rerolls = 2
	_set_values(p, [6, 6, 5, 5, 1])
	_check(_vals(ai.choose_reroll(p)) == [1], "物理重投低点1",
		str(_vals(ai.choose_reroll(p))))
	_set_values(p, [6, 6, 4, 3, 1])
	_check(_vals(ai.choose_reroll(p)) == [1, 3, 4], "物理重投低于阈值骰",
		str(_vals(ai.choose_reroll(p))))

	# 信息：走「低于期望值」重投；d8 的 4 点低于期望，5 点保留。
	p = _mk("info")
	p.rerolls = 2
	_set_values(p, [6, 5, 4, 3, 2])
	_check(_vals(ai.choose_reroll(p)) == [2, 3], "信息低点重投",
		str(_vals(ai.choose_reroll(p))))
	_set_values(p, [6, 4, 4, 4, 4])
	_check(_vals(ai.choose_reroll(p)) == [4], "信息重投低于期望的d8四点",
		str(_vals(ai.choose_reroll(p))))
	_set_values(p, [6, 4, 4, 4, 5])
	_check(ai.choose_reroll(p).is_empty(), "信息达到期望不重投")

	# 化学：未满级只重投奇数（保留偶数追全偶数升级）；满级只重投下半区。
	p = _mk("chem")
	p.rerolls = 2
	_set_values(p, [5, 4, 3, 2, 1])
	var chem_picks: Array = _vals(ai.choose_reroll(p))
	_check(chem_picks == [1, 3, 5], "化学未满级只重投奇数", str(chem_picks))
	_set_values(p, [12, 12, 12, 12, 7])
	for d in p.dice:
		d.sides = 12
	_check(ai.choose_reroll(p).is_empty(), "化学满级保留上半区")

	# 地球：重投所有非 6。
	p = _mk("earth")
	p.rerolls = 2
	_set_values(p, [6, 5, 4, 3, 2])
	_check(_vals(ai.choose_reroll(p)) == [2, 3, 4, 5], "地球重投非6",
		str(_vals(ai.choose_reroll(p))))
	_set_values(p, [6, 6, 6, 6, 6])
	_check(ai.choose_reroll(p).is_empty(), "地球全6不重投")

	# 工程：与其他无被动角色同一套期望值重投。
	p = _mk("engineering")
	p.rerolls = 2
	_set_values(p, [6, 5, 4, 3, 2])
	_check(_vals(ai.choose_reroll(p)) == [2, 3, 4], "工程重投低于阈值骰",
		str(_vals(ai.choose_reroll(p))))
	p.atk_set = 5
	_set_values(p, [5, 5, 5, 5, 2])
	_check(_vals(ai.choose_reroll(p)) == [2], "工程进化后仍重投低点",
		str(_vals(ai.choose_reroll(p))))

	# 数学：4 点够攻击等级就停；否则保留 6+ 高点作保底，重投其余非 4。
	p = _mk("math")
	p.rerolls = 2
	_set_values(p, [4, 4, 6, 3, 2])
	_check(ai.choose_reroll(p).is_empty(), "数学两个4达到等级2停手")
	_set_values(p, [6, 4, 3, 2, 1])
	_check(_vals(ai.choose_reroll(p)) == [1, 2, 3], "数学重投非4低点且保留6",
		str(_vals(ai.choose_reroll(p))))

	# 少年班：有 7/8 停手；否则高位阈值 5/4。
	p = _mk("shaonianban")
	p.rerolls = 2
	_set_values(p, [7, 3, 2, 1, 1])
	_check(ai.choose_reroll(p).is_empty(), "少年班7点停手")
	_set_values(p, [6, 5, 4, 3, 2])
	_check(_vals(ai.choose_reroll(p)) == [2, 3], "少年班低点重投",
		str(_vals(ai.choose_reroll(p))))

	# ---------------- 曜彩骰使用 ----------------
	# 管理学院靠曜彩触发次数叠跃升：有次数就投。
	p = _mk("management", "通宵鏖战")
	_check(ai.choose_yaocai(p, "defense"), "管理学院有次数必投曜彩")
	p.yc_uses = 0
	_check(not ai.choose_yaocai(p, "defense"), "管理学院无次数不投曜彩")
	# 重复试验面平均 2.5，但多一颗骰且 2/6 面带连击，仍要投。
	p = _mk("math", "重复试验")
	_check(ai.choose_yaocai(p, "attack"), "重复试验必投")
	# 实验防护面平均 4，达到 3.5 阈值。
	p = _mk("life", "实验防护")
	_check(ai.choose_yaocai(p, "defense"), "实验防护平均4点要投")
	# 无曜彩角色始终 false。
	p = _mk("chem")
	_check(not ai.choose_yaocai(p, "attack"), "无曜彩角色不投")

	print("AI OK pass=%d fail=%d" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)
