extends Node

# 战绩面板的正式样式已由 battle.tscn 的 SB_frame（通用边框贴图）提供；
# 本脚本只保留“若别处把面板改回纯色 StyleBox 时”的 Night-Lab 深色玻璃兜底，
# 不再主动覆盖贴图边框。修改结算面板样式时优先改场景 SB_frame。

var _panel: PanelContainer
var _style: StyleBoxFlat

func _ready() -> void:
	var view := get_parent().get_node_or_null("SummaryView") as Control
	_panel = get_parent().get_node_or_null("SummaryView/SumPanel") as PanelContainer
	if view == null or _panel == null:
		push_error("battle_skin: SummaryView/SumPanel 缺失，战绩面板保持默认样式")
		return
	view.visibility_changed.connect(_on_summary_visibility_changed)
	# 正常流程 SummaryView 初始隐藏；若场景/调试状态直接显示，也要立刻套用皮肤，
	# 不能等下一次 visibility_changed。
	if view.is_visible_in_tree():
		_apply_style()

func _on_summary_visibility_changed() -> void:
	_apply_style()

func _apply_style() -> void:
	# visibility_changed 可能在面板释放过程中触发；节点失效时直接跳过。
	if _panel == null or not is_instance_valid(_panel) or not _panel.is_visible_in_tree():
		return
	# 场景已给战绩面板套了通用边框贴图（SB_frame）；只有被别处改回纯色样式时才覆盖，
	# 避免两套样式参数各改各的、日后漂移。
	if _panel.get_theme_stylebox("panel") is StyleBoxTexture:
		return
	_panel.add_theme_stylebox_override("panel", _get_style())

func _get_style() -> StyleBoxFlat:
	if _style != null:
		return _style
	_style = StyleBoxFlat.new()
	_style.bg_color = Color(0.043, 0.066, 0.118, 0.94)
	_style.border_color = Color(0.22, 0.36, 0.52, 0.95)
	_style.set_border_width_all(1)
	_style.set_corner_radius_all(16)
	_style.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	_style.shadow_size = 10
	_style.content_margin_left = 28.0
	_style.content_margin_top = 24.0
	_style.content_margin_right = 28.0
	_style.content_margin_bottom = 24.0
	return _style
