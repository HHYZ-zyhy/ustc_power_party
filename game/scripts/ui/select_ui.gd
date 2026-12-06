extends Control

# 选卡界面：1 角色 + 1 曜彩骰（化学与材料科学学院无曜彩骰）
# 初始不选中任何项；选中角色后自动选其推荐曜彩（Excel H 列，仍可手动改选）
# 上一局结束后返回时，从 GameStateData 恢复上次的角色/曜彩选择
# 深夜实验室视觉：角色卡/曜彩按钮在运行时按版式生成；联机/单机逻辑沿用当前版本。

const CYAN := Color(0.31, 0.89, 1.0)
const AMBER := Color(1.0, 0.706, 0.329)
const CARD_SIZE := Vector2(296, 234)
# 属性区高度固定，卡片加高只增加「已选」角标下方的留白，避免三条属性被拉开。
const CARD_STATS_HEIGHT := 122.0
const CARD_TAG_BOTTOM_PAD := 8.0
const CARD_ACCENTS := [
	Color(0.31, 0.89, 1.0), Color(0.54, 0.48, 1.0), Color(0.37, 0.78, 1.0),
	Color(0.48, 0.89, 0.77), Color(1.0, 0.71, 0.33), Color(0.77, 0.55, 1.0),
	Color(1.0, 0.42, 0.51), Color(0.27, 0.84, 0.63), Color(0.44, 0.66, 1.0),
	Color(1.0, 0.62, 0.39), Color(0.61, 0.89, 0.42), Color(0.88, 0.75, 0.38),
]

var _char_btns := {}
var _yc_btns := {}
var _sel_char: String = ""
var _sel_yc: String = ""
var _starting: bool = false
var _lan_btn: Button
var _net_bar: Label
var _net_bar_text: String = ""   # 联机状态行当前文本（未变不重设）
var _lan_dim: ColorRect
var _lan_panel: PanelContainer
var _lan_nick: LineEdit
var _lan_addr: LineEdit
var _lan_host_btn: Button
var _lan_join_btn: Button
var _lan_close_btn: Button
var _lan_disconnect_btn: Button
var _lan_status: Label
var _lan_host_hint: Label
var _lan_hint_scroll: ScrollContainer
var _lan_bound_session: LanSession
# 单机/联机共用同一个场景：只有从「好友对决」进入或已有联机会话时才显示联机入口/状态行。
var _lan_mode: bool = false
var _selection_locked: bool = false
var _countdown_layer: Control
var _countdown_label: Label
var _countdown_sub: Label
var _countdown_tick_timer: Timer
var _countdown_until_msec: int = 0
# 样式集按状态键缓存：角色卡/曜彩按钮每次刷新都新建 StyleBox 并重套主题覆盖，
# 实测一次角色切换约 37ms（明显卡顿）。同一状态只构建一次、只套一次。
var _style_sets := {}
var _style_applied := {}   # 按钮 instance id -> 上次套用的样式键
var _focus_empty: StyleBoxEmpty

@onready var chars_grid: GridContainer = %CharsGrid
@onready var ycs_grid: GridContainer = %YcsGrid
@onready var info_label: RichTextLabel = %InfoLabel
@onready var start_btn: Button = %StartBtn
@onready var gauntlet_btn: Button = %GauntletBtn
@onready var gauntlet_title: Label = %GauntletTitle
@onready var gauntlet_hint: Label = %GauntletHint
var glossary: GlossaryPanel

