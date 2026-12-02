extends SceneTree

# 客机动画队列回归测试：主机快照带 anim 时，客机必须隐藏骰行、按同一批 die.id
# 播放 3D 投骰动画，并在动画结束后才进入自己的选骰阶段。无网络、无真实对手。
# godot --headless -s res://tests/ui_lan_anim.gd

func _init() -> void:
	Engine.time_scale = 100.0
	await process_frame
	# 假客机会话：battle_ui 只依赖 role/local_index/start_payload 判定 LAN 客机模式
	var s := LanSession.new()
	s.role = "client"
	s.local_index = 1
	s.local_nick = "客机"
	s.remote_nick = "主机"
	s.start_payload = {
		"version": LanProtocol.VERSION,
		"char_ids": ["physics", "life"],
		"yc_names": ["网络渗透", "实验防护"],
	}
	root.add_child(s)
	# 主机侧真实 Battle 快照（客机将按 view_idx=1 恢复）
	var b := Battle.new()
	assert(b.setup(["physics", "life"], ["网络渗透", "实验防护"], GameRng.new()))
	b.attacker = 0
	b.round_open()
	b.roll_phase(0)
	b.roll_phase(1)
	var ids: Array = []
	for d in b.players[1].dice:
		ids.append(int(d.id))
	var meta := {
		"kind": "roll", "round": b.round, "active": 1, "phase": "defense", "awaiting": true,
		"anim": "roll", "anim_ids": ids, "anim_idx": 1, "anim_quick": false,
	}
	var ui: Node = load("res://scenes/battle.tscn").instantiate()
	root.add_child(ui)
	current_scene = ui
	await process_frame
	await process_frame
	assert(ui._lan != null and not ui._lan_host)
	assert(ui.battle.players.size() == 0)
	ui._apply_net_snapshot(b.snapshot(), meta, 1)
	assert(ui._lan_anim_queue.size() == 1)
	assert(not ui.dice_row.visible)   # 客机自己的骰行在动画期间隐藏
	var frames := 0
	while (not ui._lan_anim_queue.is_empty() or not ui._human_active) and frames < 900:
		await process_frame
		frames += 1
	assert(ui._lan_anim_queue.is_empty())
	assert(ui.dice_row.visible)
	assert(ui._human_active)
	assert(ui._phase == "defense")
	# 客机在自己的 _human_phase 等待主机时，收到重投/曜彩动画也必须先播完，
	# 不能因为 _run_lan_view 正 await _human_phase 而让骰行一直隐藏。
	var ids2: Array = []
	for d in b.players[1].dice:
		ids2.append(int(d.id))
	var meta2 := {
		"kind": "reroll", "round": b.round, "active": 1, "phase": "defense", "awaiting": true,
		"anim": "reroll", "anim_ids": ids2, "anim_idx": 1, "anim_quick": true,
	}
	# 模拟客机已发出重投、等待主机 ACK：动作 pending 期间动画仍要先播，
	# ACK 到达后再恢复输入（修复前这里会一直隐藏骰行）。
	ui._lan_pending_seq = 41
	ui._lan_pending_kind = LanProtocol.ACTION_REROLL
	ui._lan_action_pending = true
	ui._human_active = false
	ui._apply_net_snapshot(b.snapshot(), meta2, 2)
	assert(ui._lan_anim_queue.size() == 1)
	ui._on_lan_action_ack(41, true, "")
	assert(not ui._human_active)
	var drain_frames := 0
	while (not ui._lan_anim_queue.is_empty() or not ui._human_active) and drain_frames < 900:
		await process_frame
		drain_frames += 1
	assert(ui._lan_anim_queue.is_empty())
	assert(ui.dice_row.visible)
	assert(ui._human_active)
	# 动画 id 在快照中缺失时也必须恢复骰行/输入，不能永久隐藏。
	var bad_meta := {
		"kind": "reroll", "round": b.round, "active": 1, "phase": "defense", "awaiting": true,
		"anim": "reroll", "anim_ids": [999999], "anim_idx": 1, "anim_quick": true,
	}
	ui._apply_net_snapshot(b.snapshot(), bad_meta, 4)
	assert(ui._lan_anim_queue.size() == 1)
	var bad_frames := 0
	while not ui._lan_anim_queue.is_empty() and bad_frames < 900:
		await process_frame
		bad_frames += 1
	assert(ui._lan_anim_queue.is_empty())
	assert(ui.dice_row.visible)
	assert(ui._human_active)
	# 实时选骰预览入口：只接受对手当前回合/阶段、本地不在选骰、id 属于对手骰池的包
	var tgt: Die = ui.battle.players[1].dice[0]
	var tgt2: Die = ui.battle.players[1].dice[1]
	ui._human_active = false
	ui._en_committed = false
	ui._active_idx = 1
	ui._lan_cur_phase = "defense"
	ui._enemy_live_ids.clear()
	ui._on_lan_selection_preview([int(tgt.id)], ui.battle.round, "defense")
	assert(ui._enemy_live_ids == [int(tgt.id)])
	assert(ui.sel_sum.visible)
	assert(ui.sel_sum_value.text == str(Battle.dice_sum([tgt])))
	assert(ui.sel_sum_title.text == "敌方骰子点数")
	# 过期 round / 阶段不符 / 本地正在选骰 / 非法 id 一律忽略
	ui._on_lan_selection_preview([int(tgt2.id)], ui.battle.round + 1, "defense")
	ui._on_lan_selection_preview([int(tgt2.id)], ui.battle.round, "attack")
	assert(ui._enemy_live_ids == [int(tgt.id)])
	ui._human_active = true
	ui._on_lan_selection_preview([int(tgt2.id)], ui.battle.round, "defense")
	assert(ui._enemy_live_ids == [int(tgt.id)])
	ui._human_active = false
	ui._on_lan_selection_preview([999999], ui.battle.round, "defense")
	assert(ui._enemy_live_ids == [int(tgt.id)])
	ui._enemy_live_ids.clear()
	ui._human_active = true
	ui.refresh()
	# 拖拽选骰复用同一套 battle_ui 代码：LAN 客机视图同样支持多选/取消。
	var drag_dice: Array = []
	for d in ui.battle.players[0].dice:
		if not ui._is_mingding(d):
			drag_dice.append(d)
	assert(drag_dice.size() >= 2)
	var dd0: Die = drag_dice[0]
	var dd1: Die = drag_dice[1]
	ui._sel.clear()
	ui.refresh()
	ui._on_die_button_down(dd0)
	ui._drag_hit(dd1)
	ui._on_die_button_up(dd0)
	ui._on_die(dd0)   # 模拟 release 补发的 pressed：由拖拽抑制
	assert(ui._sel.has(dd0) and ui._sel.has(dd1))
	ui._sel.clear()
	ui.refresh()
	# 终局结果到达时若仍有排队动画，客机不能提前清空：先播完最后一段再收面板。
	ui._apply_net_snapshot(b.snapshot(), meta2, 3)
	assert(ui._lan_anim_queue.size() == 1)
	ui._on_lan_result({"winner": 0, "reason": "测试终局"})
	assert(ui._lan_result_pending)
	assert(ui._lan_anim_queue.size() == 1)   # 结果不得清掉待播动画
	var result_frames := 0
	while not ui._lan_force_end and result_frames < 900:
		await process_frame
		result_frames += 1
	assert(ui._lan_force_end)
	assert(ui._lan_anim_queue.is_empty())
	# 客机视图的 HP 事件目标置换：主机命中 player1（客机本地）后，客机必须在本地
	# 血条上方显示红字；主机治疗 player0（客机敌方）后，在敌方血条上方显示蓝字。
	b.players[0].hp = 10
	b.players[1].hp = 20
	assert(b.damage(b.players[1], 4, 1, 0, "main") == 4)
	assert(b.heal(b.players[0], 3) == 3)
	var child_before: int = ui.get_child_count()
	ui._apply_net_snapshot(b.snapshot(), {"kind": "settle", "active": -1}, 99)
	var lan_dmg: Label = null
	var lan_heal: Label = null
	for i in range(child_before, ui.get_child_count()):
		var node: Node = ui.get_child(i)
		if node is Label:
			var txt: String = (node as Label).text
			if txt == "-4":
				lan_dmg = node as Label
			elif txt == "+3":
				lan_heal = node as Label
	assert(lan_dmg != null and lan_heal != null)
	assert(lan_dmg.get_theme_color("font_color").g < 0.5)
	assert(lan_heal.get_theme_color("font_color").b > 0.8)
	assert(lan_dmg.global_position.y + lan_dmg.size.y <= ui.player_hp_bar.global_position.y)
	assert(lan_heal.global_position.y + lan_heal.size.y <= ui.enemy_hp_bar.global_position.y)
	assert(ui.player_hp.text.begins_with("HP 16/"))
	assert(ui.enemy_hp.text.begins_with("HP 13/"))
	print("UI LAN ANIM OK frames=%d" % frames)
	ui.queue_free()
	s.close_session()
	await process_frame
	quit(0)
