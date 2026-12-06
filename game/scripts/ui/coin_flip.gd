extends Control

# 先手硬币演出层：全屏压暗 + 居中 3D 硬币 + 抛掷/翻面动画。
# 纯展示组件：不参与先手判定，也不读取 Battle；由调用方决定显示哪一面。
#   FACE_FIRST  = 红面金剑 = 先手
#   FACE_SECOND = 蓝面金盾 = 后手
# 调用：show_face(face) 静态展示；play(face, auto_hide) 播抛掷；await play_and_wait(...)。
# 单机与联机均由 battle_ui._play_coin_intro() 接入；联机时主机发 coin 快照，两端同时播放同一面
# （客机视图置换后同样按本地视角显示先手/后手，与单机画面一致）。

signal landed(face: int)
signal closed

const CoinVisuals = preload("res://scripts/ui/coin_visuals.gd")
const VIEW_SIZE := 620
const REST_TILT_DEG := 66.0
const REST_Y := 0.0
const HOP_HEIGHT := 1.0
const SPIN_TURNS := 2.0
const INTRO_FADE := 0.15
const DIP_TIME := 0.12
const UP_TIME := 0.42
const DOWN_TIME := 0.44
const BOUNCE_TIME := 0.18
const RESULT_HOLD_TIME := 2.0
const RESULT_FADE_IN := 0.26
const FADE_TIME := 0.28
const LAND_BOUNCE_HEIGHT := 0.12

const RESULT_FIRST_COLOR := Color(1.0, 0.82, 0.36)
const RESULT_SECOND_COLOR := Color(0.55, 0.78, 1.0)
# 文字布局参照原作截图「硬币显示」：顶部小标题 + 硬币下方大字 + 深色胶囊副标题。
const TITLE_TEXT := "投掷硬币"
const HINT_FIRST := "由您先发起攻击"
const HINT_SECOND := "由对手先发起攻击"

var _sv: SubViewport
var _coin: Node3D
var _glow: TextureRect
var result_label: Label
var _title: Label
var _hint_panel: PanelContainer
var _hint: Label
var _busy: bool = false
var _tween: Tween
var _result_tween: Tween
var _accent_tween: Tween
var _face: int = CoinVisuals.FACE_FIRST
var _gen: int = 0
# 可选副标题/结果覆盖：AI 自动对战用「蓝方先手/红方先手」与「由蓝方/红方先发起攻击」
# 替代「先手/后手」「您/对手」；留空保持原有 PVE/LAN 文案，只影响展示，不改变落面判定。
var result_text: String = ""
var hint_text: String = ""