func _flat(bg: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	return sb

# 状态未变时不重套主题覆盖（每次 add_theme_*_override 都会触发主题传播）
func _style_skip(b: Button, key: String) -> bool:
	if _style_applied.get(b.get_instance_id(), "") == key:
		return true
	_style_applied[b.get_instance_id()] = key
	return false

func _empty_focus() -> StyleBoxEmpty:
	if _focus_empty == null:
		_focus_empty = StyleBoxEmpty.new()
	return _focus_empty

# 主操作按钮：琥珀底 + 暖色辉光；禁用时退为暗色
func _style_primary(b: Button, enabled: bool) -> void:
	ButtonStyles.update_cursor(b, enabled and not b.disabled)
	var key := "primary_on" if enabled else "primary_off"
	if _style_skip(b, key):
		return
	var s: Dictionary = _style_sets.get(key, {})
	if s.is_empty():
		var on := _flat(AMBER, AMBER, 1, 12)
		on.shadow_color = Color(AMBER.r, AMBER.g, AMBER.b, 0.30)
		on.shadow_size = 10
		var hover := _flat(AMBER.lightened(0.12), Color(1.0, 0.86, 0.55), 1, 12)
		hover.shadow_color = on.shadow_color
		hover.shadow_size = 10
		s = {"on": on, "hover": hover,
			"pressed": _flat(AMBER.darkened(0.14), AMBER, 1, 12),
			"off": _flat(Color(0.10, 0.11, 0.15), Color(0.21, 0.24, 0.31), 1, 12)}
		_style_sets[key] = s
	b.add_theme_stylebox_override("normal", s.on if enabled else s.off)
	b.add_theme_stylebox_override("hover", s.hover if enabled else s.off)
	b.add_theme_stylebox_override("pressed", s.pressed if enabled else s.off)
	b.add_theme_stylebox_override("disabled", s.off)
	b.add_theme_stylebox_override("focus", _empty_focus())
	var col: Color = Color(0.07, 0.06, 0.03) if enabled else ButtonStyles.TEXT_DIS
	b.add_theme_color_override("font_color", col)
	b.add_theme_color_override("font_hover_color", col)
	b.add_theme_color_override("font_pressed_color", col)
	b.add_theme_color_override("font_disabled_color", ButtonStyles.TEXT_DIS)

# 次级操作按钮：暗底 + 全息青描边
func _style_outline(b: Button) -> void:
	if _style_skip(b, "outline"):
		return
	var s: Dictionary = _style_sets.get("outline", {})
	if s.is_empty():
		s = {"normal": _flat(Color(0.055, 0.082, 0.133, 0.85), Color(CYAN.r, CYAN.g, CYAN.b, 0.45), 1, 10),
			"hover": _flat(Color(0.075, 0.11, 0.17, 0.95), CYAN, 1, 10),
			"pressed": _flat(Color(0.04, 0.06, 0.10, 1.0), CYAN, 1, 10),
			"off": _flat(Color(0.04, 0.055, 0.086), Color(0.16, 0.18, 0.24), 1, 10)}
		_style_sets["outline"] = s
	b.add_theme_stylebox_override("normal", s.normal)
	b.add_theme_stylebox_override("hover", s.hover)
	b.add_theme_stylebox_override("pressed", s.pressed)
	b.add_theme_stylebox_override("disabled", s.off)
	b.add_theme_stylebox_override("focus", _empty_focus())
	b.add_theme_color_override("font_color", Color(0.62, 0.86, 0.96))
	b.add_theme_color_override("font_hover_color", CYAN)
	b.add_theme_color_override("font_pressed_color", CYAN)
	b.add_theme_color_override("font_disabled_color", ButtonStyles.TEXT_DIS)

# 选中卡：青边 + 辉光，并显示右上角「已选」角标
func _apply_card_style(b: Button, selected: bool) -> void:
	var accent: Color = b.get_meta("accent", CYAN)
	var tag: Variant = b.get_meta("sel_tag", null)
	if tag is Control and is_instance_valid(tag):
		(tag as Control).visible = selected
	# 样式随院系色条与选中态变化，按两者组合缓存
	var key := "card_%s_%d" % [accent.to_html(), 1 if selected else 0]
	if _style_skip(b, key):
		return
	var s: Dictionary = _style_sets.get(key, {})
	if s.is_empty():
		var bg := Color(0.052, 0.078, 0.133, 0.90)
		var border := Color(0.10, 0.16, 0.26)
		var width := 1
		if selected:
			bg = Color(0.06, 0.10, 0.16, 0.96)
			border = CYAN
			width = 2
		var normal := _flat(bg, border, width, 12)
		var hover := _flat(bg.lightened(0.06), accent, 1, 12)
		if selected:
			normal.shadow_color = Color(CYAN.r, CYAN.g, CYAN.b, 0.30)
			normal.shadow_size = 10
			hover = _flat(bg.lightened(0.06), CYAN, 2, 12)
			hover.shadow_color = normal.shadow_color
			hover.shadow_size = 10
		s = {"normal": normal, "hover": hover,
			"pressed": _flat(bg.darkened(0.10), border, width, 12)}
		_style_sets[key] = s
	b.add_theme_stylebox_override("normal", s.normal)
	b.add_theme_stylebox_override("hover", s.hover)
	b.add_theme_stylebox_override("pressed", s.pressed)
	b.add_theme_stylebox_override("disabled", s.normal)
	b.add_theme_stylebox_override("focus", _empty_focus())

# 角色卡：左侧院系色条 + 徽章 + 名称 + 生命值/攻击等级/防御等级三条属性
func _make_char_card(id: String, cfg: Dictionary, accent: Color) -> Button:
	var b := Button.new()
	b.text = ""
	b.custom_minimum_size = CARD_SIZE
	b.set_meta("accent", accent)
	b.pressed.connect(_on_char.bind(id))

	var bar := ColorRect.new()
	bar.color = accent
	bar.position = Vector2(0, 12)
	bar.size = Vector2(6, CARD_SIZE.y - 24)
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(bar)

	var badge := Panel.new()
	badge.position = Vector2(22, 22)
	badge.size = Vector2(54, 54)
	badge.mouse_filter = MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel",
		_flat(Color(accent.r, accent.g, accent.b, 0.16), Color(accent.r, accent.g, accent.b, 0.55), 1, 27))
	b.add_child(badge)

	var glyph := Label.new()
	glyph.text = str(cfg.name).substr(0, 1)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	glyph.add_theme_font_size_override("font_size", 30)
	glyph.add_theme_color_override("font_color", accent)
	glyph.mouse_filter = MOUSE_FILTER_IGNORE
	glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	badge.add_child(glyph)

	var name_lab := Label.new()
	name_lab.text = str(cfg.name)
	name_lab.position = Vector2(86, 22)
	name_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# 长院系名在 184px 名称区内降一档字号单行显示，避免自动换行后压住卡片底部的
	# 「已选」角标，或按整行文字宽度撑出卡片右缘。
	var name_fs: int = 16 if str(cfg.name).length() > 8 else 20
	name_lab.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_lab.clip_text = true
	name_lab.add_theme_font_size_override("font_size", name_fs)
	name_lab.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	name_lab.mouse_filter = MOUSE_FILTER_IGNORE
	name_lab.size = Vector2(CARD_SIZE.x - 112, 60)
	b.add_child(name_lab)

	var stats := VBoxContainer.new()
	stats.name = "Stats"
	stats.position = Vector2(26, 88)
	stats.size = Vector2(CARD_SIZE.x - 52, CARD_STATS_HEIGHT)
	stats.add_theme_constant_override("separation", 2)
	stats.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(stats)
	_add_stat_row(stats, "生命值", str(cfg.hp), Color(1.0, 0.42, 0.51), clampf(float(cfg.hp) / 36.0, 0.0, 1.0))
	# 少年班 atk=0 表示自由选骰（任意 ≥1 颗）；界面按“满格”呈现特殊规则。
	var atk_frac: float = 1.0 if int(cfg.atk) == 0 else clampf(float(cfg.atk) / 8.0, 0.0, 1.0)
	_add_stat_row(stats, "攻击等级", _atk_text(cfg), AMBER, atk_frac)
	_add_stat_row(stats, "防御等级", str(cfg.def), Color(0.37, 0.784, 1.0), clampf(float(cfg.def) / 6.0, 0.0, 1.0))

	var tag_sb := _flat(Color(CYAN.r, CYAN.g, CYAN.b, 0.16), CYAN, 1, 6)
	tag_sb.content_margin_left = 10.0
	tag_sb.content_margin_right = 10.0
	tag_sb.content_margin_top = 2.0
	tag_sb.content_margin_bottom = 2.0
	var tag := PanelContainer.new()
	tag.add_theme_stylebox_override("panel", tag_sb)
	tag.anchor_left = 1.0
	tag.anchor_right = 1.0
	tag.offset_left = -82.0
	tag.offset_right = -16.0
	# 角标贴卡片底边、放在三条属性条下方，避开长院系名（原先右上角会压住名称右端）。
	# 卡片加高后角标不贴死底边，下方留 8px 呼吸空间。
	tag.offset_top = CARD_SIZE.y - 22.0 - CARD_TAG_BOTTOM_PAD
	tag.offset_bottom = CARD_SIZE.y - CARD_TAG_BOTTOM_PAD
	tag.mouse_filter = MOUSE_FILTER_IGNORE
	var tag_lab := Label.new()
	tag_lab.text = "已选"
	tag_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag_lab.add_theme_font_size_override("font_size", 13)
	tag_lab.add_theme_color_override("font_color", CYAN)
	tag_lab.mouse_filter = MOUSE_FILTER_IGNORE
	tag.add_child(tag_lab)
	b.add_child(tag)
	b.set_meta("sel_tag", tag)

	_apply_card_style(b, false)
	return b

