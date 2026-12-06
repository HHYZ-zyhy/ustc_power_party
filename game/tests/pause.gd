extends SceneTree

# 战斗暂停回归：左侧编号已移除、右上角暂停键、1/4 屏暂停面板、单机冻结/恢复、
# 联机等待对方继续的按钮状态。真实 ENet 双端同步另由双进程探针验证。
# godot --headless -s res://tests/pause.gd

func _init() -> void:
	Engine.time_scale = 60.0
	var ui: Node = load("res://scenes/battle.tscn").instantiate()
	root.add_child(ui)
	# 硬币全屏演出期间暂停键隐藏，等它收层并进入人类可操作阶段后再验证暂停。
	for _i in range(600):
		await process_frame
		if ui._coin_done and not ui._coin_active:
			break
	for _i in range(6000):
		await process_frame
		if ui._human_active:
			break
	assert(ui._coin_done and not ui._coin_active)
	assert(ui._human_active)
	Engine.time_scale = 1.0
	await process_frame

	# 左侧轨道牌只保留「敌方/我方」，不再有 01/02 编号。
	assert(ui.find_child("RailENum", true, false) == null)
	assert(ui.find_child("RailPNum", true, false) == null)
	assert((ui.find_child("RailEName", true, false) as Label).text == "敌方")
	assert((ui.find_child("RailPName", true, false) as Label).text == "我方")

	# 暂停键在右上角、默认可见且可用；暂停层默认隐藏。
	assert(ui.pause_btn.visible)
	assert(not ui.pause_btn.disabled)
	assert(not ui.pause_layer.visible)
	assert(ui.pause_btn.global_position.x > 1600.0)
	var panel: PanelContainer = ui.find_child("PausePanel", true, false)
	assert(panel != null)
	assert(is_equal_approx(panel.anchor_left, 0.25) and is_equal_approx(panel.anchor_top, 0.25))
	assert(is_equal_approx(panel.anchor_right, 0.75) and is_equal_approx(panel.anchor_bottom, 0.75))
	assert((ui.find_child("PauseTitle", true, false) as Label).text == "游戏暂停")
	# 暂停面板皮肤：整块美术背景铺满面板，顶部徽记在标题上方，两者都必须真的加载到贴图。
	var art: TextureRect = ui.find_child("PauseArt", true, false)
	var emblem: TextureRect = ui.find_child("PauseEmblem", true, false)
	assert(art != null and art.texture != null)
	assert(emblem != null and emblem.texture != null)
	assert(art.get_index() == 0 and art.get_parent() == panel)
	assert(emblem.get_index() < (ui.find_child("PauseTitle", true, false) as Node).get_index())

	# 单机点击暂停：时间轴冻结、面板显示、两个按钮可用；等待期间对局状态不推进。
	ui._on_pause_pressed()
	assert(ui._paused)
	assert(ui.pause_layer.visible)
	assert(is_equal_approx(Engine.time_scale, 0.0))
	assert(ui.pause_status.text == "对局已暂停")
	assert(ui.pause_resume_btn.text == "继续游戏" and not ui.pause_resume_btn.disabled)
	assert(ui.pause_back_btn.text == "返回选卡" and not ui.pause_back_btn.disabled)
	var round_before: int = ui.battle.round
	var log_before: int = ui.battle.log_seq
	for _i in range(20):
		await process_frame
	assert(ui.battle.round == round_before and ui.battle.log_seq == log_before)

	# 单机继续：立即恢复，时间轴还原。
	ui._on_pause_resume()
	assert(not ui._paused)
	assert(not ui.pause_layer.visible)
	assert(is_equal_approx(Engine.time_scale, 1.0))

	# 联机暂停 UI：本地点继续后进入等待，按钮禁用、文案提示；对方也继续后由主机
	# 发来的 paused=false 状态解除暂停层。
	var fake_lan := LanSession.new()
	fake_lan.role = "client"
	fake_lan.game_active = true
	fake_lan.pause_active = true
	ui._lan = fake_lan
	ui._on_lan_pause_state(true, false, false)
	assert(ui._paused and ui.pause_layer.visible)
	fake_lan.pause_client_ready = true   # 模拟会话层已接受 ready（离线无 peer 不会真发 RPC）
	ui._on_pause_resume()
	assert(ui._pause_ready_local)
	assert(ui.pause_title.text == "等待对方继续")
	assert(ui.pause_status.text.contains("对方点击"))
	assert(ui.pause_resume_btn.disabled)
	ui._on_lan_pause_state(true, true, false)   # 本地已就绪、对方尚未就绪
	assert(ui.pause_title.text == "等待对方继续")
	assert(ui.pause_resume_btn.disabled)
	ui._on_lan_pause_state(true, false, true)   # 对方已就绪，提示本地点击继续
	assert(ui.pause_title.text == "游戏暂停")
	assert(ui.pause_status.text.contains("对方已点击继续"))
	assert(not ui.pause_resume_btn.disabled)
	ui._on_lan_pause_state(false, false, false) # 主机广播双方就绪 → 恢复
	assert(not ui._paused and not ui.pause_layer.visible)
	assert(is_equal_approx(Engine.time_scale, 1.0))

	# 客机点暂停但主机没回包：请求期间立即禁用暂停键并提示；5 秒计时兜底解锁
	# （不能只依赖 refresh 里的超时检查，主机不回包时可能一直没有刷新）。
	fake_lan.pause_active = false
	ui._on_pause_pressed()
	assert(ui._pause_request_pending)
	assert(ui.pause_btn.disabled)
	assert(ui.info_label.text.contains("已请求暂停"))
	var wait0 := Time.get_ticks_msec()
	while ui._pause_request_pending and Time.get_ticks_msec() - wait0 < 7000:
		await process_frame
	assert(not ui._pause_request_pending)
	assert(not ui.pause_btn.disabled)

	# 终局/断线到达时，等待主机确认的 pending 也必须立刻作废（计时器不能再刷新结算页）。
	ui._on_pause_pressed()
	assert(ui._pause_request_pending)
	ui._force_unpause_for_end()
	assert(not ui._pause_request_pending)

	ui._lan = null
	fake_lan.free()
	ui.queue_free()
	await process_frame
	Engine.time_scale = 1.0
	print("PAUSE OK")
	quit(0)
