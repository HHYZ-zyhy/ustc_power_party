extends SceneTree

# AI 自动对战（通关彩蛋）回归：随机双学院、双方 AI、蓝/红方文案、完整一局与战绩页。
# godot --headless -s res://tests/exhibition.gd

func _init() -> void:
	Engine.time_scale = 60.0
	GameStateData.clear_gauntlet()
	GameStateData.exhibition_active = true
	var ui: Node = load("res://scenes/battle.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	assert(ui._exhibition_mode)
	assert(not ui._gauntlet_mode)
	assert(ui.battle != null and ui.battle.players.size() == 2)
	var a := str(ui.battle.players[0].char_id)
	var b := str(ui.battle.players[1].char_id)
	assert(a != "" and b != "" and a != b)
	assert(GameData.CHARACTERS.has(a) and GameData.CHARACTERS.has(b))
	assert(ui._mode_label.text.contains("AI 自动对战"))
	assert(ui.player_name.get_parent().get_node("PlayerTag").text == "蓝方")
	assert(ui.enemy_name.get_parent().get_node("EnemyTag").text == "红方")
	assert((ui.find_child("RailPName", true, false) as Label).text == "蓝方")
	assert((ui.find_child("RailEName", true, false) as Label).text == "红方")
	assert(ui.player_dice_label.text == "蓝方所选")
	assert(not GameStateData.exhibition_active)
	assert(not GameStateData.gauntlet_active)

	var saw_blue_preview := false
	var saw_red_preview := false
	var human_seen := false
	var bad_side_text := false
	var red_commit_before_blue := false
	var blue_hold_after_red := false
	var winner := -1
	for _frame in range(30000):
		await process_frame
		if ui._human_active:
			human_seen = true
		if ui._ai_preview_idx == 0 and not ui._ai_preview_dice.is_empty():
			saw_blue_preview = true
		if ui._ai_preview_idx == 1 and not ui._ai_preview_dice.is_empty():
			saw_red_preview = true
		if ui.banner.text.contains("你") or ui.banner.text.contains("我方") \
				or ui.banner.text.contains("敌方"):
			bad_side_text = true
		if ui.sel_sum.visible and (ui.sel_sum_title.text.contains("我方") \
				or ui.sel_sum_title.text.contains("敌方")):
			bad_side_text = true
		# 红方先提交、蓝方后提交时，蓝方提交不得清掉红方「已选」状态。
		if ui._en_committed and not ui.battle.players[1].sel.is_empty() \
				and ui._ai_preview_idx == 0:
			red_commit_before_blue = true
		if red_commit_before_blue and ui._sum_commit_hold_visible and ui._active_idx == 0 \
				and not ui.battle.players[1].sel.is_empty():
			# 本回合红方已提交、蓝方正在提交停留：红方「已选」状态必须仍在。
			assert(ui._en_committed)
			blue_hold_after_red = true
		if ui.battle.winner >= 0:
			winner = int(ui.battle.winner)
			break
	assert(not human_seen)
	assert(not bad_side_text)
	assert(saw_blue_preview and saw_red_preview)
	assert(winner == 0 or winner == 1)
	assert(not red_commit_before_blue or blue_hold_after_red)

	var wait_frames := 0
	while wait_frames < 600 and not ui.summary_view.visible:
		await process_frame
		wait_frames += 1
	assert(ui.summary_view.visible)
	assert(ui.sum_title.text.contains("AI 自动对战"))
	assert(ui.sum_title.text.contains("蓝方获胜") or ui.sum_title.text.contains("红方获胜"))
	assert(ui._rematch_btn.visible)
	assert(ui._rematch_btn.text == "再来一场")
	assert(not ui._exhibition_btn.visible)
	assert(ui.sum_stats.text.contains("蓝方"))
	assert(ui.sum_stats.text.contains("红方"))
	print("EXHIBITION OK winner=", winner, " round=", ui.battle.round,
		" chars=", a, "/", b, " red_edge=", red_commit_before_blue,
		" blue_after_red=", blue_hold_after_red)
	Engine.time_scale = 1.0
	ui.queue_free()
	await process_frame
	GameStateData.clear_gauntlet()
	GameStateData.exhibition_active = false
	quit(0)