func _add_stat_row(parent: VBoxContainer, caption: String, value: String, color: Color, frac: float) -> void:
	# 数据/界面共用同一条进度条：这里统一夹取比例，避免未来数值改动后
	# 出现负宽或越出卡片右缘的半条。
	frac = clampf(frac, 0.0, 1.0)
	var row := VBoxContainer.new()
	row.set_meta("stat_caption", caption)
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	var line := HBoxContainer.new()
	line.mouse_filter = MOUSE_FILTER_IGNORE
	var cap := Label.new()
	cap.text = caption
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap.add_theme_font_size_override("font_size", 16)
	cap.add_theme_color_override("font_color", Color(0.62, 0.68, 0.79))
	cap.mouse_filter = MOUSE_FILTER_IGNORE
	var val := Label.new()
	val.text = value
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.add_theme_font_size_override("font_size", 22)
	val.add_theme_color_override("font_color", color)
	val.mouse_filter = MOUSE_FILTER_IGNORE
	line.add_child(cap)
	line.add_child(val)
	row.add_child(line)
	var track := Control.new()
	track.custom_minimum_size = Vector2(0, 4)
	track.mouse_filter = MOUSE_FILTER_IGNORE
	var track_bg := ColorRect.new()
	track_bg.color = Color(1.0, 1.0, 1.0, 0.08)
	track_bg.mouse_filter = MOUSE_FILTER_IGNORE
	track_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	track.add_child(track_bg)
	var fill := ColorRect.new()
	fill.color = color
	fill.mouse_filter = MOUSE_FILTER_IGNORE
	fill.anchor_right = frac
	fill.anchor_bottom = 1.0
	fill.set_meta("stat_frac", frac)
	track.add_child(fill)
	row.add_child(track)
	parent.add_child(row)

# 曜彩骰按钮：选中琥珀描边发光；推荐项琥珀字；禁用变暗
func _apply_dice_style(b: Button, selected: bool, disabled: bool, reco: bool) -> void:
	var key := "dice_%d%d%d" % [1 if selected else 0, 1 if disabled else 0, 1 if reco else 0]
	if _style_skip(b, key):
		return
	var s: Dictionary = _style_sets.get(key, {})
	if s.is_empty():
		var bg := Color(0.055, 0.082, 0.133)
		var border := Color(0.10, 0.16, 0.26)
		var width := 1
		var text: Color = Color(0.80, 0.84, 0.90)
		if disabled:
			bg = Color(0.042, 0.055, 0.086)
			border = Color(0.08, 0.11, 0.17)
			text = ButtonStyles.TEXT_DIS
		elif selected:
			bg = Color(0.16, 0.12, 0.05)
			border = AMBER
			width = 2
			text = AMBER
		elif reco:
			text = AMBER
		var normal := _flat(bg, border, width, 10)
		if selected:
			normal.shadow_color = Color(AMBER.r, AMBER.g, AMBER.b, 0.26)
			normal.shadow_size = 8
		var hover := _flat(bg.lightened(0.07), border, width, 10)
		if not disabled and not selected:
			hover = _flat(bg.lightened(0.07), Color(CYAN.r, CYAN.g, CYAN.b, 0.55), 1, 10)
		s = {"normal": normal, "hover": hover,
			"pressed": _flat(bg.darkened(0.08), border, width, 10), "text": text}
		_style_sets[key] = s
	b.add_theme_stylebox_override("normal", s.normal)
	b.add_theme_stylebox_override("hover", s.hover)
	b.add_theme_stylebox_override("pressed", s.pressed)
	b.add_theme_stylebox_override("disabled", s.normal)
	b.add_theme_stylebox_override("focus", _empty_focus())
	b.add_theme_color_override("font_color", s.text)
	b.add_theme_color_override("font_hover_color", s.text)
	b.add_theme_color_override("font_pressed_color", s.text)
	b.add_theme_color_override("font_disabled_color", ButtonStyles.TEXT_DIS)

func _pool_text(cfg: Dictionary) -> String:
	var parts: Array = []
	for sides in Die.CHAIN:
		var n: int = int(cfg.pool.get(sides, 0))
		if n <= 0:
			continue
		# SIDES_TEXT 与 Die.CHAIN 同步维护；缺键时回退「N面」，避免新增骰型时选卡页裸下标崩溃
		var side_txt: String = str(GameData.SIDES_TEXT.get(sides, "%d面" % sides))
		parts.append("%s骰×%d" % [side_txt, n])
	return "骰池：%s" % "、".join(parts)

func _atk_text(cfg: Dictionary) -> String:
	return "?" if int(cfg.atk) == 0 else str(cfg.atk)

