extends Control

# 程序化氛围层（战斗/选卡共用）：渐变天幕 + 缓慢漂移光斑 + 稀疏尘粒，blend_add 只加光不遮内容。
# 治「上半活、下半死」：整屏都有缓慢运动与深度线索，而不是只有顶部循环带在动。
# 只加视觉：mouse_filter=IGNORE；无头跳过（dummy 渲染不编译 canvas shader）。
# 暗角呼吸作用于同场景的 Vignette（选卡页没有该节点时自动跳过）。

const SHADER_CODE := """
shader_type canvas_item;
render_mode blend_add, unshaded;

uniform float intensity = 0.16;

void fragment() {
	vec2 uv = UV;
	vec2 asp = vec2(1.777, 1.0);
	float t = TIME * 0.05;
	// 天幕：上亮下暗的冷色渐变，给静态照片底一层深度
	vec3 col = vec3(0.05, 0.16, 0.26) * smoothstep(1.05, 0.0, uv.y) * 0.55;
	// 四个漂移光斑：两冷两暖，位置/半径随时间缓慢变化
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		vec2 c = vec2(0.18 + 0.21 * fi + 0.05 * sin(t * (1.0 + fi * 0.31) + fi * 2.1),
			0.30 + 0.16 * sin(t * 0.7 + fi * 1.7));
		float d = distance(uv * asp, c * asp);
		vec3 tint = (i < 2) ? vec3(0.10, 0.34, 0.50) : vec3(0.42, 0.26, 0.10);
		col += tint * exp(-d * d * 26.0) * 0.55;
	}
	// 稀疏尘粒：hash 网格 + 缓慢闪烁，避免整屏噪点
	vec2 grid = uv * vec2(96.0, 54.0);
	vec2 cell = floor(grid);
	float h = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	vec2 f = fract(grid) - 0.5;
	float mote = smoothstep(0.10, 0.0, length(f)) * step(0.94, h);
	col += vec3(0.45, 0.70, 0.88) * mote * (0.35 + 0.65 * sin(TIME * 0.8 + h * 40.0)) * 0.30;
	COLOR = vec4(col * intensity, 1.0);
}
"""

# 着色器与材质只编译一次：战斗/选卡每次进场景都重建会触发一次 shader 编译卡顿。
static var _mat: ShaderMaterial

static func _atmosphere_material() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new()
		sh.code = SHADER_CODE
		_mat = ShaderMaterial.new()
		_mat.shader = sh
	return _mat

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if DisplayServer.get_name() == "headless":
		visible = false
		return
	material = _atmosphere_material()
	var vig := get_node_or_null("../Vignette") as CanvasItem
	if vig != null:
		# 暗角呼吸：6.4s 一个循环，幅度很小，只让边缘"活"起来
		var tw := create_tween().set_loops()
		tw.tween_property(vig, "modulate:a", 0.82, 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(vig, "modulate:a", 1.0, 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)