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
const CYAN := Color(0.31, 0.89, 1.0)
const TEXT := Color(0.92, 0.95, 1.0)
const TEXT_DIM := Color(0.62, 0.72, 0.86)

# 骰盘几何/材质静态缓存：起始页每次进入都重建一遍圆台/两圈环/12 个刻度，
# 尺寸只取决于 TRAY_SPREAD，缓存后重复进入不再重新生成网格。
static var _tray_cyl: CylinderMesh
static var _tray_mat: StandardMaterial3D
static var _ring_meshes: Dictionary = {}
static var _ring_mats: Dictionary = {}
static var _tick_mesh: BoxMesh
static var _tick_mat: StandardMaterial3D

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
	_add_version_tag()
	# 进入起始页先自动投一次，随后只有点击骰盘才重投。
	call_deferred("_initial_roll")

func _initial_roll() -> void:
	await get_tree().process_frame
	if is_inside_tree() and not _transitioning:
		_roll_showcase()

# ---------------- 背景 ----------------
# 背景改由 start.tscn 的 Bg（bg_lab_night）+ BgDim + Atmosphere 提供，与战斗/选卡同一套
# Night-Lab 语言；不再自绘霓虹竞技场色块。

func _add_version_tag() -> void:
	var tag := Label.new()
	tag.text = "NIGHT·LAB · v1.0"
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_theme_font_size_override("font_size", 14)
	tag.add_theme_color_override("font_color", Color(0.45, 0.55, 0.70))
	tag.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	tag.offset_left = -220.0
	tag.offset_top = -34.0
	tag.offset_right = -20.0
	tag.offset_bottom = -14.0
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(tag)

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

# 在 DiceRoll 的镜头/灯光下摆一个实验室仪器感骰盘：深色钢质圆台 + 青/钢两圈边。
# 骰子停姿高度由 DiceRoll 固定为 0.9，台面取 -0.25，刚好托住八面骰的最低点。
func _build_tray() -> void:
	var deck := MeshInstance3D.new()
	if _tray_cyl == null:
		_tray_cyl = CylinderMesh.new()
		_tray_cyl.top_radius = 4.62 * TRAY_SPREAD
		_tray_cyl.bottom_radius = 4.82 * TRAY_SPREAD
		_tray_cyl.height = 0.22
		_tray_cyl.radial_segments = 96
		_tray_cyl.rings = 1
	if _tray_mat == null:
		_tray_mat = StandardMaterial3D.new()
		_tray_mat.albedo_color = Color(0.07, 0.10, 0.16)
		_tray_mat.roughness = 0.35
		_tray_mat.metallic = 0.55
		_tray_mat.metallic_specular = 0.5
	deck.mesh = _tray_cyl
	deck.material_override = _tray_mat
	deck.position = Vector3(0, -0.36, 0)
	dice_roll.add_child(deck)
	_add_ring(4.55 * TRAY_SPREAD, 4.68 * TRAY_SPREAD, -0.235, Color(0.16, 0.42, 0.60))
	_add_ring(3.03 * TRAY_SPREAD, 3.11 * TRAY_SPREAD, -0.23, Color(0.30, 0.40, 0.55))
	# 台面边缘的刻度块，增强“骰盘”机械感：12 个实例共用同一网格/材质
	if _tick_mesh == null:
		_tick_mesh = BoxMesh.new()
		_tick_mesh.size = Vector3(0.16 * TRAY_SPREAD, 0.02, 0.42 * TRAY_SPREAD)
	if _tick_mat == null:
		_tick_mat = StandardMaterial3D.new()
		_tick_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_tick_mat.albedo_color = Color(0.30, 0.58, 0.85)
	for i in range(12):
		var ang := TAU * float(i) / 12.0
		var tick := MeshInstance3D.new()
		tick.mesh = _tick_mesh
		tick.material_override = _tick_mat
		tick.position = Vector3(cos(ang) * 4.18 * TRAY_SPREAD, -0.245, sin(ang) * 4.18 * TRAY_SPREAD)
		tick.rotation.y = -ang
		dice_roll.add_child(tick)