func _ready() -> void:
	# 彩蛋标记只应由战绩页「AI自动对战」消费；任何正常进入选卡都清掉，避免残留标记
	# 让下一局普通对战误进 AI 表演赛。
	GameStateData.exhibition_active = false
	# 起始页「好友对决」只置一次性标记；已有会话（再来一局回选卡）也按联机模式处理。
	var prompt_lan := GameStateData.lan_prompt
	GameStateData.lan_prompt = false
	_lan_mode = prompt_lan
	var existing: LanSession = LanSession.current
	if existing != null and is_instance_valid(existing) and existing.role != "":
		_lan_mode = true
	var card_i := 0
	for id in GameData.CHARACTERS.keys():
		var cfg: Dictionary = GameData.CHARACTERS[id]
		var accent: Color = CARD_ACCENTS[card_i % CARD_ACCENTS.size()]
		card_i += 1
		var b := _make_char_card(id, cfg, accent)
		chars_grid.add_child(b)
		_char_btns[id] = b
	for yc_name in GameData.YAOCAI.keys():
		var b := Button.new()
		b.text = "◇ %s" % yc_name
		# 11 个曜彩按 3 列排 4 行；44px 行高 + 6px 行距 = 194px，
		# 落在 210px 滚动区内，最后一枚不需要滚动才能看到；省下的高度给出战信息。
		b.custom_minimum_size = Vector2(0, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(_on_yc.bind(yc_name))
		_apply_dice_style(b, false, true, false)
		ycs_grid.add_child(b)
		_yc_btns[yc_name] = b
	start_btn.pressed.connect(_on_start)
	_style_primary(start_btn, false)
	gauntlet_btn.pressed.connect(_on_gauntlet)
	_style_outline(gauntlet_btn)
	gauntlet_btn.tooltip_text = "依次挑战其余 %d 个学院 AI；每场重置满血，输任意一场即挑战失败" % maxi(0, GameData.CHARACTERS.size() - 1)
	gauntlet_hint.text = "高难挑战 · 一命连战其余 %d 个学院 AI（输一场即失败）" % maxi(0, GameData.CHARACTERS.size() - 1)
	var back_btn := get_node_or_null("%BackBtn") as Button
	if back_btn != null:
		back_btn.pressed.connect(_on_back)
		ButtonStyles.update_cursor(back_btn, true)
	glossary = GlossaryPanel.new()
	add_child(glossary)
	info_label.meta_clicked.connect(func(meta: Variant) -> void: glossary.open(str(meta)))
	_build_lan_ui()
	_build_countdown_ui()
	_start_bg_drift()
	# 从上一局返回时恢复上次选择；首次启动 GameStateData 为空，保持未选中角色/曜彩
	if GameStateData.char_id != "" and GameData.CHARACTERS.has(GameStateData.char_id):
		_sel_char = GameStateData.char_id
		var cfg: Dictionary = GameData.CHARACTERS[_sel_char]
		_sel_yc = GameStateData.yc_name
		if cfg.yc == 0:
			_sel_yc = ""
		elif not GameData.YAOCAI.has(_sel_yc):
			_sel_yc = str(cfg.yc_reco)
	_refresh_chars()
	_refresh_yc()
	_update_info()
	var s: LanSession = LanSession.current
	if s != null and is_instance_valid(s) and s.role != "":
		_bind_lan_session(s)
		# 断线/结束信号可能在选卡场景加载前已经发出；_ready 绑定时补查一次，
		# 否则会绑定一个已结束的会话，界面停在“联机中”且无法重新建房。
		if s.has_ended():
			_drop_lan_session()
			_update_lan_controls()
		else:
			s.enter_lobby()
			_update_lan_controls()
			_sync_local_selection()
	elif s != null and is_instance_valid(s):
		# 只残留 role=="" 的空会话（例如战斗阶段连接失败后回到选卡）：直接摘除，
		# 避免空节点继续占着 /root。
		_drop_lan_session()
	# 起始页「好友对决」只置一个一次性标记；这里统一打开同一套联机设置浮层。
	if prompt_lan:
		_open_lan_panel()

# 静态底图极缓慢的呼吸推拉（28s 一循环、幅度 5%）：让选卡页背景也有深度与生命感；
# 只缩放 Bg 自身（cover 铺满，放大不会露边），不影响任何布局/输入；无头跳过。
func _start_bg_drift() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var bg := get_node_or_null("Bg") as Control
	if bg == null:
		return
	bg.pivot_offset = bg.size * 0.5
	bg.resized.connect(func() -> void: bg.pivot_offset = bg.size * 0.5)
	var tw := create_tween().set_loops()
	tw.tween_property(bg, "scale", Vector2(1.05, 1.05), 14.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(bg, "scale", Vector2(1.0, 1.0), 14.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _refresh_chars() -> void:
	for k in _char_btns:
		var b: Button = _char_btns[k]
		_apply_card_style(b, _sel_char != "" and k == _sel_char)
		b.disabled = _selection_locked
		ButtonStyles.update_cursor(b, not b.disabled)
	var pick := get_node_or_null("%PickCount") as Label
	if pick != null:
		pick.text = "共 %d 位 · 已选 %d" % [GameData.CHARACTERS.size(), 0 if _sel_char == "" else 1]

func _on_char(id: String) -> void:
	if _starting or _selection_locked:
		return
	if id == _sel_char:
		return   # 重复点击已选角色不重置手动改选的曜彩
	if not GameData.CHARACTERS.has(id):
		return
	_sel_char = id
	var cfg: Dictionary = GameData.CHARACTERS[id]
	# 用户要求：选中角色即自动选其推荐曜彩（化学无曜彩则为空；之后仍可手动改选）
	_sel_yc = "" if cfg.yc == 0 else str(cfg.yc_reco)
	_refresh_chars()
	_refresh_yc()
	_update_info()
	_sync_local_selection()

func _on_yc(yc_name: String) -> void:
	if _starting or _selection_locked:
		return
	if _sel_char == "" or not GameData.CHARACTERS.has(_sel_char):
		return
	if int(GameData.CHARACTERS[_sel_char].yc) == 0:
		return
	if not GameData.YAOCAI.has(yc_name):
		return
	_sel_yc = yc_name
	_refresh_yc()
	_update_info()
	_sync_local_selection()

func _refresh_yc() -> void:
	var cfg: Dictionary = GameData.CHARACTERS.get(_sel_char, {})
	var no_char: bool = cfg.is_empty()
	var disabled: bool = no_char or int(cfg.yc) == 0
	var reco: String = "" if no_char else str(cfg.yc_reco)
	for k in _yc_btns:
		var b: Button = _yc_btns[k]
		var off := disabled or _selection_locked
		b.disabled = off
		b.text = ("★ %s" % k) if (not no_char and k == reco) else ("◇ %s" % k)
		b.tooltip_text = ("本角色推荐曜彩骰（Excel H 列推荐，不强制）" if (not no_char and k == reco) else "")
		var selected: bool = not no_char and _sel_yc != "" and k == _sel_yc
		_apply_dice_style(b, selected, off, not no_char and k == reco)
		ButtonStyles.update_cursor(b, not b.disabled)

# Excel H 列推荐（gamedata.yc_reco）：仅展示给玩家参考，不强制。
# 标签用弱色，名字用纯白，避免彩色名字在深色面板上发灰看不清。
func _reco_line(cfg: Dictionary) -> String:
	if cfg.yc_reco == "":
		return "[color=#7C879B]推荐曜彩骰：无（本院系无曜彩骰）[/color]"
	return "[color=#7C879B]推荐曜彩骰：[/color][color=#FFFFFF]★%s[/color][color=#7C879B]（不强制）[/color]" % cfg.yc_reco

func _can_start() -> bool:
	if _sel_char == "" or not GameData.CHARACTERS.has(_sel_char):
		return false
	var cfg: Dictionary = GameData.CHARACTERS[_sel_char]
	if int(cfg.yc) == 0:
		return true
	return _sel_yc != "" and GameData.YAOCAI.has(_sel_yc)

func _update_info() -> void:
	start_btn.disabled = not _can_start()
	_style_primary(start_btn, not start_btn.disabled)
	if _sel_char == "" or not GameData.CHARACTERS.has(_sel_char):
		info_label.text = (GlossaryPanel.kw_bbcode("请选择角色。\n选中角色后会自动选择该角色的推荐曜彩骰，可再手动更改。"))
		_update_lan_controls()
		return
	var cfg: Dictionary = GameData.CHARACTERS[_sel_char]
	# 「已选」单独占一行；角色名/曜彩名用纯白，其余标签保持弱色，避免深色面板上发灰。
	var head := "[color=#7C879B]已选[/color]\n[color=#FFFFFF]%s[/color]\n[color=#C7D2E3]%s[/color]\n[color=#7C879B]角色被动[/color] [color=#B9C5D9]%s[/color]\n%s" % [
		cfg.name, _pool_text(cfg), cfg.intro, _reco_line(cfg)]
	if _sel_yc == "" or not GameData.YAOCAI.has(_sel_yc):
		# 无曜彩角色：上一条推荐行已说明「本院系无曜彩骰」，不再重复占一行。
		info_label.text = GlossaryPanel.kw_bbcode(head)
	else:
		info_label.text = (GlossaryPanel.kw_bbcode(head + "\n[color=#7C879B]曜彩骰：[/color][color=#FFFFFF]%s[/color][color=#7C879B]（%d 次/局）[/color]\n[color=#7C879B]曜彩效果[/color] [color=#B8C4D8]%s[/color]" % [
			_sel_yc, cfg.yc, GameData.YAOCAI[_sel_yc].intro]))
	_update_lan_controls()

func _build_lan_ui() -> void:
	var box: VBoxContainer = start_btn.get_parent()
	_net_bar = Label.new()
	_net_bar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_net_bar.add_theme_font_size_override("font_size", 21)
	_net_bar.add_theme_color_override("font_color", AMBER)
	# 右侧面板只有约 522px 内容宽；16 字符昵称 + 双人状态必须换行，
	# 否则 Label 最小宽度会把新选卡面板顶宽/越界。
	_net_bar.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# 极端宽字符（如 emoji 昵称）最多占三行；再多就省略，避免把右侧面板撑高。
	_net_bar.max_lines_visible = 3
	_net_bar.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_net_bar.visible = true
	box.add_child(_net_bar)
	box.move_child(_net_bar, start_btn.get_index())

	_lan_btn = Button.new()
	_lan_btn.text = "局域网联机"
	_lan_btn.custom_minimum_size = Vector2(0, 52)
	_lan_btn.add_theme_font_size_override("font_size", 24)
	_lan_btn.tooltip_text = "同一局域网内两人对战"
	_lan_btn.pressed.connect(_open_lan_panel)
	_style_outline(_lan_btn)
	ButtonStyles.update_cursor(_lan_btn, true)
	box.add_child(_lan_btn)

	_lan_dim = ColorRect.new()
	_lan_dim.color = Color(0.0, 0.0, 0.0, 0.66)
	_lan_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lan_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_lan_dim.visible = false
	add_child(_lan_dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lan_dim.add_child(center)
	_lan_panel = PanelContainer.new()
	_lan_panel.custom_minimum_size = Vector2(640, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.043, 0.067, 0.114, 0.98)
	sb.border_color = Color(0.20, 0.55, 0.70, 0.8)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 28.0
	sb.content_margin_right = 28.0
	sb.content_margin_top = 22.0
	sb.content_margin_bottom = 22.0
	_lan_panel.add_theme_stylebox_override("panel", sb)
	center.add_child(_lan_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_lan_panel.add_child(v)
	var title := Label.new()
	title.text = "局域网联机"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.93, 0.96, 1.0))
	v.add_child(title)

	_lan_nick = LineEdit.new()
	_lan_nick.placeholder_text = "昵称（1–16 字符）"
	_lan_nick.max_length = LanProtocol.NICK_MAX
	_lan_nick.text = LanProtocol.DEFAULT_NICK
	_lan_addr = LineEdit.new()
	_lan_addr.placeholder_text = "例如 192.168.1.10 或 [::1]"
	_lan_addr.max_length = 96
	for e in [_lan_nick, _lan_addr]:
		e.add_theme_stylebox_override("normal", _flat(Color(0.04, 0.06, 0.10), Color(0.16, 0.22, 0.32), 1, 8))
		e.add_theme_stylebox_override("focus", _flat(Color(0.05, 0.08, 0.12), CYAN, 1, 8))
		e.add_theme_color_override("font_color", Color(0.85, 0.90, 0.97))
		e.add_theme_color_override("font_placeholder_color", Color(0.40, 0.47, 0.58))
	v.add_child(_make_lan_row("昵称", _lan_nick))
	v.add_child(_make_lan_row("主机地址", _lan_addr))

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	_lan_host_btn = Button.new()
	_lan_host_btn.text = "作为主机"
	_lan_host_btn.custom_minimum_size = Vector2(0, 44)
	_lan_host_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lan_host_btn.pressed.connect(_on_lan_host)
	_style_primary(_lan_host_btn, true)
	_lan_join_btn = Button.new()
	_lan_join_btn.text = "加入主机"
	_lan_join_btn.custom_minimum_size = Vector2(0, 44)
	_lan_join_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lan_join_btn.pressed.connect(_on_lan_join)
	_style_outline(_lan_join_btn)
	_lan_close_btn = Button.new()
	_lan_close_btn.text = "关闭"
	_lan_close_btn.custom_minimum_size = Vector2(100, 44)
	_lan_close_btn.pressed.connect(_close_lan_panel)
	_style_outline(_lan_close_btn)
	_lan_disconnect_btn = Button.new()
	_lan_disconnect_btn.text = "断开联机"
	_lan_disconnect_btn.custom_minimum_size = Vector2(120, 44)
	_lan_disconnect_btn.visible = false
	_lan_disconnect_btn.pressed.connect(_on_lan_disconnect)
	_style_outline(_lan_disconnect_btn)
	ButtonStyles.update_cursor(_lan_host_btn, true)
	ButtonStyles.update_cursor(_lan_join_btn, true)
	ButtonStyles.update_cursor(_lan_close_btn, true)
	ButtonStyles.update_cursor(_lan_disconnect_btn, true)
	h.add_child(_lan_host_btn)
	h.add_child(_lan_join_btn)
	h.add_child(_lan_close_btn)
	h.add_child(_lan_disconnect_btn)
	v.add_child(h)

	_lan_status = Label.new()
	_lan_status.text = "未连接"
	_lan_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lan_status.custom_minimum_size = Vector2(0, 48)
	v.add_child(_lan_status)
	# 多网卡机器可能同时有 8+ 个 IPv4/IPv6 地址；固定高度滚动，避免把 640px
	# 的联机浮层撑到超过 1080p 屏幕（720p 下更明显）。
	_lan_hint_scroll = ScrollContainer.new()
	_lan_hint_scroll.custom_minimum_size = Vector2(0, 320)
	_lan_hint_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_lan_hint_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_lan_hint_scroll.visible = false
	v.add_child(_lan_hint_scroll)
	_lan_host_hint = Label.new()
	_lan_host_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lan_host_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lan_host_hint.add_theme_color_override("font_color", Color(0.72, 0.75, 0.82))
	_lan_hint_scroll.add_child(_lan_host_hint)

# 双方都准备后的 3 秒同步倒计时：覆盖在选卡页中央，不拦截鼠标。
func _build_countdown_ui() -> void:
	_countdown_layer = Control.new()
	_countdown_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_countdown_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_countdown_layer.visible = false
	add_child(_countdown_layer)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_countdown_layer.add_child(center)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.022, 0.043, 0.086, 0.90)
	sb.border_color = Color(AMBER.r, AMBER.g, AMBER.b, 0.75)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 64.0
	sb.content_margin_right = 64.0
	sb.content_margin_top = 18.0
	sb.content_margin_bottom = 20.0
	panel.add_theme_stylebox_override("panel", sb)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(v)
	_countdown_label = Label.new()
	_countdown_label.text = "3"
	_countdown_label.custom_minimum_size = Vector2(220, 110)
	_countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_countdown_label.add_theme_font_size_override("font_size", 84)
	_countdown_label.add_theme_color_override("font_color", AMBER)
	_countdown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_countdown_label)
	_countdown_sub = Label.new()
	_countdown_sub.text = "双方已准备，倒计时结束后进入对局"
	_countdown_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown_sub.add_theme_font_size_override("font_size", 20)
	_countdown_sub.add_theme_color_override("font_color", Color(0.74, 0.82, 0.95))
	_countdown_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_countdown_sub)
	_countdown_tick_timer = Timer.new()
	_countdown_tick_timer.wait_time = 0.1
	_countdown_tick_timer.ignore_time_scale = true
	_countdown_tick_timer.timeout.connect(_on_countdown_tick)
	add_child(_countdown_tick_timer)

