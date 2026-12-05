class_name ButtonStyles
extends RefCounted

# 选卡页与战斗页共用的按钮样式：选中金边/推荐金字/禁用暗色；
# 主操作按钮（开始对局/确认选骰/使用曜彩/返回选卡）同样共用一份，避免两处样式漂移

const GOLD := Color(1.0, 0.85, 0.3)
const OFF_BORDER := Color(0.36, 0.38, 0.47)
const TEXT := Color(0.84, 0.86, 0.92)
const TEXT_SEL := Color(1.0, 1.0, 1.0)
const TEXT_DIS := Color(0.62, 0.65, 0.72)

var _primary_on: StyleBoxFlat
var _primary_hover: StyleBoxFlat
var _primary_off: StyleBoxFlat
var _styles := {}
# 按钮 instance id -> 上次套用的样式键。战斗页每次 refresh 都会调 apply_primary，
# 状态没变时重复 add_theme_*_override 会触发主题传播（实测约占 refresh 开销四成），
# 因此同一按钮同一状态只套一次。
var _applied := {}

func _init() -> void:
	for key in ["sel", "off", "dis"]:
		var bg := Color(0.22, 0.20, 0.29)
		var border := GOLD
		var width := 2
		if key == "off":
			bg = Color(0.14, 0.15, 0.19)
			border = OFF_BORDER
			width = 1
		elif key == "dis":
			bg = Color(0.13, 0.135, 0.17)
			border = Color(0.30, 0.32, 0.39)
			width = 1
		_styles[key + "_normal"] = _make(bg, border, width)
		_styles[key + "_hover"] = _make(bg.lightened(0.06), border, width)
		_styles[key + "_pressed"] = _make(bg.darkened(0.08), border, width)
		_styles[key + "_focus"] = _styles[key + "_normal"]
	_primary_on = _make(Color(0.24, 0.20, 0.10), GOLD, 2)
	_primary_hover = _make(Color(0.30, 0.24, 0.12), GOLD, 2)
	_primary_off = _make(Color(0.13, 0.14, 0.17), OFF_BORDER, 1)

func _make(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(10)
	# 软阴影把按钮从背景里托起来（gl_compatibility 没有屏幕纹理，用阴影近似层次）
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.32)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 2)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	return sb

# 可点击控件统一光标：当前可用=手型，禁用/不可交互=默认箭头。
# 禁用态的 Button 仍会响应 cursor_shape，因此必须在每次 enabled/disabled 变化后同步，
# 不能只在创建时设一次（例如防守阶段的重投按钮、未选够的确认按钮）。
static func update_cursor(c: Control, usable: bool) -> void:
	var shape := Control.CURSOR_POINTING_HAND if usable else Control.CURSOR_ARROW
	if c.mouse_default_cursor_shape != shape:
		c.mouse_default_cursor_shape = shape

# 主操作按钮：可用时金色描边 + 暖色底，不可用时暗色
func apply_primary(b: Button, enabled: bool) -> void:
	# 光标只看控件的实际 disabled：样式参数可能只是选用次级外观（如 LogClose），
	# 不代表按钮不可点；真正不可用的按钮由调用方设置 disabled。
	update_cursor(b, not b.disabled)
	var cache_key := "primary_on" if enabled else "primary_off"
	if _applied.get(b.get_instance_id(), "") == cache_key:
		return
	_applied[b.get_instance_id()] = cache_key
	b.add_theme_stylebox_override("normal", _primary_on if enabled else _primary_off)
	b.add_theme_stylebox_override("hover", _primary_hover if enabled else _primary_off)
	b.add_theme_stylebox_override("pressed", _primary_on if enabled else _primary_off)
	b.add_theme_stylebox_override("focus", _primary_on if enabled else _primary_off)
	b.add_theme_stylebox_override("disabled", _primary_off)
	var col: Color = GOLD if enabled else TEXT_DIS
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(key, col)

# 次级按钮：选中金色；推荐金色文字；普通浅灰；禁用暗灰
func apply(b: Button, selected: bool, disabled: bool = false, reco: bool = false) -> void:
	update_cursor(b, not b.disabled)
	var key := "dis" if disabled else ("sel" if selected else "off")
	var cache_key := key + ("_reco" if reco else "")
	if _applied.get(b.get_instance_id(), "") == cache_key:
		return
	_applied[b.get_instance_id()] = cache_key
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, _styles[key + "_" + state])
	var text_color: Color = TEXT_DIS
	if not disabled:
		if reco:
			text_color = GOLD
		elif selected:
			text_color = TEXT_SEL
		else:
			text_color = TEXT
	b.add_theme_color_override("font_color", text_color)
	b.add_theme_color_override("font_hover_color", text_color)
	b.add_theme_color_override("font_pressed_color", text_color)
	b.add_theme_color_override("font_disabled_color", TEXT_DIS)
