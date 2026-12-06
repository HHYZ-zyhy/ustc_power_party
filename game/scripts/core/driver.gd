class_name Driver
extends RefCounted

# 同步编排：供无头模拟使用（双方 AI）。人类对局由 battle_ui.gd 异步编排同一套分步 API

static func run_round(battle: Battle, ctrls: Array) -> Dictionary:
	battle.round_open()
	var order := [[battle.attacker, "attack"], [1 - battle.attacker, "defense"]]
	for step in order:
		# 攻方 commit 瞬伤可能已击倒守方：跳过已阵亡方的防御阶段
		if battle.winner >= 0:
			break
		var idx: int = step[0]
		var phase: String = step[1]
		var p: Dictionary = battle.players[idx]
		battle.roll_phase(idx)
		if battle.yaocai_usable(idx, phase) and ctrls[idx].choose_yaocai(p, phase):
			battle.roll_yaocai(idx, phase)
		if phase == "attack":
			while battle.rerolls_left(idx) > 0:
				var picks: Array = ctrls[idx].choose_reroll(p)
				if picks.is_empty():
					break
				var actual: Array = battle.do_reroll(idx, picks)
				# 自定义控制器可能返回过期/对方的骰子；do_reroll 拒绝时不能原地重试，
				# 否则 rerolls 永不减少、无头模拟会卡死。
				if actual.is_empty():
					break
		var count: int = battle.selection_count(idx, phase)
		var sel: Array = ctrls[idx].choose_selection(p, phase, count)
		if not battle.commit_selection(idx, phase, sel):
			# AI 异常时用空选兜底（会自动补足/截断），避免模拟在无有效提交下继续
			if not battle.commit_selection(idx, phase, []):
				push_error("Driver.run_round: commit 被拒绝（idx=%d phase=%s）" % [idx, phase])
	var summary: Dictionary = battle.settle()
	battle.round_close()
	return summary

static func run_game(battle: Battle, ctrls: Array, max_rounds: int = 80) -> int:
	while battle.winner < 0 and battle.round <= max_rounds:
		run_round(battle, ctrls)
	if battle.winner < 0:
		battle.winner = 0 if battle.players[0].hp > battle.players[1].hp else 1
	return battle.winner
