extends SceneTree

# 「单挑中科大」回归：状态机、选卡入口、对手顺序/推荐曜彩、首场战绩页按钮。
# godot --headless -s res://tests/gauntlet.gd

func _init() -> void:
	GameStateData.clear_gauntlet()
	var all: Array = []
	for id in GameData.CHARACTERS.keys():
		all.append(str(id))
	assert(all.size() >= 2)
	var player := str(all[0])
	var player_cfg: Dictionary = GameData.CHARACTERS[player]
	var player_yc := "" if int(player_cfg.yc) == 0 else str(player_cfg.yc_reco)
	var opponents := all.slice(1)
	# 入口校验：非法角色/曜彩/空对手直接拒绝；脏顺序过滤自己、重复与未知 id。
	assert(not GameStateData.start_gauntlet("__no_such_char__", "", opponents))
	if int(player_cfg.yc) > 0:
		assert(not GameStateData.start_gauntlet(player, "__no_such_yaocai__", opponents))
	assert(not GameStateData.start_gauntlet(player, player_yc, []))
	assert(not GameStateData.start_gauntlet(player, player_yc, [player]))
	var dirty: Array = opponents.duplicate()
	dirty.append(player)
	dirty.append(opponents[0])
	dirty.append("__no_such_char__")
	assert(GameStateData.start_gauntlet(player, player_yc, dirty))
	assert(GameStateData.gauntlet_order == opponents)
	assert(GameStateData.gauntlet_is_valid())
	# 无曜彩角色（化学与材料科学学院）：空曜彩是合法状态。
	var chem_id := ""
	for id in all:
		if int(GameData.CHARACTERS[id].yc) == 0:
			chem_id = str(id)
			break
	if chem_id != "":
		var chem_order: Array = []
		for id in all:
			if str(id) != chem_id:
				chem_order.append(str(id))
		assert(GameStateData.start_gauntlet(chem_id, "", chem_order))
		assert(GameStateData.gauntlet_is_valid())
		assert(GameStateData.gauntlet_order == chem_order)
		assert(GameStateData.start_gauntlet(player, player_yc, opponents))
		assert(GameStateData.gauntlet_is_valid())
	assert(GameStateData.gauntlet_active)
	assert(GameStateData.gauntlet_total() == opponents.size())
	assert(GameStateData.gauntlet_current_opponent() == str(opponents[0]))
	assert(GameStateData.gauntlet_record_win())
	assert(GameStateData.gauntlet_wins == 1 and not GameStateData.gauntlet_cleared)
	assert(GameStateData.gauntlet_advance())
	assert(GameStateData.gauntlet_index == 1)
	assert(GameStateData.gauntlet_restart())
	assert(GameStateData.gauntlet_index == 0 and GameStateData.gauntlet_wins == 0)
	assert(not GameStateData.gauntlet_failed and not GameStateData.gauntlet_cleared)
	GameStateData.gauntlet_record_loss()
	assert(GameStateData.gauntlet_failed)
	assert(not GameStateData.gauntlet_advance())
	assert(GameStateData.gauntlet_restart())
	for i in range(GameStateData.gauntlet_total()):
		assert(GameStateData.gauntlet_record_win())
	assert(GameStateData.gauntlet_cleared)
	assert(not GameStateData.gauntlet_advance())
	assert(GameStateData.gauntlet_restart())
	GameStateData.clear_gauntlet()
	assert(not GameStateData.gauntlet_is_valid())
	GameStateData.char_id = ""
	GameStateData.yc_name = ""

	# 选卡入口：单机可见、未选角色禁用；选中后可用，对手顺序跳过自己。
	var s: Node = load("res://scenes/select.tscn").instantiate()
	root.add_child(s)
	current_scene = s
	for i in range(30):
		await process_frame
	assert(s.gauntlet_btn.visible)
	assert(s.gauntlet_btn.disabled)
	assert(s.gauntlet_title.text == "单挑中科大")
	assert(s.gauntlet_hint.visible)
	assert(s.gauntlet_hint.text.contains("高难挑战"))
	assert(s.gauntlet_hint.get_parent() == s.gauntlet_btn)
	s._on_char(player)
	assert(not s.gauntlet_btn.disabled)
	s._lan_mode = true
	s._update_lan_controls()
	assert(not s.gauntlet_btn.visible)
	assert(not s.gauntlet_hint.visible)
	s._lan_mode = false
	s._update_lan_controls()
	assert(s.gauntlet_btn.visible)
	assert(s.gauntlet_hint.visible)
	# 改选另一个角色，顺序也必须同步跳过新的自己。
	s._on_char(str(all[1]))
	var other_order: Array = s._gauntlet_order()
	assert(other_order.size() == all.size() - 1)
	assert(not other_order.has(str(all[1])))
	if chem_id != "":
		s._on_char(chem_id)
		assert(s._sel_yc == "")
		assert(not s.gauntlet_btn.disabled)
	s._on_char(player)
	var order: Array = s._gauntlet_order()
	assert(order.size() == all.size() - 1)
	assert(not order.has(player))
	assert(order == opponents)
	s._on_gauntlet()
	var frames := 0
	while frames < 60 and (current_scene == null or current_scene.name != "Battle"):
		await process_frame
		frames += 1
	assert(current_scene != null and current_scene.name == "Battle")
	var ui: Node = current_scene
	assert(ui._gauntlet_mode)
	assert(GameStateData.gauntlet_active)
	assert(ui.battle.players.size() == 2)
	assert(str(ui.battle.players[0].char_id) == player)
	assert(str(ui.battle.players[1].char_id) == str(order[0]))
	var opp_cfg: Dictionary = GameData.CHARACTERS[str(order[0])]
	var expect_yc := "" if int(opp_cfg.yc) == 0 else str(opp_cfg.yc_reco)
	assert(str(ui.battle.players[1].yc_name) == expect_yc)
	assert(ui.battle.players[0].hp == ui.battle.players[0].hp_max)
	assert(ui.battle.players[1].hp == ui.battle.players[1].hp_max)
	assert(ui._mode_label.text.contains("单挑中科大"))
	assert(ui._mode_label.text.contains("第 1/%d 场" % GameStateData.gauntlet_total()))
	assert(ui._mode_label.text.contains("我方："))
	assert(ui._mode_label.text.contains("敌方："))
	assert(ui._mode_label.get_line_count() == 3)
	# 战斗流程：单挑与 PVE 共用 _run/_round_ui，首回合必须已开回合，且「骰子出现」
	# 特效只在开局播一次的标记已经置位（无头模式不真正渲染粒子，但流程标记一致）。
	var boot := 0
	while boot < 12 and not ui._appear_fx_done:
		await process_frame
		boot += 1
	assert(ui._appear_fx_done)
	assert(ui.battle.round == 1)
	assert(not ui._coin_active)

	# 首场胜利：战绩页记录进度并出现「下一场」；不点击，避免测试中途再切场景。
	ui.battle.winner = 0
	await ui._show_summary()
	assert(GameStateData.gauntlet_wins == 1)
	assert(ui._rematch_btn.visible)
	assert(ui._rematch_btn.text == "下一场")
	assert(ui.sum_title.text.contains("第 1/%d 场胜利" % GameStateData.gauntlet_total()))
	# 每局战绩页都明确显示当前已击败的敌人数，而不是只写“已胜 N 场”。
	assert(ui.sum_stats.text.contains("当前已击败 1 个敌人"))
	assert(ui.sum_stats.text.contains("共 %d 个学院" % GameStateData.gauntlet_total()))
	ui._setup_gauntlet_summary_buttons({"win": false, "cleared": false, "failed": true})
	assert(ui._rematch_btn.text == "重新挑战")
	assert(not ui._exhibition_btn.visible)
	ui._setup_gauntlet_summary_buttons({"win": true, "cleared": true, "failed": false})
	assert(ui._rematch_btn.text == "重新挑战")
	# 通关后才出现彩蛋入口，且文案固定为「AI自动对战」；未通关/失败时不出现。
	assert(ui._exhibition_btn.visible)
	assert(ui._exhibition_btn.text == "AI自动对战")
	# 恢复「下一场」并真实触发切场景：进度应推进到第二个对手，且新战斗满血。
	ui._setup_gauntlet_summary_buttons({"win": true, "cleared": false, "failed": false})
	assert(ui._rematch_btn.text == "下一场")
	assert(not ui._exhibition_btn.visible)
	ui._rematch_btn.pressed.emit()
	var next_frames := 0
	while next_frames < 90 and (current_scene == null or current_scene == ui \
			or current_scene.name != "Battle"):
		await process_frame
		next_frames += 1
	assert(current_scene != null and current_scene != ui and current_scene.name == "Battle")
	assert(GameStateData.gauntlet_index == 1)
	var ui2: Node = current_scene
	for i in range(8):
		await process_frame
	assert(ui2._gauntlet_mode)
	assert(str(ui2.battle.players[1].char_id) == str(order[1]))
	assert(ui2._mode_label.text.contains("第 2/%d 场" % GameStateData.gauntlet_total()))
	assert(ui2.battle.players[0].hp == ui2.battle.players[0].hp_max)
	assert(ui2.battle.players[1].hp == ui2.battle.players[1].hp_max)
	# 每场单挑都是新战斗场景：首回合重新开回合，「骰子出现」只播一次的标记重新置位。
	assert(ui2._appear_fx_done)
	assert(ui2.battle.round == 1)
	# 战斗中途状态丢失时，战绩页降级为只可返回选卡，不生成非法场次文案/按钮。
	GameStateData.clear_gauntlet()
	var invalid: Dictionary = ui2._gauntlet_summary_data()
	assert(bool(invalid.get("invalid", false)))
	ui2._rematch_btn.visible = true
	ui2._setup_gauntlet_summary_buttons(invalid)
	assert(not ui2._rematch_btn.visible)
	ui2.queue_free()
	await process_frame
	print("GAUNTLET OK")
	quit(0)