static var _glow_tex: GradientTexture2D

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	visible = false

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.006, 0.012, 0.028, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var glow := TextureRect.new()
	glow.name = "Glow"
	glow.texture = _glow_texture()
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.anchor_left = 0.5
	glow.anchor_top = 0.5
	glow.anchor_right = 0.5
	glow.anchor_bottom = 0.5
	glow.offset_left = -390
	glow.offset_top = -390
	glow.offset_right = 390
	glow.offset_bottom = 390
	add_child(glow)
	_glow = glow

	var view := SubViewportContainer.new()
	view.name = "View"
	view.stretch = true
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.anchor_left = 0.5
	view.anchor_top = 0.5
	view.anchor_right = 0.5
	view.anchor_bottom = 0.5
	view.offset_left = -VIEW_SIZE * 0.5
	view.offset_top = -VIEW_SIZE * 0.5
	view.offset_right = VIEW_SIZE * 0.5
	view.offset_bottom = VIEW_SIZE * 0.5
	add_child(view)

	_sv = SubViewport.new()
	_sv.name = "CoinViewport"
	_sv.size = Vector2i(VIEW_SIZE, VIEW_SIZE)
	_sv.transparent_bg = true
	_sv.own_world_3d = true
	_sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.add_child(_sv)
	_build_world()

	result_label = Label.new()
	result_label.name = "Result"
	result_label.anchor_left = 0.5
	result_label.anchor_top = 0.5
	result_label.anchor_right = 0.5
	result_label.anchor_bottom = 0.5
	result_label.offset_left = -320
	result_label.offset_top = 276
	result_label.offset_right = 320
	result_label.offset_bottom = 356
	result_label.pivot_offset = Vector2(320, 40)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result_label.add_theme_font_size_override("font_size", 62)
	result_label.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.05, 0.95))
	result_label.add_theme_constant_override("outline_size", 10)
	result_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	result_label.add_theme_constant_override("shadow_offset_x", 0)
	result_label.add_theme_constant_override("shadow_offset_y", 4)
	result_label.visible = false
	result_label.modulate.a = 0.0
	add_child(result_label)

	# 顶部小标题：整段演出期间常驻（原作截图里硬币上方一直有「投掷硬币」）。
	_title = Label.new()
	_title.name = "Title"
	_title.text = TITLE_TEXT
	_title.anchor_left = 0.5
	_title.anchor_top = 0.5
	_title.anchor_right = 0.5
	_title.anchor_bottom = 0.5
	_title.offset_left = -320
	_title.offset_top = -VIEW_SIZE * 0.5 - 76
	_title.offset_right = 320
	_title.offset_bottom = -VIEW_SIZE * 0.5 - 24
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_theme_font_size_override("font_size", 34)
	_title.add_theme_color_override("font_color", Color(0.80, 0.90, 1.0))
	_title.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.05, 0.95))
	_title.add_theme_constant_override("outline_size", 6)
	add_child(_title)

	# 底部胶囊副标题：落定后与大字一起出现，说明这局由谁先手。
	_hint_panel = PanelContainer.new()
	_hint_panel.name = "HintPanel"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.04, 0.09, 0.86)
	sb.border_color = Color(0.22, 0.36, 0.52, 0.92)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(22)
	sb.content_margin_left = 32.0
	sb.content_margin_right = 32.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	_hint_panel.add_theme_stylebox_override("panel", sb)
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint = Label.new()
	_hint.name = "Hint"
	_hint.text = HINT_FIRST
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 26)
	_hint.add_theme_color_override("font_color", Color(0.86, 0.92, 1.0))
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_panel.add_child(_hint)
	_hint_panel.anchor_left = 0.5
	_hint_panel.anchor_top = 0.5
	_hint_panel.anchor_right = 0.5
	_hint_panel.anchor_bottom = 0.5
	_hint_panel.offset_left = -260
	_hint_panel.offset_right = 260
	_hint_panel.offset_top = 372
	_hint_panel.offset_bottom = 420
	_hint_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint_panel.visible = false
	_hint_panel.modulate.a = 0.0
	add_child(_hint_panel)

func _build_world() -> void:
	var world := Node3D.new()
	world.name = "World"
	_sv.add_child(world)

	var cam := Camera3D.new()
	cam.name = "Camera"
	cam.fov = 46.0
	world.add_child(cam)
	cam.position = Vector3(0.0, 2.0, 4.7)
	cam.look_at(Vector3(0.0, 0.15, 0.0))
	cam.current = true

	DieVisuals.add_lighting(world)
	var warm := OmniLight3D.new()
	warm.name = "WarmLight"
	warm.position = Vector3(1.8, 2.0, 2.8)
	warm.light_color = Color(1.0, 0.84, 0.58)
	warm.light_energy = 1.3
	warm.omni_range = 7.0
	world.add_child(warm)
	var cool := OmniLight3D.new()
	cool.name = "CoolLight"
	cool.position = Vector3(-2.0, 0.6, 1.6)
	cool.light_color = Color(0.35, 0.65, 1.0)
	cool.light_energy = 0.65
	cool.omni_range = 6.0
	world.add_child(cool)

	_coin = CoinVisuals.build_coin()
	world.add_child(_coin)
	world.add_child(CoinVisuals.build_stage())

func _glow_texture() -> GradientTexture2D:
	if _glow_tex != null:
		return _glow_tex
	var grad := Gradient.new()
	grad.set_color(0, Color(0.22, 0.50, 0.85, 0.30))
	grad.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	grad.add_point(0.55, Color(0.10, 0.24, 0.48, 0.10))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 512
	tex.height = 512
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	_glow_tex = tex
	return tex

# 静态展示某一面（供截图/调试/结算后停留使用）。
func show_face(face: int) -> void:
	if _coin == null:
		return
	if _accent_tween != null:
		_accent_tween.kill()
		_accent_tween = null
	_face = CoinVisuals.FACE_FIRST if face == CoinVisuals.FACE_FIRST else CoinVisuals.FACE_SECOND
	visible = true
	modulate.a = 1.0
	_sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_coin.position = Vector3(0.0, REST_Y, 0.0)
	_coin.rotation = Vector3(_rest_angle(_face), 0.0, deg_to_rad(-2.0))
	_coin.scale = Vector3.ONE
	if _glow != null:
		_glow.modulate = Color.WHITE
	_hide_result()