func _on_lan_countdown_started(seconds: float) -> void:
	_close_lan_panel()
	_countdown_until_msec = Time.get_ticks_msec() + int(round(seconds * 1000.0))
	if _countdown_layer != null:
		_countdown_layer.visible = true
	_update_countdown_text()
	if _countdown_tick_timer != null:
		_countdown_tick_timer.start()
	_update_lan_controls()

func _on_lan_countdown_cancelled() -> void:
	_stop_countdown_ui()
	_update_lan_controls()

func _on_countdown_tick() -> void:
	_update_countdown_text()
	if _countdown_until_msec - Time.get_ticks_msec() <= 0 and _countdown_tick_timer != null:
		_countdown_tick_timer.stop()

func _update_countdown_text() -> void:
	if _countdown_label == null:
		return
	var remaining: int = _countdown_until_msec - Time.get_ticks_msec()
	if remaining > 0:
		_countdown_label.text = str(int(ceil(float(remaining) / 1000.0)))
		_countdown_sub.text = "双方已准备，倒计时结束后进入对局"
	else:
		_countdown_label.text = "开始！"
		_countdown_sub.text = "正在进入对局…"

func _stop_countdown_ui() -> void:
	if _countdown_tick_timer != null:
		_countdown_tick_timer.stop()
	if _countdown_layer != null:
		_countdown_layer.visible = false
	_countdown_until_msec = 0

