class_name DiceAppearFx
extends RefCounted

# 骰子出现特效（参照原作「骰子出现」0–7 帧）：骰子先被一团金色光雾盖住，
# 随后金色粒子向四周迸散、光雾淡出，骰子本体逐渐显形。
# 只在「开局骰子第一次出现」时播放一次：battle_ui._open_round_ui() 首回合触发；
# 之后先手/后手掷骰子、重投、曜彩骰都只是「掷出」，不再播。
# 单颗时长约 0.6s，同一行多颗按 STAGGER 依次触发，整行约 0.8s（落在 0.5–1s 区间）。
# 纯视觉；无头模式直接跳过（dummy 渲染器不处理纹理/粒子）。

const DURATION := 0.62        # 单颗骰子的整体特效时长
const STAGGER := 0.04         # 同一行多颗骰子的触发间隔
const FADE_IN := 0.42         # 骰子本体淡入时长
const GLOW_ALPHA := 0.92      # 起始光雾不透明度
const PARTICLE_COUNT := 34
const PARTICLE_LIFE := 0.62
const FX_NODE_NAME := "AppearFx"

static var _glow_tex: GradientTexture2D
static var _dot_tex: GradientTexture2D
static var _add_mat: CanvasItemMaterial
static var _ramp: Gradient

# 播放一整行：对 views 里所有可见骰子播放，按骰行视觉顺序从左到右依次触发。
# 返回实际排上特效的颗数（无头模式/没有可用视图时返回 0，调用方据此决定是否等待）。
static func play_row(views: Dictionary) -> int:
	if DisplayServer.get_name() == "headless":
		return 0
	var order: Array = views.keys()
	order.sort_custom(func(a: Variant, b: Variant) -> bool:
		var va := views.get(a) as Control
		var vb := views.get(b) as Control
		if va == null or vb == null:
			return false
		return va.get_index() < vb.get_index())
	var played := 0
	for d in order:
		var v: Variant = views.get(d)
		if v == null or not is_instance_valid(v):
			continue
		var view := v as Control
		# 隐藏的视图（本回合不展示的敌方骰子）不排特效，也不占用 stagger 序号。
		if view == null or not view.is_visible_in_tree():
			continue
		if play(view, float(played) * STAGGER):
			played += 1
	return played

# 排上 count 颗特效时的整行时长（含最后一颗的延迟）；战斗页据此等待，
# 确保攻击方在特效结束后才掷骰。用实际排上的颗数而不是可见视图数，
# 避免个别视图排特效失败时多等。
static func row_duration(count: int) -> float:
	return DURATION + float(maxi(0, count - 1)) * STAGGER

static func play(view: Control, delay: float = 0.0) -> bool:
	if view == null or not is_instance_valid(view) or not view.is_inside_tree():
		return false
	if DisplayServer.get_name() == "headless":
		return false
	if not view.has_method("get_die_button") or not view.has_method("get_viewport_container"):
		return false
	var btn: Control = view.call("get_die_button")
	var sub: Control = view.call("get_viewport_container")
	if btn == null or sub == null:
		return false
	# 同一颗骰重复触发（快速重投）时，先清掉上一轮残留的特效节点。
	for old in btn.get_children():
		if str(old.name).begins_with(FX_NODE_NAME):
			btn.remove_child(old)
			old.queue_free()

	var holder := Control.new()
	holder.name = FX_NODE_NAME
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.add_child(holder)
	# 光雾/粒子放在 3D 渲染区后面：加法光雾不会把骰子洗白，粒子从骰子边缘露出。
	btn.move_child(holder, 0)
	# 特效被提前移除（骰行重建/场景退出）时，不能让 3D 渲染区停在半透明状态。
	holder.tree_exiting.connect(func() -> void:
		if is_instance_valid(sub):
			sub.modulate.a = 1.0)

	var glow := TextureRect.new()
	glow.name = "Glow"
	glow.texture = _glow_texture()
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.material = _additive_material()
	glow.modulate = Color(1.0, 1.0, 1.0, GLOW_ALPHA)
	holder.add_child(glow)

	var p := CPUParticles2D.new()
	p.name = "Particles"
	p.texture = _dot_texture()
	p.material = _additive_material()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = PARTICLE_COUNT
	p.lifetime = PARTICLE_LIFE
	p.emitting = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(34.0, 28.0)
	p.direction = Vector2(0.0, -1.0)
	p.spread = 180.0
	p.gravity = Vector2(0.0, 150.0)
	p.initial_velocity_min = 70.0
	p.initial_velocity_max = 210.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.7
	p.color_ramp = _color_ramp()
	var center: Vector2 = btn.size * 0.5
	if center.x <= 1.0 or center.y <= 1.0:
		center = btn.custom_minimum_size * 0.5
	p.position = center
	holder.add_child(p)

	# 骰子本体从透明逐渐显形；光雾同步淡出，粒子在淡出初期迸发。
	sub.modulate.a = 0.0
	var tw := holder.create_tween()
	tw.tween_interval(maxf(0.0, delay))
	tw.tween_callback(func() -> void:
		if is_instance_valid(p):
			p.emitting = true)
	tw.set_parallel(true)
	tw.tween_property(sub, "modulate:a", 1.0, FADE_IN) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(glow, "modulate:a", 0.0, DURATION) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(holder.queue_free)
	return true

static func _glow_texture() -> GradientTexture2D:
	if _glow_tex == null:
		var grad := Gradient.new()
		grad.set_color(0, Color(1.0, 0.95, 0.72, 1.0))
		grad.set_color(1, Color(1.0, 0.72, 0.22, 0.0))
		grad.add_point(0.55, Color(1.0, 0.84, 0.42, 0.85))
		var tex := GradientTexture2D.new()
		tex.gradient = grad
		tex.width = 128
		tex.height = 128
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		_glow_tex = tex
	return _glow_tex

static func _dot_texture() -> GradientTexture2D:
	if _dot_tex == null:
		var grad := Gradient.new()
		grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		grad.add_point(0.4, Color(1.0, 0.96, 0.82, 0.9))
		var tex := GradientTexture2D.new()
		tex.gradient = grad
		tex.width = 24
		tex.height = 24
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		_dot_tex = tex
	return _dot_tex

static func _additive_material() -> CanvasItemMaterial:
	if _add_mat == null:
		_add_mat = CanvasItemMaterial.new()
		_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add_mat

static func _color_ramp() -> Gradient:
	if _ramp == null:
		_ramp = Gradient.new()
		_ramp.set_color(0, Color(1.0, 0.96, 0.70, 1.0))
		_ramp.set_color(1, Color(1.0, 0.66, 0.18, 0.0))
	return _ramp
