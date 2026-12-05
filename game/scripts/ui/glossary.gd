class_name GlossaryPanel
extends PanelContainer

# 效果显示弹窗（原「关键词图鉴」）：18 条效果逐条列出（名称 + 定义，定义照录 DESIGN.md §3）
# 布局参照原作「效果解释」面板：纵向列表 + 滚动条，可滚动查看全部效果
# 打开方式：点击界面内任意效果词（RichTextLabel meta 链接）；打开后高亮并滚动到该效果，
# 行本身也可点击切换高亮；定义内的效果词仍可点击跳转

const GOLD := Color(1.0, 0.84, 0.42)
const NAME_NORMAL := Color(0.94, 0.95, 0.98)
const DESC_NORMAL := Color(0.84, 0.86, 0.92)
const BASE_SIZE := Vector2(1000, 820)
const EDGE_MARGIN := 24.0
# 通用弹窗边框贴图（与 battle.tscn 的 SB_frame、战绩页/曜彩弹窗/完整战报同一张）。
const FRAME_TEX := preload("res://assets/ui/panel_frame.png")

var _scroll: ScrollContainer
var _rows := {}    # 关键词 -> PanelContainer
var _names := {}   # 关键词 -> Label
var _built := false   # 关键词列表是否已构建（延迟到首次打开，构建约 36ms）
var _current: String = ""
var _scroll_seq := 0   # 连点多个效果时，旧滚动协程自动作废

static var _kw_sorted: Array = []
# (颜色, 原文) -> 已替换结果：选卡/战斗每次刷新都会调用，18 次全文替换是最常见的固定开销。
# 原文种类有限（关键词定义、角色/曜彩介绍、提示词、状态栏），超过上限整体清空即可。
static var _kw_cache: Dictionary = {}
const KW_CACHE_MAX := 512

static func kw_bbcode(text: String, color: Color = GOLD) -> String:
	# 关键词表不变，按长度降序只排一次（长词先替换，避免短词截断长词）
	# color 默认金色；骰下提示未选中时传浅色（仍是可点击链接，只是不抢眼）
	if _kw_sorted.is_empty():
		_kw_sorted = GameData.KEYWORDS.keys()
		_kw_sorted.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	var hex: String = color.to_html(false)
	# 颜色恒为 7 位 #RRGGBB，直接做前缀即可无歧义拼键（不要用 NUL 分隔，会触发解析告警）。
	var key: String = hex + text
	# 用 has() 判定命中：空文本的结果本身就是空串，用 != "" 会每次都重跑 18 次替换。
	if _kw_cache.has(key):
		return _kw_cache[key]
	var out := text
	for kw in _kw_sorted:
		out = out.replace(kw, "[url=%s][color=#%s]%s[/color][/url]" % [kw, hex, kw])
	if _kw_cache.size() >= KW_CACHE_MAX:
		_kw_cache.clear()
	_kw_cache[key] = out
	return out

func _ready() -> void:
	visible = false
	# 与战绩页/曜彩弹窗/完整战报共用同一张通用边框贴图（9-patch，四角与边框按原样绘制，
	# 中间纯色区域拉伸），效果显示不再用另一套灰紫样式。
	var sb := StyleBoxTexture.new()
	sb.texture = FRAME_TEX
	sb.texture_margin_left = 64.0
	sb.texture_margin_top = 44.0
	sb.texture_margin_right = 64.0
	sb.texture_margin_bottom = 44.0
	sb.content_margin_left = 72.0
	sb.content_margin_right = 72.0
	sb.content_margin_top = 50.0
	sb.content_margin_bottom = 54.0
	add_theme_stylebox_override("panel", sb)
	anchor_left = 0.5
	anchor_top = 0.5
	anchor_right = 0.5
	anchor_bottom = 0.5
	offset_left = -500.0
	offset_top = -410.0
	offset_right = 500.0
	offset_bottom = 410.0
	grow_horizontal = 2
	grow_vertical = 2
	get_viewport().size_changed.connect(func() -> void: _fit_to_viewport())
	_fit_to_viewport()

