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
	# 翻滚参数：主机 Crypto 生成、随动画快照下发，客机照参数播放（与单机同为每次随机，
	# 且两端轨迹一致）；不合法的参数不采用。
	var roll_params: Array = DiceRoll.random_params(b.players[1].dice, GameRng.new())
	assert(roll_params.size() == ids.size())
	assert(DiceRoll.valid_params(roll_params, ids.size()))
	assert(not DiceRoll.valid_params(roll_params, ids.size() + 1))
	assert(not DiceRoll.valid_params("bad", 1))
	assert(not DiceRoll.valid_params([[0, 0, 0, 1, 1, "x"]], 1))
	assert(not DiceRoll.valid_params([[0, 0, 629, 1, 1, 1]], 1))
	assert(not DiceRoll.valid_params([[0, 0, 0, 3, 1, 1]], 1))
	assert(not DiceRoll.valid_params([[0, 0, 0, 1, 1]], 1))
	var meta := {
		"kind": "roll", "round": b.round, "active": 1, "phase": "defense", "awaiting": true,
		"anim": "roll", "anim_ids": ids, "anim_idx": 1, "anim_quick": false,
		"anim_params": roll_params,
	}
	var ui: Node = load("res://scenes/battle.tscn").instantiate()
	root.add_child(ui)
	current_scene = ui
	await process_frame
	await process_frame
	assert(ui._lan != null and not ui._lan_host)
	assert(ui.battle.players.size() == 0)
	# 开局先手硬币（与单机同一套演出）：主机 coin 快照到达后客机必须排队播放，
	# 且在硬币播完前不露出骰行（不能先闪占位骰）；无头不播，队列项立即安全消费。
	var coin_b := Battle.new()
	assert(coin_b.setup(["physics", "life"], ["网络渗透", "实验防护"], GameRng.new()))
	ui._apply_net_snapshot(coin_b.snapshot(), {
		"kind": "coin", "round": coin_b.round, "active": -1,
	}, 0)
	assert(not ui.dice_row.visible, "硬币未播完前候选行不得露出")
	assert(not ui.enemy_dice_block.visible, "硬币未播完前敌方骰块不得露出")
	assert(ui._lan_anim_queue.size() == 1)
	assert(str(ui._lan_anim_queue[0].get("kind", "")) == "coin")
	assert(await ui._lan_play_anim(ui._lan_anim_queue.pop_front()))
	assert(ui._lan_anim_queue.is_empty() and not ui._lan_animating)
	# 硬币播完后客机仍要压住骰行：等 round_open 的「骰子出现」特效再登场，
	# 避免硬币收层后先闪一下未加特效的占位骰。
	assert(ui._coin_done)
	assert(not ui.dice_row.visible)
	assert(not ui.enemy_dice_block.visible)
	assert(ui._coin_hides_dice())
	# 阶段横幅三种模式共用同一份文案：联机主机在客机阶段也写「敌方」，不再写「客机」。
	assert(ui._phase_banner(0, "attack") == "你进攻")
	assert(ui._phase_banner(1, "defense") == "敌方防御")
	# 开局骰子出现：round_open 携带 appear_fx 时，客机也要排队同一套特效，
	# 并让后续投骰快照排在它后面（主机侧同样等特效播完才掷骰）。
	var open_b := Battle.new()
	assert(open_b.setup(["physics", "life"], ["网络渗透", "实验防护"], GameRng.new()))
	open_b.round_open()
	ui._apply_net_snapshot(open_b.snapshot(), {
		"kind": "round_open", "round": open_b.round, "active": -1, "appear_fx": true,
	}, 1)
	assert(ui._appear_fx_done)
	assert(ui._lan_anim_queue.size() == 1)
	assert(str(ui._lan_anim_queue[0].get("kind", "")) == "appear_fx")
	# 无头模式 DiceAppearFx 不排粒子，但队列项必须被安全消费。
	var appear_item: Dictionary = ui._lan_anim_queue.pop_front()
	assert(await ui._lan_play_anim(appear_item))
	assert(ui._lan_anim_queue.is_empty())
	assert(not ui._lan_animating)
	# 特效开始前骰行必须恢复（play_row 跳过隐藏视图），播完后双方骰行正常可见。
	assert(not ui._coin_hides_dice())
	assert(ui.dice_row.visible and ui.enemy_dice_block.visible)
	ui._apply_net_snapshot(b.snapshot(), meta, 1)
	assert(ui._lan_anim_queue.size() == 1)
	assert(ui._lan_anim_queue[0].get("params", []) == roll_params, "客机须原样采用主机下发的翻滚参数")
	assert(not ui.dice_row.visible)   # 客机自己的骰行在动画期间隐藏
	var frames := 0
	while (not ui._lan_anim_queue.is_empty() or not ui._human_active) and frames < 900:
		await process_frame
		frames += 1
	assert(ui._lan_anim_queue.is_empty())
	assert(ui.dice_row.visible)
	assert(ui._human_active)
	assert(ui._phase == "defense")
	# 迟到客机回归：如果客机在硬币/骰子出现特效之前先收到阶段快照（迟到/丢包重进），
	# 必须结束开局压骰状态，不能整局看不到骰行与敌方骰块。
	ui._lan_opening = true
	ui._coin_done = false
	ui._appear_fx_done = false
	assert(ui._coin_hides_dice())
	ui._apply_net_snapshot(b.snapshot(), {
		"kind": "await", "round": b.round, "active": -1, "phase": "defense",
	}, 9)
	assert(not ui._lan_opening)
	assert(not ui._coin_hides_dice())
	assert(ui.dice_row.visible and ui.enemy_dice_block.visible)
	ui._coin_done = true
	ui._appear_fx_done = true
	ui._human_active = true
	# 客机点击敌方（主机）曜彩名：只读介绍页复用同一套曜彩弹窗，refresh 不得自动关闭。
	# 视图置换后 players[1] 是远端主机，所以标题应显示主机曜彩「网络渗透」。
	assert(ui.enemy_yc.text.begins_with("网络渗透"))
	var lan_human_saved: bool = ui._human_active
	ui._human_active = false
	var yc_click := InputEventMouseButton.new()
	yc_click.button_index = MOUSE_BUTTON_LEFT
	yc_click.pressed = true
	ui._on_enemy_yc_input(yc_click)
	assert(ui.yc_popup.visible and ui.yc_dim.visible)
	assert(ui.yc_title.text == "敌方曜彩「网络渗透」")
	assert(ui.yc_intro.text.contains("面 4/4/4/4+"))
	assert(ui.yc_faces.get_child_count() == 6)
	assert(not ui.yc_use_btn.visible)
	ui.refresh()
	assert(ui.yc_popup.visible)
	ui._hide_yc_popup()
	# 己方曜彩名同样只读：客机本地是 life/实验防护
	assert(ui.player_yc.text.begins_with("实验防护"))
	ui._on_own_yc_input(yc_click)
	assert(ui.yc_popup.visible)
	assert(ui.yc_title.text == "我方曜彩「实验防护」")
	assert(ui.yc_intro.text.contains("面 7/7/7/1+"))
	assert(ui.yc_faces.get_child_count() == 6)
	assert(not ui.yc_use_btn.visible)
	assert(ui.yc_uses.text == "本局剩余%d次" % ui.battle.players[0].yc_uses)
	ui.refresh()
	assert(ui.yc_popup.visible)
	ui._hide_yc_popup()
	ui._human_active = lan_human_saved
	# 战报：客机视图的中文格式化与日志 token 置换（快照已把 player0/1 换成客机视角）
	assert(ui._log_event_text("dmg dealer player1 target player0 amount 3 kind instant") \
		== "我方受到 3 点瞬伤")
	ui.battle._append_log("dmg dealer player1 target player0 amount 3 kind instant")
	ui.refresh()
	assert(ui.log_line.text.contains("我方受到 3 点瞬伤"))
	# 完整战报面板在客机同样可用（与单机共用 LogView/格式化）
	ui._open_log_view()
	assert(ui.log_view.visible and ui.log_rich.text.contains("我方受到 3 点瞬伤"))
	ui._close_log_view()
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
		"anim_params": [[1, 2, 3]],
	}
	ui._apply_net_snapshot(b.snapshot(), bad_meta, 4)
	assert(ui._lan_anim_queue.size() == 1)
	assert(ui._lan_anim_queue[0].get("params", null) == [], "不合法的翻滚参数不得采用")
	var bad_frames := 0
	while not ui._lan_anim_queue.is_empty() and bad_frames < 900:
		await process_frame
		bad_frames += 1
	assert(ui._lan_anim_queue.is_empty())
	assert(ui.dice_row.visible)
	assert(ui._human_active)
	# anim_ids 元素类型错误（非整数）不能入队：否则 _lan_dice_by_ids 的 int({}) 会中断
	# 客机编排协程，之后所有快照/结果都收不到。坏包整段动画跳过即可。
	var type_meta := bad_meta.duplicate(true)
	type_meta["anim_ids"] = [{}]
	ui._apply_net_snapshot(b.snapshot(), type_meta, 5)
	assert(ui._lan_anim_queue.is_empty(), "非整数 anim_id 不得入队")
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
	assert((ui._enemy_views[tgt] as DieView)._selected)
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
	assert(not (ui._enemy_views[tgt] as DieView)._selected)
	# 对手（主机）提交快照：中心敌方合计必须多停留 0.5s 再收起（用户 2026-12-05 口径）。
	var commit_data: Dictionary = b.snapshot()
	commit_data["players"][0]["sel_ids"] = [int(b.players[0].dice[0].id)]
	ui._apply_net_snapshot(commit_data, {
		"kind": "commit", "round": b.round, "active": -1, "committer": 0,
	}, 10)
	assert(ui._active_idx == 1)
	assert(ui.sel_sum.visible)
	assert(ui.sel_sum_title.text == "敌方骰子点数")
	assert(ui.sel_sum_value.text == str(int(b.players[0].dice[0].value)))
	var commit_hold_frames := 0
	while ui.sel_sum.visible and commit_hold_frames < 120:
		await process_frame
		commit_hold_frames += 1
	assert(not ui.sel_sum.visible)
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
	var child_before: int = ui._stage.get_child_count()
	ui._apply_net_snapshot(b.snapshot(), {"kind": "settle", "active": -1}, 99)
	var lan_dmg: Label = null
	var lan_heal: Label = null
	for i in range(child_before, ui._stage.get_child_count()):
		var node: Node = ui._stage.get_child(i)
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
