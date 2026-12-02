extends Node

# battle_ui.gd 的 _show_summary() 会把结算面板写死成中性灰样式；
# 这里在面板每次显示时覆盖回 Night-Lab 深色玻璃，与整页视觉一致。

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
	if _panel != null and is_instance_valid(_panel) and _panel.is_visible_in_tree():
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