func _make_lan_row(text: String, edit: LineEdit) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var lab := Label.new()
	lab.text = text
	lab.custom_minimum_size = Vector2(90, 0)
	row.add_child(lab)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(edit)
	return row

func _open_lan_panel() -> void:
	var s: LanSession = LanSession.current
	if s != null and is_instance_valid(s) and s.role != "":
		_lan_status.text = s.status_text()
		# 重新打开浮层时恢复主机地址提示；否则关闭面板后客人就看不到可输入的 IP。
		_lan_host_hint.text = LanUi.host_addresses_text() if s.is_host() else ""
		_lan_hint_scroll.visible = _lan_host_hint.text != ""
	else:
		_lan_status.text = "输入昵称；作为主机等待客机，或填写主机地址加入。"
		_lan_host_hint.text = ""
		_lan_hint_scroll.visible = false
		_lan_nick.text = LanProtocol.DEFAULT_NICK if _lan_nick.text.strip_edges() == "" else _lan_nick.text
		_lan_addr.text = "127.0.0.1" if _lan_addr.text.strip_edges() == "" else _lan_addr.text
	_lan_dim.visible = true
	_lan_nick.grab_focus()

func _close_lan_panel() -> void:
	_lan_dim.visible = false

func _on_lan_disconnect() -> void:
	# START 已经发出、场景切换正在排队时不能再断开会话：否则战斗场景加载后
	# LanSession.current 为空，会被 battle_ui 当成单机 PVE 开局。
	if _starting:
		return
	_drop_lan_session()
	if _lan_status != null:
		_lan_status.text = "已断开联机"
	_update_lan_controls()

# 失败/结束后统一丢弃当前会话，避免空的 LanSession 继续挂在 /root，或旧主机的
# 地址提示残留在已关闭的浮层里。调用方负责设置最终状态文案。
func _drop_lan_session() -> void:
	_stop_countdown_ui()
	var s: LanSession = LanSession.current
	if s != null and is_instance_valid(s):
		s.close_session()
	_lan_bound_session = null
	if _lan_host_hint != null:
		_lan_host_hint.text = ""
	if _lan_hint_scroll != null:
		_lan_hint_scroll.visible = false

func _ensure_lan_session() -> LanSession:
	var s: LanSession = LanSession.current
	if s != null and is_instance_valid(s):
		if s.role != "" and not s.finished and not s.has_ended():
			_lan_status.text = "已有联机会话；请先断开或等待它结束。"
			return null
		# 已完成但对端仍在线的 session 可能正处于“再来一局”回选卡阶段；
		# 不能因为 finished=true 就把它关掉，否则会把对手踢下线。
		if s.role != "" and not s.has_ended() and s.is_peer_connected():
			_lan_status.text = "当前联机尚未断开；请先点「断开联机」再重新建房/加入。"
			return null
		# 连接已断/会话已结束：允许从选卡页重新建立会话，不要被旧 session 卡住。
		s.close_session()
		_lan_bound_session = null
	s = LanSession.ensure_current(get_tree())
	_bind_lan_session(s)
	return s

