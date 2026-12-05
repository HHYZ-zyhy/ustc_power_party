extends SceneTree

# 起始页冒烟测试：开场自动进入 Start、骰盘构成/缩小、点击重投、
# 好友对决自动打开选卡页联机浮层、单机入口进入同一个选卡页、返回按钮回 Start。
# godot --headless -s res://tests/ui_start.gd

func _init() -> void:
	Engine.time_scale = 10.0
	# 主场景先播开场；开场没有「开始游戏」按钮，播完自动进起始页。
	assert(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/opening.tscn")
	var opening: Node = load("res://scenes/opening.tscn").instantiate()
	assert((opening.get_node("Video") as TextureRect).stretch_mode \
		== TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	assert(opening.get_node_or_null("StartBtn") == null)
	root.add_child(opening)
	current_scene = opening
	var wait := 0
	while wait < 180 and (current_scene == null or current_scene.name != "Start"):
		await process_frame
		wait += 1
	assert(current_scene != null and current_scene.name == "Start")
	var s: Node = current_scene
	for i in range(10):
		await process_frame
	# 起始页可点控件统一手型：骰盘覆盖层与两张模式卡
	assert(s.click_btn.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND)
	assert(s.single_card.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND)
	assert(s.friend_card.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND)
	# 骰盘固定构成：2 顶刊论文（6 面 99）+ 2 普通六面 + 1 普通八面
	assert(s._dice.size() == 5)
	# 起始页骰子缩到接近战斗页大小（TRAY_SPREAD 越大骰子越小）；防止误改回 1.35
	var spread := float(s.get_script().get_script_constant_map().get("TRAY_SPREAD", 0.0))
	assert(spread >= 2.0 and spread <= 2.3)
	var yc := 0
	var d6 := 0
	var d8 := 0
	for d in s._dice:
		if d.yaocai == "顶刊论文":
			yc += 1
			assert(d.sides == 6)
		elif d.sides == 6:
			d6 += 1
		elif d.sides == 8:
			d8 += 1
	assert(yc == 2 and d6 == 2 and d8 == 1)
	# 图例/徽标/提示文字叠在 Click 覆盖层之上，必须让鼠标穿透，否则局部点不动骰盘
	for lab in [s.hint_label, s.legend_label, s.badge_label]:
		assert(lab.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	var faces: Array = GameData.YAOCAI["顶刊论文"].faces
	assert(faces.size() == 6)
	for f in faces:
		assert(int(f.points) == 99)
	# 进入起始页自动投一次；点击骰盘再投一次（time_scale 加速）
	var frames := 0
	while s._rolling and frames < 240:
		await process_frame
		frames += 1
	assert(not s._rolling)
	assert(s._roll_count == 1)
	# 投骰视口空闲时停更（只保留最后一帧），避免隐藏的 760×360 3D 视口每帧渲染。
	var roll_sv := (s.dice_roll as Node).get_parent() as SubViewport
	assert(roll_sv != null)
	assert(roll_sv.render_target_update_mode == SubViewport.UPDATE_ONCE)
	s.click_btn.pressed.emit()
	assert(s._rolling)
	assert(roll_sv.render_target_update_mode == SubViewport.UPDATE_ALWAYS)
	frames = 0
	while s._rolling and frames < 240:
		await process_frame
		frames += 1
	assert(not s._rolling)
	assert(s._roll_count == 2)
	assert(roll_sv.render_target_update_mode == SubViewport.UPDATE_ONCE)
	# 好友对决：不再在起始页建会话，只切到选卡页并自动打开同一套联机浮层
	s._on_friend()
	frames = 0
	while frames < 30 and (current_scene == null or current_scene.name != "Select"):
		await process_frame
		frames += 1
	assert(current_scene != null and current_scene.name == "Select")
	assert(not GameStateData.lan_prompt)
	assert(current_scene._lan_dim.visible)
	assert(current_scene._lan_btn.visible)
	assert(current_scene._net_bar.visible)
	assert(current_scene.start_btn.disabled)
	assert(current_scene.start_btn.mouse_default_cursor_shape == Control.CURSOR_ARROW)
	assert(current_scene.gauntlet_btn.mouse_default_cursor_shape == Control.CURSOR_ARROW)
	assert(current_scene._lan_btn.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND)
	assert(current_scene._lan_host_btn.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND)
	assert(current_scene._lan_join_btn.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND)
	assert((current_scene.get_node("%BackBtn") as Button).mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND)
	assert(current_scene._net_bar.text.contains("联机模式"))
	current_scene._close_lan_panel()
	assert(not current_scene._lan_dim.visible)
	var old: Node = current_scene
	root.remove_child(old)
	old.free()
	# 单机入口进入同一个选卡页，但不自动打开联机浮层
	var st2: Node = load("res://scenes/start.tscn").instantiate()
	root.add_child(st2)
	current_scene = st2
	for i in range(6):
		await process_frame
	st2._on_single()
	frames = 0
	while frames < 30 and (current_scene == null or current_scene.name != "Select"):
		await process_frame
		frames += 1
	assert(current_scene != null and current_scene.name == "Select")
	assert(not GameStateData.lan_prompt)
	# 单机模式不再显示联机按钮/联机状态行，右侧按钮仍是「开始对局」
	assert(not current_scene._lan_btn.visible)
	assert(not current_scene._net_bar.visible)
	assert(current_scene.gauntlet_btn.visible)
	assert(current_scene.gauntlet_hint.visible)
	assert(current_scene.gauntlet_hint.text.contains("高难挑战"))
	assert(current_scene.start_btn.text == "开始对局")
	assert(not current_scene._lan_dim.visible)
	# 左上角「返回」回到起始页，而不是退出游戏
	var back: Button = current_scene.get_node("%BackBtn")
	assert(back != null and back.text == "返回")
	back.pressed.emit()
	frames = 0
	while frames < 30 and (current_scene == null or current_scene.name != "Start"):
		await process_frame
		frames += 1
	assert(current_scene != null and current_scene.name == "Start")
	print("UI START OK rolls=2")
	quit(0)