func _rest_angle(face: int) -> float:
	var base := deg_to_rad(REST_TILT_DEG)
	return base + (PI if face == CoinVisuals.FACE_SECOND else 0.0)

# 落定后显示「先手 / 后手」；颜色跟硬币面走（金 / 冰蓝）。
func _show_result(face: int, t: float) -> void:
	if result_label == null:
		return
	result_label.text = result_text if result_text != "" \
		else ("先手" if face == CoinVisuals.FACE_FIRST else "后手")
	var color: Color = RESULT_FIRST_COLOR if face == CoinVisuals.FACE_FIRST else RESULT_SECOND_COLOR
	result_label.add_theme_color_override("font_color", color)
	result_label.visible = true
	result_label.modulate.a = 0.0
	result_label.scale = Vector2(0.92, 0.92)
	if _hint_panel != null:
		_hint.text = hint_text if hint_text != "" \
			else (HINT_FIRST if face == CoinVisuals.FACE_FIRST else HINT_SECOND)
		_hint_panel.visible = true
		_hint_panel.modulate.a = 0.0
	if _result_tween != null:
		_result_tween.kill()
	_result_tween = create_tween()
	_result_tween.set_parallel(true)
	_result_tween.tween_property(result_label, "modulate:a", 1.0, RESULT_FADE_IN * t) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_result_tween.tween_property(result_label, "scale", Vector2.ONE, RESULT_FADE_IN * t * 1.15) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _hint_panel != null:
		# 副标题比大字晚一点出现，形成「先手」→「由您先发起攻击」的阅读顺序。
		_result_tween.tween_property(_hint_panel, "modulate:a", 1.0, RESULT_FADE_IN * t) \
			.set_delay(RESULT_FADE_IN * t * 0.6) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _hide_result() -> void:
	if _result_tween != null:
		_result_tween.kill()
		_result_tween = null
	if result_label == null:
		return
	result_label.visible = false
	result_label.modulate.a = 0.0
	result_label.scale = Vector2.ONE
	if _hint_panel != null:
		_hint_panel.visible = false
		_hint_panel.modulate.a = 0.0

# 落点反馈：硬币轻微弹一下、背景光晕按落面向金/蓝闪一下，让结果更有“落定”感。
func _landing_accent(t: float) -> void:
	if _accent_tween != null:
		_accent_tween.kill()
	var accent := create_tween()
	accent.set_parallel(true)
	if _coin != null:
		_coin.scale = Vector3(1.035, 1.0, 1.035)
		accent.tween_property(_coin, "scale", Vector3.ONE, 0.16 * t) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if _glow != null:
		var flash_col: Color = Color(1.55, 1.30, 0.74, 1.0) \
			if _face == CoinVisuals.FACE_FIRST else Color(0.86, 1.18, 1.55, 1.0)
		_glow.modulate = flash_col
		accent.tween_property(_glow, "modulate", Color.WHITE, 0.34 * t) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_accent_tween = accent

# 等待 tween 结束/被取消。Tween.kill() 不会发 finished（Godot 4），若直接
# await tween.finished，skip() 后 play() 协程会永久悬挂；这里按帧检查 gen/有效性。
func _await_tween(tw: Tween, gen: int) -> void:
	while gen == _gen and is_inside_tree() and tw.is_valid() and tw.is_running():
		await get_tree().process_frame