# 18 个关键词行 + RichTextLabel 构建约 36ms；延迟到第一次打开效果显示再做，
# 避免每次进入选卡页/战斗页都为它付一遍构建成本（首次打开会有一次约 36ms 构建）。
func _build_content() -> void:
	if _built:
		return
	_built = true
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	add_child(vbox)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	vbox.add_child(header)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(84, 0)
	header.add_child(spacer)
	var title := Label.new()
	title.text = "效果显示"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 32)
	header.add_child(title)
	var close := Button.new()
	close.text = "关闭"
	close.custom_minimum_size = Vector2(84, 0)
	close.add_theme_font_size_override("font_size", 22)
	close.pressed.connect(func() -> void: visible = false)
	ButtonStyles.update_cursor(close, true)
	header.add_child(close)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(_scroll)
	# 滚动条按原作样式：细亮条 + 透明轨道
	var vs: VScrollBar = _scroll.get_v_scroll_bar()
	vs.custom_minimum_size = Vector2(10, 0)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0, 0, 0, 0)
	track.content_margin_left = 3.0
	track.content_margin_right = 3.0
	vs.add_theme_stylebox_override("scroll", track)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var grab := StyleBoxFlat.new()
		grab.bg_color = Color(0.80, 0.83, 0.90, 0.75)
		grab.set_corner_radius_all(3)
		vs.add_theme_stylebox_override(state, grab)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 0)
	_scroll.add_child(list)
	var kws: Array = GameData.KEYWORDS.keys()
	for i in range(kws.size()):
		list.add_child(_make_row(kws[i]))
		if i < kws.size() - 1:
			var sep := HSeparator.new()
			var line := StyleBoxLine.new()
			line.color = Color(0.40, 0.43, 0.55, 0.6)
			line.thickness = 1
			sep.add_theme_stylebox_override("separator", line)
			list.add_child(sep)

# 窄窗口适配：基准 1000×820 居中，窗口更小时按边距收窄（项目基准 1080p 下尺寸不变）
func _fit_to_viewport(vp: Vector2 = Vector2.ZERO) -> void:
	if vp == Vector2.ZERO:
		vp = get_viewport_rect().size
	var w: float = minf(BASE_SIZE.x, maxf(vp.x - EDGE_MARGIN * 2.0, 240.0))
	var h: float = minf(BASE_SIZE.y, maxf(vp.y - EDGE_MARGIN * 2.0, 220.0))
	offset_left = -w * 0.5
	offset_right = w * 0.5
	offset_top = -h * 0.5
	offset_bottom = h * 0.5

func _make_row(kw: String) -> Control:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _row_style(false))
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_select(kw, false))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	row.add_child(box)
	var name_lbl := Label.new()
	name_lbl.text = kw
	name_lbl.add_theme_font_size_override("font_size", 27)
	name_lbl.add_theme_color_override("font_color", NAME_NORMAL)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(name_lbl)
	var desc := RichTextLabel.new()
	desc.bbcode_enabled = true
	desc.fit_content = true
	desc.scroll_active = false
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.text = kw_bbcode(GameData.KEYWORDS[kw])
	desc.add_theme_font_size_override("normal_font_size", 22)
	desc.add_theme_color_override("default_color", DESC_NORMAL)
	desc.mouse_filter = Control.MOUSE_FILTER_PASS   # 滚轮事件继续传给 ScrollContainer
	desc.meta_clicked.connect(func(meta: Variant) -> void: open(str(meta)))
	box.add_child(desc)
	_rows[kw] = row
	_names[kw] = name_lbl
	return row

var _row_styles := {}
var _row_lit := {}   # kw -> 上次高亮态：只重套发生变化的行，避免每次点击都刷 18 行主题覆盖

func _row_style(highlight: bool) -> StyleBoxFlat:
	var key := "on" if highlight else "off"
	if _row_styles.has(key):
		return _row_styles[key]
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.content_margin_left = 20.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	sb.set_corner_radius_all(8)
	if highlight:
		sb.bg_color = Color(1.0, 0.82, 0.32, 0.10)
		sb.border_color = GOLD
		sb.border_width_left = 4
	_row_styles[key] = sb
	return sb

func _select(kw: String, scroll_to: bool) -> void:
	_scroll_seq += 1
	_current = kw
	for k in _rows:
		var on: bool = (k == kw)
		if _row_lit.get(k, null) == on:
			continue
		_row_lit[k] = on
		(_rows[k] as PanelContainer).add_theme_stylebox_override("panel", _row_style(on))
		(_names[k] as Label).add_theme_color_override("font_color", GOLD if on else NAME_NORMAL)
	if scroll_to and _rows.has(kw):
		_scroll_to(kw, _scroll_seq)

# 打开时滚动到相关效果：等布局完成后交给官方 ScrollContainer.ensure_control_visible()
# （自动按可见区域滚动，底部行贴底完整显示；不再手写 scroll_vertical 与 clamped 残条）
func _scroll_to(kw: String, seq: int) -> void:
	var row: Control = _rows[kw]
	for i in range(6):
		if not is_inside_tree():
			return
		await get_tree().process_frame
		if not is_inside_tree() or not visible or seq != _scroll_seq:
			return
		_scroll.ensure_control_visible(row)

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		visible = false
		get_viewport().set_input_as_handled()

func open(kw: String = "") -> void:
	_build_content()
	visible = true
	var known: bool = _rows.has(kw)
	_select(kw if known else "", known)
	if not known:
		_scroll.scroll_vertical = 0
