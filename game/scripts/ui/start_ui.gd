extends Control

# 起始界面（欢迎页）：左侧 3D 骰盘（复用 DiceRoll / DieVisuals 的投骰演出），
# 右侧「单机游戏」「好友对决」两个入口。
# 两种模式都进入同一个 select.tscn：好友对决只是额外打开选卡页的联机设置浮层，
# 联机会话的建立/建房/加入统一由 select_ui 负责，起始页不再维护第二套 LAN UI。

const SELECT_SCENE := "res://scenes/select.tscn"
const YAOCAI_NAME := "顶刊论文"
# 起始页骰盘比战斗投骰更远：镜头与摆位同倍放大，骰子相对圆台更小、两行不挤在一起。
# 2.1 让 5 颗骰子在屏幕上的尺寸接近战斗页候选骰（约 128×150），不再占满面板。
const TRAY_SPREAD := 2.1

const GOLD := Color(1.0, 0.85, 0.30)
const CYAN := Color(0.30, 0.80, 1.0)
const PURPLE := Color(0.72, 0.45, 1.0)
const TEXT := Color(0.82, 0.86, 0.94)
const TEXT_DIM := Color(0.58, 0.64, 0.76)

var _dice: Array[Die] = []
var _rng := GameRng.new()
var _rolling := false
var _roll_count := 0
var _transitioning := false

@onready var title_label: Label = %Title
@onready var subtitle_label: Label = %Subtitle
@onready var dice_roll: Node3D = %DiceRoll
@onready var click_btn: Button = %Click
@onready var hint_label: Label = %Hint
@onready var legend_label: Label = %Legend
@onready var badge_label: Label = %Badge
@onready var single_card: Button = %SingleCard
@onready var friend_card: Button = %FriendCard
@onready var mode_title: Label = %ModeTitle
@onready var right_info: Label = %RightInfo

func _ready() -> void:
	_style_labels()
	_build_dice()
	_build_tray()
	_build_cards()
	click_btn.pressed.connect(_on_showcase_click)
	single_card.pressed.connect(_on_single)
	friend_card.pressed.connect(_on_friend)
	dice_roll.finished.connect(_on_roll_finished)
	resized.connect(queue_redraw)
	# 进入起始页先自动投一次，随后只有点击骰盘才重投。
	call_deferred("_initial_roll")

func _initial_roll() -> void:
	await get_tree().process_frame
	if is_inside_tree() and not _transitioning:
		_roll_showcase()

# ---------------- 背景 ----------------

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 2.0 or h < 2.0:
		return
	# 深蓝纵向渐变
	var bands := 64
	for i in range(bands):
		var t := float(i) / float(bands - 1)
		draw_rect(Rect2(0.0, h * t, w, h / float(bands) + 1.0),
			Color(0.035, 0.05, 0.14).lerp(Color(0.015, 0.02, 0.06), t))
	# 斜向霓虹色块，模拟竞技场背景墙
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, 0), Vector2(w * 0.64, 0),
		Vector2(w * 0.40, h * 0.54), Vector2(0, h * 0.68),
	]), Color(0.30, 0.10, 0.52, 0.26))
	draw_colored_polygon(PackedVector2Array([
		Vector2(w * 0.72, 0), Vector2(w, 0),
		Vector2(w, h * 0.58), Vector2(w * 0.58, h * 0.36),
	]), Color(0.06, 0.34, 0.62, 0.18))
	# 骰盘后方的蓝色光晕
	var center := Vector2(w * 0.36, h * 0.56)
	for i in range(7):
		draw_circle(center, 300.0 + float(i) * 58.0, Color(0.08, 0.32, 0.85, 0.012))
	# 竞技场地面透视细线（只留在骰盘外缘附近）
	for i in range(9):
		var x := w * 0.03 + float(i) * w * 0.045
		draw_line(Vector2(x, h), Vector2(w * 0.42 + float(i) * 18.0, h * 0.55),
			Color(0.10, 0.40, 0.90, 0.055), 1.0)
	draw_line(Vector2(w * 0.02, h * 0.90), Vector2(w * 0.98, h * 0.62),
		Color(0.20, 0.60, 1.0, 0.10), 1.0)
	# 外框与金色碎片
	draw_rect(Rect2(14, 14, w - 28, h - 28), Color(0.25, 0.65, 1.0, 0.16), false, 2.0)
	_draw_spark(Vector2(w * 0.94, h * 0.13), 16.0, GOLD)
	_draw_spark(Vector2(w * 0.89, h * 0.055), 9.0, GOLD)
	_draw_spark(Vector2(w * 0.71, h * 0.035), 7.0, CYAN)
	_draw_spark(Vector2(w * 0.035, h * 0.86), 10.0, PURPLE)
	_draw_spark(Vector2(w * 0.965, h * 0.78), 6.0, CYAN)