# 播放一次抛硬币。face 决定最后落在哪一面；auto_hide=true 时结果停留 RESULT_HOLD_TIME
# 后淡出并隐藏。速度 speed>1 会同步压缩淡入/抛掷/结果停留（测试/快进用）。
func play(face: int, auto_hide: bool = false, speed: float = 1.0) -> void:
	if _busy:
		return
	_busy = true
	_gen += 1
	var gen := _gen
	show_face(face)
	if _glow != null:
		# 抛起时让底光略亮一点，落定时再按金/蓝闪一下。
		_glow.modulate = Color(1.10, 1.10, 1.10, 1.0)
	var t: float = maxf(0.35, 1.0 / maxf(0.05, speed))
	# 先让压暗层与硬币淡入，再开始抛；避免硬币凭空弹出。
	modulate.a = 0.0
	var intro := create_tween()
	_tween = intro
	intro.tween_property(self, "modulate:a", 1.0, INTRO_FADE * t) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await _await_tween(intro, gen)
	if _tween == intro:
		_tween = null
	if gen != _gen or not is_inside_tree():
		return
	var final_rot := _rest_angle(_face)
	_coin.rotation = Vector3(final_rot - TAU * SPIN_TURNS - 0.55, deg_to_rad(-14.0), deg_to_rad(-4.0))
	var dip := DIP_TIME * t
	var up := UP_TIME * t
	var down := DOWN_TIME * t
	var bounce := BOUNCE_TIME * t
	var total := dip + up + down + bounce
	_set_hop(0.0, dip, up, down, bounce)
	var tw := create_tween()
	_tween = tw
	# 高度用 tween_method 单轨计算：同一条 Tween 里对同一 position 排多段
	# 属性 tween 在 Godot 4.7 会被后段覆盖（实测 y 一直停在 0），故改为逐帧设置。
	tw.set_parallel(true)
	tw.tween_method(func(elapsed: float) -> void:
		_set_hop(elapsed, dip, up, down, bounce), 0.0, total, total)
	tw.tween_property(_coin, "rotation:x", final_rot, up + down) \
		.set_delay(dip).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# 轻微的水平摆头：让硬币在翻滚时露出侧边高光，而不是纯正面翻片。
	tw.tween_property(_coin, "rotation:y", deg_to_rad(7.0), up + down) \
		.set_delay(dip).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.chain().tween_property(_coin, "rotation:z", 0.0, 0.10 * t) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await _await_tween(tw, gen)
	if _tween == tw:
		_tween = null
	if gen != _gen or not is_inside_tree():
		return
	_set_hop(total, dip, up, down, bounce)
	_landing_accent(t)
	_show_result(_face, t)
	landed.emit(_face)
	if auto_hide:
		var hold := create_tween()
		_tween = hold
		hold.tween_interval(RESULT_HOLD_TIME * t)
		await _await_tween(hold, gen)
		if _tween == hold:
			_tween = null
		if gen != _gen or not is_inside_tree():
			return
		var fade := create_tween()
		_tween = fade
		fade.tween_property(self, "modulate:a", 0.0, FADE_TIME * t) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await _await_tween(fade, gen)
		if _tween == fade:
			_tween = null
		if gen != _gen or not is_inside_tree():
			return
		_hide()
		modulate.a = 1.0
	_busy = false
	closed.emit()

# elapsed 秒时的高度：先小下沉蓄力，再抛物线抛起，落台后加两次逐渐变小的回弹。
func _set_hop(elapsed: float, dip: float, up: float, down: float, bounce: float) -> void:
	if _coin == null:
		return
	var y := 0.0
	var squash := 0.0
	if elapsed < dip:
		var k: float = clampf(elapsed / maxf(0.001, dip), 0.0, 1.0)
		y = REST_Y - 0.13 * sin(PI * k)
		squash = 0.06 * sin(PI * k)
	else:
		var e: float = elapsed - dip
		if e < up:
			var k: float = clampf(e / maxf(0.001, up), 0.0, 1.0)
			y = HOP_HEIGHT * (1.0 - (1.0 - k) * (1.0 - k))
		elif e < up + down:
			var k: float = clampf((e - up) / maxf(0.001, down), 0.0, 1.0)
			y = HOP_HEIGHT * (1.0 - k * k)
		else:
			var k: float = clampf((e - up - down) / maxf(0.001, bounce), 0.0, 1.0)
			y = LAND_BOUNCE_HEIGHT * absf(sin(2.0 * PI * k)) * (1.0 - k)
	_coin.position = Vector3(0.0, REST_Y + y, 0.0)
	# 下沉蓄力时轻微压扁，抛起/落定后恢复；幅度很小，只做重量感。
	_coin.scale = Vector3(1.0 + squash * 0.5, 1.0 - squash, 1.0 + squash * 0.5)

func play_and_wait(face: int, auto_hide: bool = false, speed: float = 1.0) -> bool:
	if _busy:
		return false
	play(face, auto_hide, speed)
	await closed
	return true

func is_busy() -> bool:
	return _busy

func _hide() -> void:
	visible = false
	if _accent_tween != null:
		_accent_tween.kill()
		_accent_tween = null
	_hide_result()
	if _sv != null:
		_sv.render_target_update_mode = SubViewport.UPDATE_DISABLED

func skip() -> void:
	# 未 busy 也要收层：静态展示（show_face / play(face, false)）结束后仍留着全屏压暗层，
	# SubViewport 也停在 UPDATE_ALWAYS 每帧渲染。closed 只在本次真的收掉一层时发。
	var was_busy := _busy
	_gen += 1
	if _tween != null:
		_tween.kill()
		_tween = null
	_busy = false
	_hide()
	if was_busy:
		closed.emit()
