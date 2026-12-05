class_name CoinVisuals
extends RefCounted

# 先手硬币的几何与材质（纯展示，不参与任何规则判定）。
# 正面：红底金剑（先手）；反面：蓝底金盾（后手）。
# 两面图案来自贴图 assets/ui/coin_face_first.png / coin_face_second.png（ImageGen 绘制，
# 已裁成硬币圆正好铺满方形、圆外填成外圈金色），贴在自建 UV 的圆盘上；
# 早期用盒体/挤出多边形拼的程序化剑盾浮雕已删除，避免与贴图图案重叠。
# 几何/材质/贴图全部静态缓存：每次开场重建硬币不重复生成。

const FACE_FIRST := 0    # 红 / 剑 / 先手
const FACE_SECOND := 1   # 蓝 / 盾 / 后手

const COIN_RADIUS := 0.96
const FACE_RADIUS := 0.90
const COIN_HALF_H := 0.07
const FACE_LIFT := 0.075

const FACE_TEX := [
	"res://assets/ui/coin_face_first.png",
	"res://assets/ui/coin_face_second.png",
]

const RED := Color(0.76, 0.13, 0.18)
const BLUE := Color(0.12, 0.32, 0.68)
const GOLD := Color(1.0, 0.80, 0.30)
const DARK_GOLD := Color(0.60, 0.42, 0.15)
const PLATFORM := Color(0.055, 0.085, 0.15)
const CYAN_RIM := Color(0.25, 0.55, 0.75)

static var _mat_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}
static var _mesh_cache: Dictionary = {}
static var _coin_body_mesh: CylinderMesh
static var _stage_base_mesh: CylinderMesh
static var _stage_rim_mesh: TorusMesh
static var _bezel_mesh: TorusMesh

static func _mat(key: String, color: Color, metallic: float, roughness: float,
		emission: float = 0.0) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	m.rim_enabled = true
	m.rim = 0.22
	m.rim_tint = 0.5
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	_mat_cache[key] = m
	return m

static func _face_texture(face: int) -> Texture2D:
	if _tex_cache.has(face):
		return _tex_cache[face]
	var path: String = FACE_TEX[face]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = ResourceLoader.load(path) as Texture2D
	if tex == null:
		push_warning("coin_visuals: 缺少 %s，硬币面退回纯色" % path)
	_tex_cache[face] = tex
	return tex

static func face_material(face: int) -> StandardMaterial3D:
	var key := "face_%d" % face
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	var tex := _face_texture(face)
	if tex != null:
		m.albedo_texture = tex
		# gl_compatibility 没有环境反射：纯金属度会让贴图发灰发暗，
		# 用同一张贴图做低强度自发光保住金剑/金盾的亮度。
		m.emission_enabled = true
		m.emission_texture = tex
		m.emission_energy_multiplier = 0.32
		m.metallic = 0.15
		m.roughness = 0.38
	else:
		m.albedo_color = RED if face == FACE_FIRST else BLUE
		m.metallic = 0.35
		m.roughness = 0.30
	# 圆盘是单面网格：关闭背面剔除，避免绕序/翻面时缺面。
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.rim_enabled = true
	m.rim = 0.22
	m.rim_tint = 0.5
	_mat_cache[key] = m
	return m

static func gold_material() -> StandardMaterial3D:
	# gl_compatibility 没有环境反射，纯高 metallic 会发黑；用低金属度 + 自发光保住金色。
	var m := _mat("gold", GOLD, 0.25, 0.28, 0.22)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func dark_gold_material() -> StandardMaterial3D:
	return _mat("dark_gold", DARK_GOLD, 0.20, 0.36, 0.06)

static func platform_material() -> StandardMaterial3D:
	return _mat("platform", PLATFORM, 0.55, 0.42)

static func cyan_material() -> StandardMaterial3D:
	return _mat("cyan_rim", CYAN_RIM, 0.70, 0.28, 0.18)

# 同一场对局会反复创建/释放硬币层（尤其单挑中科大 11 场），基础网格只生成一次。
static func _get_coin_body_mesh() -> CylinderMesh:
	if _coin_body_mesh == null:
		var m := CylinderMesh.new()
		m.top_radius = COIN_RADIUS
		m.bottom_radius = COIN_RADIUS
		m.height = COIN_HALF_H * 2.0
		m.radial_segments = 64
		m.rings = 1
		_coin_body_mesh = m
	return _coin_body_mesh