func _draw_spark(p: Vector2, s: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		p + Vector2(0, -s), p + Vector2(s * 0.36, 0),
		p + Vector2(0, s), p + Vector2(-s * 0.36, 0),
	]), Color(col.r, col.g, col.b, 0.85))
	draw_line(p + Vector2(-s * 1.15, 0), p + Vector2(s * 1.15, 0),
		Color(col.r, col.g, col.b, 0.38), 1.0)
	draw_line(p + Vector2(0, -s * 1.15), p + Vector2(0, s * 1.15),
		Color(col.r, col.g, col.b, 0.38), 1.0)

# ---------------- 骰盘 ----------------

func _build_dice() -> void:
	_dice.clear()
	# 顺序：顶刊、六面、八面 / 六面、顶刊（两行 3+2）
	var yc_a := Die.new()
	yc_a.sides = 6
	yc_a.yaocai = YAOCAI_NAME
	_dice.append(yc_a)
	var d6_a := Die.new()
	d6_a.sides = 6
	_dice.append(d6_a)
	var d8 := Die.new()
	d8.sides = 8
	_dice.append(d8)
	var d6_b := Die.new()
	d6_b.sides = 6
	_dice.append(d6_b)
	var yc_b := Die.new()
	yc_b.sides = 6
	yc_b.yaocai = YAOCAI_NAME
	_dice.append(yc_b)

# 在 DiceRoll 的镜头/灯光下摆一个霓虹骰盘：深色圆台 + 内外两圈发光边。
# 骰子停姿高度由 DiceRoll 固定为 0.9，台面取 -0.25，刚好托住八面骰的最低点。
func _build_tray() -> void:
	var deck := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 4.62 * TRAY_SPREAD
	cyl.bottom_radius = 4.82 * TRAY_SPREAD
	cyl.height = 0.22
	cyl.radial_segments = 96
	cyl.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.055, 0.095, 0.23)
	mat.roughness = 0.42
	mat.metallic = 0.25
	mat.metallic_specular = 0.45
	deck.mesh = cyl
	deck.material_override = mat
	deck.position = Vector3(0, -0.36, 0)
	dice_roll.add_child(deck)
	_add_ring(4.55 * TRAY_SPREAD, 4.68 * TRAY_SPREAD, -0.235, CYAN)
	_add_ring(3.03 * TRAY_SPREAD, 3.11 * TRAY_SPREAD, -0.23, PURPLE)
	# 台面边缘的刻度块，增强“骰盘”机械感：12 个实例共用同一网格/材质
	var tick_mesh := BoxMesh.new()
	tick_mesh.size = Vector3(0.16 * TRAY_SPREAD, 0.02, 0.42 * TRAY_SPREAD)
	var tick_mat := StandardMaterial3D.new()
	tick_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tick_mat.albedo_color = Color(0.26, 0.62, 1.0)
	for i in range(12):
		var ang := TAU * float(i) / 12.0
		var tick := MeshInstance3D.new()
		tick.mesh = tick_mesh
		tick.material_override = tick_mat
		tick.position = Vector3(cos(ang) * 4.18 * TRAY_SPREAD, -0.245, sin(ang) * 4.18 * TRAY_SPREAD)
		tick.rotation.y = -ang
		dice_roll.add_child(tick)

func _add_ring(inner: float, outer: float, y: float, col: Color) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = inner
	torus.outer_radius = outer
	torus.rings = 96
	torus.ring_segments = 16
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	ring.mesh = torus
	ring.material_override = mat
	ring.position = Vector3(0, y, 0)
	dice_roll.add_child(ring)

func _on_showcase_click() -> void:
	_roll_showcase()

func _roll_showcase() -> void:
	if _rolling or _transitioning or not is_inside_tree():
		return
	_rolling = true
	click_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_label.text = "投掷中…"
	for d in _dice:
		d.roll(_rng)
	dice_roll.roll(_dice.slice(0, 3), _dice.slice(3, 5), false, TRAY_SPREAD)

func _on_roll_finished() -> void:
	# 只处理当前这次投掷的完成信号；旧协程/重复信号不应把计数加两次
	if not _rolling:
		return
	_rolling = false
	_roll_count += 1
	click_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	hint_label.text = "点击骰盘再投一次 · 已投 %d 次" % _roll_count

# ---------------- 右侧模式卡 ----------------

