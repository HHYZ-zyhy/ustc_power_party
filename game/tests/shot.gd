extends SceneTree

# 布局截图工具：依次截取选卡 / 战斗 / 选中骰 / 投骰瞬间 / 我方已选块 / 曜彩弹窗 / 效果显示 / 完整战报 / 战绩页九张
# godot --path . -s res://tests/shot.gd

const UiDriver = preload("res://tests/ui_driver.gd")

func _init() -> void:
	# 输出目录 = 工程根上一级的 _frames/（随工程位置推导，勿写死盘符路径；
	# 目录被清理时自动重建，避免截图散落/失败）
	var frames_dir: String = ProjectSettings.globalize_path("res://").path_join("..").simplify_path() + "/_frames/"
	DirAccess.make_dir_recursive_absolute(frames_dir)
	var sel: Node = load("res://scenes/select.tscn").instantiate()
	root.add_child(sel)
	for i in range(30):
		await process_frame
	sel._on_char("physics")   # 展示「选中角色 → 自动选推荐曜彩」的界面状态
	for i in range(5):
		await process_frame
	root.get_texture().get_image().save_png(frames_dir + "shot_selectscene.png")
	root.remove_child(sel)
	sel.free()
	GameStateData.char_id = "physics"
	GameStateData.yc_name = "网络渗透"
	# 等人类首个可操作阶段（进攻或防御）直接截图；若本局在人类操作前就结束，换一局。
	# 旧实现会替人类确认防御再等进攻，偶尔在首回合被击倒后截到终局态。
	var ui: Node = null
	for attempt in range(4):
		var cand: Node = load("res://scenes/battle.tscn").instantiate()
		root.add_child(cand)
		for i in range(30):
			await process_frame
		await _wait_human_phase(cand)
		if cand.battle.winner < 0 and cand._human_active:
			ui = cand
			break
		await _wait_summary(cand)   # 让协程停在战绩页再释放，避免 await 中途 free
		root.remove_child(cand)
		cand.free()
	if ui == null:
		push_error("shot: 4 次尝试均未取得人类可操作阶段")
		quit(1)
		return
	for i in range(10):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(frames_dir + "shot_select.png")
	# 选中两颗骰：展示 3D 骰的金色描边（不重建 SubViewport）；
	# 同时模拟敌方已提交，核对「中心蓝圈=我方骰子点数 + 敌方合计在骰块下方」。
	ui._sel.clear()
	var pick: Array = ui.battle.players[0].dice
	var me: Dictionary = ui.battle.players[0]
	var en: Dictionary = ui.battle.players[1]
	for i in range(mini(2, pick.size())):
		ui._sel.append(pick[i])
	en.sel = en.dice.slice(0, mini(2, en.dice.size()))
	# 截图夹具：敌方已提交的骰子必须带有真实点数；首回合防御方原本未投掷，
	# 显示层会给出占位 1，这里补上点数让「总计」与骰面一致。
	for i in range(en.sel.size()):
		en.sel[i].value = i + 1
	ui._en_committed = true
	ui._active_idx = 0
	ui._human_active = true
	ui.refresh()
	for i in range(10):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(frames_dir + "shot_dice_selected.png")
	# 投骰瞬间：不 await 异步演出函数，等 RollView 显示并翻滚若干帧后抓中间帧；
	# 随后等演出自然收层，再继续后面的已选块/弹窗/战绩截图。
	ui._animate_roll(pick, 0)
	for i in range(24):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(frames_dir + "shot_roll.png")
	var roll_waited := 0
	while ui.roll_view.visible and roll_waited < 600:
		await process_frame
		roll_waited += 1
	if ui.roll_view.visible:
		push_error("shot: 投骰演出未在 600 帧内结束")
		quit(1)
		return
	# 我方提交后：所选骰子移到右下块、合计在骰子上方；模拟对手选骰中，核对中心红圈。
	ui._sel.clear()
	me.sel = pick.slice(0, mini(2, pick.size()))
	en.sel = []
	ui._en_committed = false
	ui._human_active = false
	ui._active_idx = 1
	ui._enemy_live_ids.clear()
	for i in range(mini(2, en.dice.size())):
		ui._enemy_live_ids.append(int(en.dice[i].id))
	ui.refresh()
	for i in range(10):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(frames_dir + "shot_own_selected.png")
	# 恢复真实可操作状态，继续后续曜彩/效果显示/战绩截图
	me.sel = []
	ui._enemy_live_ids.clear()
	ui._en_committed = false
	ui._human_active = true
	ui._active_idx = 0
	ui.dice_row.visible = true
	ui.refresh()
	ui._on_yc()
	for i in range(10):
		await process_frame
	root.get_texture().get_image().save_png(frames_dir + "shot_yc.png")
	ui._on_yc_close()
	ui.glossary.open("骇入")
	for i in range(10):
		await process_frame
	root.get_texture().get_image().save_png(frames_dir + "shot_glossary.png")
	ui.glossary.visible = false
	# 完整战报：补几条代表性事件（只写日志，不改 HP/骰面），核对伤害/瞬伤/升级/虹吸的
	# 中文句式与着色；真实对局中同一份 battle.log 由核心层自动记录。
	ui.battle._append_log("dmg dealer player0 target player1 amount 7 kind main")
	ui.battle._append_log("dmg dealer player1 target player0 amount 3 kind instant")
	ui.battle._append_log("fx holder player0 op upgrade_sel n 0 pct 0")
	ui.battle._append_log("heal target player0 amount 4 kind leech")
	ui.refresh()
	ui._open_log_view()
	for i in range(10):
		await process_frame
	root.get_texture().get_image().save_png(frames_dir + "shot_log.png")
	ui._close_log_view()
	# 战绩页必须来自真实对局：自动替人类打完（含曜彩/重投），沿用 _run 的汇总逻辑，
	# 不再手工摆 stats/winner（旧截图因此显示「总回合数 0」、承受伤害 0）
	var reached: bool = await _play_to_summary(ui)
	if not reached:
		push_error("shot: 对局在 60000 帧内未到达战绩页，终止截图")
		quit(1)
		return
	for i in range(10):
		await process_frame
	root.get_texture().get_image().save_png(frames_dir + "shot_summary.png")
	quit(0)

# 快进到条件满足/超时；time_scale 只加速等待，规则与真实对局一致
func _fast_forward(ui: Node, done: Callable, max_frames: int) -> void:
	Engine.time_scale = 10.0
	var frame := 0
	while frame < max_frames and not ui.summary_view.visible:
		await process_frame
		frame += 1
		if done.call():
			break
	Engine.time_scale = 1.0

# 等到人类首个可操作阶段（进攻或防御）；不替人类确认，保留真实可操作界面用于截图
func _wait_human_phase(ui: Node) -> void:
	await _fast_forward(ui, func() -> bool: return ui.battle.winner >= 0 or ui._human_active, 12000)

func _wait_summary(ui: Node) -> void:
	await _fast_forward(ui, func() -> bool: return false, 60000)

# 快进完整对局到战绩页：time_scale 只加速演出/等待，规则与真实对局一致
func _play_to_summary(ui: Node) -> bool:
	Engine.time_scale = 10.0
	var frame := 0
	while not ui.summary_view.visible and frame < 60000:
		await process_frame
		frame += 1
		UiDriver.click(ui, frame)
	Engine.time_scale = 1.0
	return ui.summary_view.visible