func _add_ring(inner: float, outer: float, y: float, col: Color) -> void:
	var ring := MeshInstance3D.new()
	var key := "%.3f/%.3f" % [inner, outer]
	if not _ring_meshes.has(key):
		var torus := TorusMesh.new()
		torus.inner_radius = inner
		torus.outer_radius = outer
		torus.rings = 96
		torus.ring_segments = 16
		_ring_meshes[key] = torus
	if not _ring_mats.has(col):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = col
		_ring_mats[col] = mat
	ring.mesh = _ring_meshes[key]
	ring.material_override = _ring_mats[col]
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
	# Night-Lab 排版：白色主标题 + 青色副标题，与选卡页品牌区同一语言
	title_label.add_theme_font_size_override("font_size", 44)
	title_label.add_theme_color_override("font_color", TEXT)
	title_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	title_label.add_theme_constant_override("shadow_offset_x", 2)
	title_label.add_theme_constant_override("shadow_offset_y", 2)
	subtitle_label.add_theme_font_size_override("font_size", 18)
	subtitle_label.add_theme_color_override("font_color", CYAN)
	mode_title.add_theme_font_size_override("font_size", 26)
	mode_title.add_theme_color_override("font_color", Color(0.90, 0.94, 1.0))
	right_info.add_theme_font_size_override("font_size", 16)
	right_info.add_theme_color_override("font_color", TEXT_DIM)
	badge_label.add_theme_font_size_override("font_size", 20)
	badge_label.add_theme_color_override("font_color", Color(0.62, 0.86, 0.96))
	legend_label.add_theme_font_size_override("font_size", 16)
	legend_label.add_theme_color_override("font_color", TEXT_DIM)
	hint_label.add_theme_font_size_override("font_size", 20)
	hint_label.add_theme_color_override("font_color", GOLD)
	hint_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	hint_label.add_theme_constant_override("shadow_offset_x", 1)
	hint_label.add_theme_constant_override("shadow_offset_y", 1)
	# 三个文字标签叠在 Click 覆盖层之上；必须让鼠标事件穿透，否则点在“点击骰盘投掷”
	# 或图例上时按钮收不到 pressed，表现为局部点不动。
	for lab in [badge_label, legend_label, hint_label]:
		(lab as Label).mouse_filter = Control.MOUSE_FILTER_IGNORE

func _build_cards() -> void:
	_setup_card(single_card, "1P", "单机游戏", "挑战 AI · 选择角色与曜彩骰", true)
	_setup_card(friend_card, "2P", "好友对决", "局域网 1v1 · 进入联机设置", false)
	# 骰盘边框：与战斗/选卡同一套 Night-Lab 玻璃（半透+亮边+软阴影）
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.043, 0.066, 0.118, 0.72)
	panel_style.border_color = Color(0.22, 0.36, 0.52, 0.95)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(16)
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	panel_style.shadow_size = 10
	panel_style.content_margin_left = 6.0
	panel_style.content_margin_right = 6.0
	panel_style.content_margin_top = 6.0
	panel_style.content_margin_bottom = 6.0
	($Margin/HBox/Left/Showcase/Panel as PanelContainer).add_theme_stylebox_override("panel", panel_style)

# primary=true 走琥珀主操作（同选卡「开始对局」），false 走青色描边玻璃（同「联机设置」）
func _setup_card(card: Button, badge: String, title: String, desc: String, primary: bool) -> void:
	card.text = ""
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var accent := GOLD if primary else CYAN
	for state in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		var bg: Color
		var border: Color
		if primary:
			bg = Color(0.24, 0.20, 0.10, 0.95)
			border = GOLD
			if state == "hover":
				bg = Color(0.30, 0.24, 0.12, 0.98)
			elif state == "pressed":
				bg = Color(0.19, 0.16, 0.08, 1.0)
		else:
			bg = Color(0.055, 0.082, 0.133, 0.85)
			border = Color(CYAN.r, CYAN.g, CYAN.b, 0.45)
			if state == "hover":
				bg = Color(0.075, 0.11, 0.17, 0.95)
				border = CYAN
			elif state == "pressed":
				bg = Color(0.04, 0.06, 0.10, 1.0)
				border = CYAN
		sb.bg_color = bg
		sb.border_color = border
		sb.set_border_width_all(1 if not primary else 2)
		sb.set_corner_radius_all(14)
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.30)
		sb.shadow_size = 8 if state != "hover" else 14
		card.add_theme_stylebox_override(state, sb)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	card.add_child(margin)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(h)
	# 徽章改为小方片（同选卡院系徽章语言），不再用超大号文字
	var chip := PanelContainer.new()
	chip.custom_minimum_size = Vector2(64, 64)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chip_sb := StyleBoxFlat.new()
	chip_sb.bg_color = Color(accent.r, accent.g, accent.b, 0.16)
	chip_sb.border_color = Color(accent.r, accent.g, accent.b, 0.55)
	chip_sb.set_border_width_all(1)
	chip_sb.set_corner_radius_all(12)
	chip.add_theme_stylebox_override("panel", chip_sb)
	h.add_child(chip)
	var badge_lbl := Label.new()
	badge_lbl.text = badge
	badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_lbl.add_theme_font_size_override("font_size", 26)
	badge_lbl.add_theme_color_override("font_color", accent)
	badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(badge_lbl)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 30)
	t.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0))
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	var d := Label.new()
	d.text = desc
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_font_size_override("font_size", 16)
	d.add_theme_color_override("font_color", TEXT_DIM)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(d)
	var arrow := Label.new()
	arrow.text = "›"
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arrow.add_theme_font_size_override("font_size", 36)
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