func _style_labels() -> void:
	title_label.add_theme_font_size_override("font_size", 56)
	title_label.add_theme_color_override("font_color", Color(1.0, 0.93, 0.72))
	title_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	title_label.add_theme_constant_override("shadow_offset_x", 3)
	title_label.add_theme_constant_override("shadow_offset_y", 3)
	subtitle_label.add_theme_font_size_override("font_size", 20)
	subtitle_label.add_theme_color_override("font_color", CYAN)
	mode_title.add_theme_font_size_override("font_size", 28)
	mode_title.add_theme_color_override("font_color", Color(0.90, 0.94, 1.0))
	right_info.add_theme_font_size_override("font_size", 18)
	right_info.add_theme_color_override("font_color", TEXT_DIM)
	badge_label.add_theme_font_size_override("font_size", 24)
	badge_label.add_theme_color_override("font_color", GOLD)
	legend_label.add_theme_font_size_override("font_size", 18)
	legend_label.add_theme_color_override("font_color", Color(0.62, 0.82, 1.0))
	hint_label.add_theme_font_size_override("font_size", 22)
	hint_label.add_theme_color_override("font_color", GOLD)
	hint_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	hint_label.add_theme_constant_override("shadow_offset_x", 2)
	hint_label.add_theme_constant_override("shadow_offset_y", 2)
	# 三个文字标签叠在 Click 覆盖层之上；必须让鼠标事件穿透，否则点在“点击骰盘投掷”
	# 或图例上时按钮收不到 pressed，表现为局部点不动。
	for lab in [badge_label, legend_label, hint_label]:
		(lab as Label).mouse_filter = Control.MOUSE_FILTER_IGNORE

func _build_cards() -> void:
	_setup_card(single_card, "1P", "单机游戏", "挑战 AI · 选择角色与曜彩骰", GOLD)
	_setup_card(friend_card, "2P", "好友对决", "局域网 1v1 · 进入联机设置", CYAN)
	# 骰盘边框：深色半透明 + 青蓝描边
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035, 0.065, 0.16, 0.80)
	panel_style.border_color = Color(0.28, 0.70, 1.0, 0.55)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(26)
	panel_style.shadow_color = Color(0.10, 0.45, 1.0, 0.22)
	panel_style.shadow_size = 18
	panel_style.content_margin_left = 6.0
	panel_style.content_margin_right = 6.0
	panel_style.content_margin_top = 6.0
	panel_style.content_margin_bottom = 6.0
	($Margin/HBox/Left/Showcase/Panel as PanelContainer).add_theme_stylebox_override("panel", panel_style)

func _setup_card(card: Button, badge: String, title: String, desc: String, accent: Color) -> void:
	card.text = ""
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		var bg := Color(0.075, 0.09, 0.19, 0.95)
		var border: Color = accent.darkened(0.18)
		var shadow := 8
		if state == "hover":
			bg = Color(0.11, 0.14, 0.28, 0.98)
			border = accent
			shadow = 18
		elif state == "pressed":
			bg = Color(0.055, 0.07, 0.15, 1.0)
			border = accent
		elif state == "focus":
			border = accent
		sb.bg_color = bg
		sb.border_color = border
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(18)
		sb.shadow_color = Color(accent.r, accent.g, accent.b, 0.20)
		sb.shadow_size = shadow
		card.add_theme_stylebox_override(state, sb)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	card.add_child(margin)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(h)
	var badge_lbl := Label.new()
	badge_lbl.text = badge
	badge_lbl.custom_minimum_size = Vector2(92, 0)
	badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_lbl.add_theme_font_size_override("font_size", 54)
	badge_lbl.add_theme_color_override("font_color", accent)
	badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(badge_lbl)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 36)
	t.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0))
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	var d := Label.new()
	d.text = desc
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_font_size_override("font_size", 19)
	d.add_theme_color_override("font_color", TEXT_DIM)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(d)
	var arrow := Label.new()
	arrow.text = "›"
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arrow.add_theme_font_size_override("font_size", 48)
	arrow.add_theme_color_override("font_color", accent)
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(arrow)

# ---------------- 单机 / 好友对决 ----------------

func _on_single() -> void:
	_enter_select(false)

func _on_friend() -> void:
	_enter_select(true)

# 两种模式共用同一个选卡场景；好友对决只把 lan_prompt 置 true，
# 由 select_ui._ready() 打开联机设置浮层，避免起始页再维护一套建房/加入 UI。
func _enter_select(open_lan: bool) -> void:
	if _transitioning:
		return
	_transitioning = true
	GameStateData.lan_prompt = open_lan
	_clear_session()
	var err: int = get_tree().change_scene_to_file(SELECT_SCENE)
	if err != OK:
		_transitioning = false
		GameStateData.lan_prompt = false
		right_info.text = "进入选卡失败（错误码 %d），请重试" % err

func _clear_session() -> void:
	var s: LanSession = LanSession.current
	if s != null and is_instance_valid(s):
		s.close_session()
