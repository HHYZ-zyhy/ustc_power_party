extends RefCounted

# 测试共用的假人操作：ui_play/ui_stress/shot 都按同一套策略驱动人类玩家。
# 只做界面动作，不绕过 Battle 的规则校验；frame 用于控制曜彩/重投的尝试频率。
static func click(ui: Node, frame: int) -> void:
	if not is_instance_valid(ui) or ui.battle == null or not ui._human_active:
		return
	if ui.battle.winner >= 0:
		return
	var p: Dictionary = ui.battle.players[0]
	if ui._phase != "" and not p.yc_rolled \
			and ui.battle.yaocai_usable(0, ui._phase) and frame % 5 == 2:
		ui._on_yc()
		ui._on_yc_use()
		return
	if ui._phase == "attack" and ui.battle.rerolls_left(0) > 0 \
			and frame % 5 == 0 and ui._sel.is_empty():
		if not p.dice.is_empty():
			ui._sel.append(p.dice[0])
			ui._on_reroll()
		return
	ui._sel.clear()
	var dice: Array = p.dice
	if ui._need > 0:
		for i in range(mini(ui._need, dice.size())):
			ui._sel.append(dice[i])
	elif not dice.is_empty():
		ui._sel.append(dice[0])
	ui._on_confirm()