static func _get_stage_base_mesh() -> CylinderMesh:
	if _stage_base_mesh == null:
		var m := CylinderMesh.new()
		m.top_radius = 1.28
		m.bottom_radius = 1.28
		m.height = 0.06
		m.radial_segments = 64
		m.rings = 1
		_stage_base_mesh = m
	return _stage_base_mesh

static func _get_stage_rim_mesh() -> TorusMesh:
	if _stage_rim_mesh == null:
		var m := TorusMesh.new()
		m.inner_radius = 1.23
		m.outer_radius = 1.30
		m.rings = 64
		m.ring_segments = 8
		_stage_rim_mesh = m
	return _stage_rim_mesh

static func _get_bezel_mesh() -> TorusMesh:
	if _bezel_mesh == null:
		var m := TorusMesh.new()
		m.inner_radius = FACE_RADIUS - 0.004
		m.outer_radius = COIN_RADIUS + 0.012
		m.rings = 64
		m.ring_segments = 10
		_bezel_mesh = m
	return _bezel_mesh

# 硬币本体：金色边圈 + 正反两张贴图面盘 + 立体外圈。
# 返回的 Node3D 以硬币中心为原点，Y 为厚度方向。
static func build_coin() -> Node3D:
	var root := Node3D.new()
	root.name = "Coin"

	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = _get_coin_body_mesh()
	body.material_override = dark_gold_material()
	root.add_child(body)

	_add_face(root, FACE_FIRST, 1.0)
	_add_face(root, FACE_SECOND, -1.0)
	return root

# 硬币底下的展示台：深色圆台 + 青钢环。CoinFlip 负责灯光与镜头。
static func build_stage() -> Node3D:
	var root := Node3D.new()
	root.name = "Stage"

	var base := MeshInstance3D.new()
	base.name = "Platform"
	base.mesh = _get_stage_base_mesh()
	base.material_override = platform_material()
	base.position.y = -1.03
	root.add_child(base)

	var rim := MeshInstance3D.new()
	rim.name = "StageRim"
	rim.mesh = _get_stage_rim_mesh()
	rim.material_override = cyan_material()
	rim.position.y = -0.99
	root.add_child(rim)
	return root

# outward=+1 朝上（红面），-1 朝下（蓝面）。
static func _add_face(root: Node3D, face: int, outward: float) -> void:
	var disc := MeshInstance3D.new()
	disc.name = "FaceRed" if face == FACE_FIRST else "FaceBlue"
	# 硬币绕 X 轴翻 180° 展示反面：翻面后 local +Z 变成屏幕上方，
	# 所以蓝面的贴图 v 方向要取反，图案才是正立的。
	disc.mesh = _face_disc_mesh(FACE_RADIUS, outward < 0.0)
	disc.material_override = face_material(face)
	disc.position.y = outward * FACE_LIFT
	root.add_child(disc)

	# 立体外圈：贴图自带金色内环，这里再给一圈真实凸起的边，转动时有高光和轮廓。
	var bezel := MeshInstance3D.new()
	bezel.name = "Bezel"
	bezel.mesh = _get_bezel_mesh()
	bezel.material_override = gold_material()
	bezel.position.y = outward * (FACE_LIFT + 0.004)
	root.add_child(bezel)

# 贴图圆盘：UV 把贴图的內切圆铺满整个面盘（圆外区域永远不会被采样到）。
# flip_v=true 时图案上下翻转（反面在硬币翻面后仍正立）。
static func _face_disc_mesh(radius: float, flip_v: bool) -> ArrayMesh:
	var key := "disc_%.3f_%s" % [radius, "f" if flip_v else "n"]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 64
	for i in range(segs):
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		for q: Vector2 in [Vector2.ZERO, Vector2(cos(a1), sin(a1)) * radius,
				Vector2(cos(a0), sin(a0)) * radius]:
			st.set_normal(Vector3.UP)
			var u: float = 0.5 + q.x / (2.0 * radius)
			var v: float = 0.5 + (q.y if not flip_v else -q.y) / (2.0 * radius)
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3(q.x, 0.0, q.y))
	var mesh := st.commit()
	_mesh_cache[key] = mesh
	return mesh