func _on_lan_host() -> void:
	if _starting:
		return
	var s := _ensure_lan_session()
	if s == null:
		return
	var err := s.host_game(_lan_nick.text)
	if err != "":
		_lan_status.text = err
		_drop_lan_session()
		_update_lan_controls()
		return
	_lan_mode = true
	_update_lan_controls()
	_lan_status.text = s.status_text()
	_lan_host_hint.text = LanUi.host_addresses_text()
	_lan_hint_scroll.visible = true

func _on_lan_join() -> void:
	if _starting:
		return
	var s := _ensure_lan_session()
	if s == null:
		return
	var err := s.join_game(_lan_nick.text, _lan_addr.text)
	if err != "":
		_lan_status.text = err
		_drop_lan_session()
		_update_lan_controls()
		return
	_lan_mode = true
	_update_lan_controls()
	_lan_status.text = s.status_text()
	_lan_host_hint.text = ""
	_lan_hint_scroll.visible = false

func _bind_lan_session(s: LanSession) -> void:
	if _lan_bound_session == s:
		return
	_lan_bound_session = s
	s.status_changed.connect(_on_lan_status)
	s.peer_ready.connect(_on_lan_peer_ready)
	s.lobby_changed.connect(_on_lan_lobby_changed)
	s.game_start.connect(_on_lan_game_start)
	s.session_ended.connect(_on_lan_session_ended)
	s.connection_failed.connect(_on_lan_connection_failed)
	s.countdown_started.connect(_on_lan_countdown_started)
	s.countdown_cancelled.connect(_on_lan_countdown_cancelled)

func _on_lan_status(text: String) -> void:
	if _lan_status != null:
		_lan_status.text = text
	_update_lan_controls()

func _on_lan_peer_ready() -> void:
	_lan_mode = true
	_close_lan_panel()
	var s: LanSession = LanSession.current
	if s != null and is_instance_valid(s):
		s.enter_lobby()
	_sync_local_selection()
	_update_lan_controls()

func _on_lan_lobby_changed() -> void:
	_update_lan_controls()

func _on_lan_game_start(payload: Dictionary) -> void:
	_stop_countdown_ui()
	_starting = true
	var s: LanSession = LanSession.current
	if s == null or not is_instance_valid(s):
		_starting = false
		return
	var i: int = int(s.local_index)
	var chars_v: Variant = payload.get("char_ids", [])
	var ycs_v: Variant = payload.get("yc_names", [])
	if typeof(chars_v) != TYPE_ARRAY or typeof(ycs_v) != TYPE_ARRAY:
		_lan_start_failed("开局数据无效")
		return
	var chars: Array = chars_v
	var ycs: Array = ycs_v
	if i < 0 or i >= chars.size() or i >= ycs.size():
		_lan_start_failed("开局数据无效")
		return
	var char_id := str(chars[i])
	var yc_name := str(ycs[i])
	# LanSession 已校验整份 START；这里再校验本地这一份，防止直接调用/未来改动
	# 把非法角色或曜彩写进 GameStateData，导致战斗页回退或显示错位。
	if not LanProtocol.valid_selection(char_id, yc_name):
		_lan_start_failed("开局数据无效")
		return
	GameStateData.clear_gauntlet()
	GameStateData.char_id = char_id
	GameStateData.yc_name = yc_name
	var err := get_tree().change_scene_to_file("res://scenes/battle.tscn")
	if err != OK:
		_lan_start_failed("进入战斗失败（错误码 %d）" % err)

func _lan_start_failed(reason: String) -> void:
	_stop_countdown_ui()
	_starting = false
	if _lan_status != null:
		_lan_status.text = reason
	# 已经 START 但开局数据/场景进不去：结束本次联机会话，避免双方停在无战斗界面的状态。
	_drop_lan_session()
	_update_lan_controls()

func _on_lan_session_ended(reason: String, _local_winner: int) -> void:
	_stop_countdown_ui()
	var was_starting := _starting
	# 正在切进战斗（START 已发出、场景切换排队中）时不能复位 _starting：否则同帧的
	# 「返回 / 断开 / 作为主机」会通过守卫并关掉会话，战斗页拿到 LanSession.current == null
	# 就退回单机 PVE。场景切换失败由 _lan_start_failed 统一复位。
	if not was_starting:
		_starting = false
	if _lan_status != null:
		_lan_status.text = reason
	# 选卡页里的断线/联机结束已经没有可继续的会话：直接清掉，恢复单机/重新建房入口。
	# 正在切进战斗（_starting）时不关，让战斗界面按“结果先于场景到达”补放终局。
	var s: LanSession = LanSession.current
	if not was_starting and s != null and is_instance_valid(s) and s.has_ended():
		_drop_lan_session()
	_update_lan_controls()

func _on_lan_connection_failed(reason: String) -> void:
	_stop_countdown_ui()
	_starting = false
	if _lan_status != null:
		_lan_status.text = reason
	# 连接失败后 LanSession 已清空 role/peer；把空节点也摘掉，避免下次建房前
	# 在 /root 留下孤儿会话或旧地址提示。
	_drop_lan_session()
	_update_lan_controls()

func _update_lan_controls() -> void:
	if _net_bar == null:
		return
	var s: LanSession = LanSession.current
	var connected := s != null and is_instance_valid(s) and s.role != ""
	if connected:
		_lan_mode = true
	if _lan_btn != null:
		_lan_btn.visible = _lan_mode
		_lan_btn.text = "联机设置" if _lan_mode else "局域网联机"
	if _net_bar != null:
		_net_bar.visible = _lan_mode
	if gauntlet_btn != null:
		# 单机选卡专属入口；联机/好友对决未连接时都不显示，避免误触单机挑战。
		gauntlet_btn.visible = not _lan_mode and not connected
		gauntlet_btn.disabled = _starting or not _can_start()
		ButtonStyles.update_cursor(gauntlet_btn, not gauntlet_btn.disabled)
		if gauntlet_title != null:
			# 按钮文字改由子 Label 承载，禁用态需手动跟随，避免亮色标题看起来仍可点。
			var title_mod := Color(1, 1, 1, 0.45) if gauntlet_btn.disabled else Color(1, 1, 1, 1)
			if gauntlet_title.modulate != title_mod:
				gauntlet_title.modulate = title_mod
	if gauntlet_hint != null:
		gauntlet_hint.visible = gauntlet_btn.visible if gauntlet_btn != null else false
	ButtonStyles.update_cursor(start_btn, not start_btn.disabled)
	if _starting:
		return
	if not connected:
		_set_selection_locked(false)
		if _lan_disconnect_btn != null:
			_lan_disconnect_btn.visible = false
		if _lan_mode:
			# 从「好友对决」进入但尚未建房/加入：不显示单机开始按钮，避免误开 PVE。
			_set_net_bar_text("联机模式｜请在「联机设置」中作为主机或加入主机")
			start_btn.text = "准备"
			start_btn.disabled = true
		else:
			start_btn.text = "开始对局"
			start_btn.disabled = not _can_start()
		_style_primary(start_btn, not start_btn.disabled)
		return
	# 有联机会话：状态行显示双方“准备”状态，右侧按钮切换为准备/取消准备。
	if _lan_disconnect_btn != null:
		_lan_disconnect_btn.visible = true
	var local_ready := s.local_click_ready()
	var remote_ready := s.remote_click_ready()
	var local_state := "已准备" if local_ready else ("未准备" if s.local_ready() else "选择中")
	var remote_state := "已准备" if remote_ready else ("未准备" if s.remote_ready() else "选择中")
	if s.is_host() and s.client_peer_id == 0:
		remote_state = "未连接"
	_set_net_bar_text("联机｜%s：%s（%s）　对手：%s（%s）" % [
		s.role_text(), s.local_nick, local_state, s.remote_nick, remote_state])
	# 本地点了准备后即锁定选角；想改角色/曜彩先点「取消准备」，避免静默撤销准备。
	var locked := s.local_click_ready() or s.countdown_active or s.both_click_ready() or s.game_active
	_set_selection_locked(locked)
	if s.game_active or s.countdown_active or s.both_click_ready():
		start_btn.text = "准备完成"
		start_btn.disabled = true
	elif local_ready:
		start_btn.text = "取消准备"
		start_btn.disabled = false
	else:
		start_btn.text = "准备"
		start_btn.disabled = not (s.can_click_ready() and _can_start())
	_style_primary(start_btn, not start_btn.disabled)

# 联机状态行文本缓存：_update_lan_controls() 每次点角色/曜彩、每个 LAN 回调都会走到，
# 文本未变就不重设 Label（RichTextLabel 重设文本会触发重新排版）。
func _set_net_bar_text(text: String) -> void:
	if _net_bar == null or _net_bar_text == text:
		return
	_net_bar_text = text
	_net_bar.text = text

# 准备/倒计时期间锁住角色与曜彩选择，避免用“准备时看到的旧选角”开局。
func _set_selection_locked(locked: bool) -> void:
	if _selection_locked == locked:
		return
	_selection_locked = locked
	_refresh_chars()
	_refresh_yc()

func _sync_local_selection() -> void:
	var s: LanSession = LanSession.current
	if s == null or not is_instance_valid(s) or s.role == "":
		return
	if not _can_start():
		return
	s.set_local_selection(_sel_char, _sel_yc)

# 单挑中科大：按选卡页的角色展示顺序生成对手列表，并跳过玩家自己。
# GameData.CHARACTERS 是插入有序字典，和左侧角色卡生成顺序一致。
func _gauntlet_order() -> Array:
	var out: Array = []
	for id in GameData.CHARACTERS.keys():
		if str(id) != _sel_char:
			out.append(str(id))
	return out

# 单挑中科大入口：只在单机、角色/曜彩合法的选卡状态可用；启动后战斗页逐场推进。
func _on_gauntlet() -> void:
	if _starting or _lan_mode or not _can_start():
		return
	var s: LanSession = LanSession.current
	if s != null and is_instance_valid(s) and s.role != "":
		return
	var order := _gauntlet_order()
	if not GameStateData.start_gauntlet(_sel_char, _sel_yc, order):
		info_label.text = "[center]挑战数据无效，请重新选择角色与曜彩[/center]"
		return
	_starting = true
	gauntlet_btn.disabled = true
	start_btn.disabled = true
	ButtonStyles.update_cursor(gauntlet_btn, false)
	ButtonStyles.update_cursor(start_btn, false)
	GameStateData.lan_prompt = false
	var err: int = get_tree().change_scene_to_file("res://scenes/battle.tscn")
	if err != OK:
		_starting = false
		GameStateData.clear_gauntlet()
		_update_info()
		info_label.text = "[center]进入挑战失败（错误码 %d），请重试[/center]" % err

func _on_start() -> void:
	if _starting or not _can_start():
		return
	var s: LanSession = LanSession.current
	if s != null and is_instance_valid(s) and s.role != "":
		# 联机：右侧按钮只切换“准备”，双方都准备后由主机统一倒计时/开局。
		var err := s.set_local_click_ready(not s.local_click_ready())
		if err != "":
			_lan_status.text = err
		_update_lan_controls()
		return
	if _lan_mode:
		# 从「好友对决」进来但还没连接：不能落回单机开局。
		_lan_status.text = "请先在「联机设置」中作为主机或加入主机"
		_open_lan_panel()
		_update_lan_controls()
		return
	_starting = true
	start_btn.disabled = true
	gauntlet_btn.disabled = true
	ButtonStyles.update_cursor(start_btn, false)
	ButtonStyles.update_cursor(gauntlet_btn, false)
	GameStateData.clear_gauntlet()
	GameStateData.char_id = _sel_char
	GameStateData.yc_name = _sel_yc
	var err: int = get_tree().change_scene_to_file("res://scenes/battle.tscn")
	if err != OK:
		_starting = false
		# 与挑战入口共用恢复逻辑：同时恢复「开始对局」和「单挑中科大」按钮。
		_update_lan_controls()
		info_label.text = "[center]进入战斗失败（错误码 %d），请重试[/center]" % err

# 选卡页左上角「返回」：结束当前联机会话并回到起始页，不再直接退出游戏。
func _on_back() -> void:
	if _starting:
		return
	_starting = true
	_stop_countdown_ui()
	GameStateData.lan_prompt = false
	GameStateData.clear_gauntlet()
	var s: LanSession = LanSession.current
	if s != null and is_instance_valid(s):
		s.close_session()
	var err: int = get_tree().change_scene_to_file("res://scenes/start.tscn")
	if err != OK:
		_starting = false
		info_label.text = "[center]返回起始页失败（错误码 %d）[/center]" % err

func _unhandled_input(event: InputEvent) -> void:
	# 与起始页联机浮层一致：Esc 关闭联机设置。效果显示弹窗自己会先消费 Esc，
	# 这里只在联机浮层可见时处理，避免误关/双处理。
	if _lan_dim == null or not _lan_dim.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).keycode == KEY_ESCAPE:
		_close_lan_panel()
		get_viewport().set_input_as_handled()
