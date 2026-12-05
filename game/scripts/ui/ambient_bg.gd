extends Control

# 战斗页动态背景：复用开场「骰子循环浮动」的 162 帧素材（24fps 乒乓，13.4s 一周期），
# 只取画面顶部 515/658 的区域（避开开场画面里烤入的「开始游戏」按钮），
# 按 cover 等比、顶部对齐铺满视口，父节点 clip_contents 裁掉超出屏幕的部分。
# 帧纹理线程加载 + 前后 ±12 帧预取，内存里常驻约 30 张（BC1 约 0.75MB/张）；
# 素材缺失时保持空纹理，露出下层静态背景图（battle.tscn 的 Bg）。

const COUNT := 162
const FPS := 24.0
const PERIOD := 2 * COUNT - 2
const FMT := "res://assets/intro/loop_%03d.jpg"
const FRAME_SIZE := Vector2(1152, 659)
# 视口可见到帧图 y=515 为止：烤入按钮上缘在 531（658 坐标系），留 16px 余量
const REGION_H := 515.0
const KEEP_AHEAD := 12
const KEEP := 16

# 色彩分级 + 轻微景深：提对比/降饱和/冷调 + 5-tap 模糊，让循环背景退到 UI 后面，
# 治「背景与前景糊在一起」；模糊半径很小，不损失骰子循环的可读性。
const GRADE_CODE := """
shader_type canvas_item;
uniform float blur_px = 1.5;
uniform float saturation = 0.80;
uniform float contrast = 1.10;
void fragment() {
	vec2 o = TEXTURE_PIXEL_SIZE * blur_px;
	vec4 c = texture(TEXTURE, UV) * 0.36
		+ texture(TEXTURE, UV + vec2(o.x, 0.0)) * 0.16
		+ texture(TEXTURE, UV - vec2(o.x, 0.0)) * 0.16
		+ texture(TEXTURE, UV + vec2(0.0, o.y)) * 0.16
		+ texture(TEXTURE, UV - vec2(0.0, o.y)) * 0.16;
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	c.rgb = mix(vec3(l), c.rgb, saturation);
	c.rgb = (c.rgb - 0.5) * contrast + 0.5;
	c.rgb *= vec3(0.88, 0.97, 1.10);
	COLOR = c;
}
"""

var _textures: Dictionary = {}
var _requested: Dictionary = {}
var _shown := -1
var _m := 0.0

# 分级/景深着色器只编译一次：战斗页每次进入都重建会重复编译。
static var _grade_mat: ShaderMaterial

static func _grade_material() -> ShaderMaterial:
	if _grade_mat == null:
		var sh := Shader.new()
		sh.code = GRADE_CODE
		_grade_mat = ShaderMaterial.new()
		_grade_mat.shader = sh
	return _grade_mat

@onready var _video: TextureRect = $Video

func _ready() -> void:
	# 无头测试/服务器没有真实渲染后端：跳过 162 帧纹理加载，避免 dummy 纹理
	# 初始化报错和退出时的资源泄漏；静态 Bg 仍由场景提供。
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	resized.connect(_layout)
	_layout()
	_video.material = _grade_material()
	var first := ResourceLoader.load(FMT % 0) as Texture2D
	if first != null:
		_textures[0] = first
		_video.texture = first
		_shown = 0
	else:
		push_warning("ambient_bg: 缺少 assets/intro/loop_000.jpg，动态背景将退回静态 Bg")
	for i in range(1, KEEP_AHEAD + 1):
		_request(i)

func _process(delta: float) -> void:
	_poll()
	_m = fmod(_m + delta * FPS, PERIOD)
	var li := _to_index(int(_m))
	if li != _shown:
		if not _textures.has(li):
			var path: String = FMT % li
			# 与 _request 同口径先判存在：缺帧时不要每帧重试同步加载并反复刷错误日志
			if ResourceLoader.exists(path):
				var tex := ResourceLoader.load(path) as Texture2D
				if tex != null:
					_textures[li] = tex
		if _textures.has(li):
			_video.texture = _textures[li]
			_shown = li
	var m := int(_m)
	for d in range(1, KEEP_AHEAD + 1):
		_request(_to_index(m + d))
		_request(_to_index(m - d))
	for k in _textures.keys():
		if k != _shown and absi(k - li) > KEEP:
			_textures.erase(k)

# 乒乓：m 在 [0, PERIOD) 上单向走，前 COUNT 帧正放、后 COUNT-2 帧倒放
func _to_index(m: int) -> int:
	var mm := ((m % PERIOD) + PERIOD) % PERIOD
	return mm if mm < COUNT else PERIOD - mm

func _layout() -> void:
	var vp := size
	if vp.x < 2.0 or vp.y < 2.0:
		return
	var s := maxf(vp.x / FRAME_SIZE.x, vp.y / REGION_H)
	_video.size = FRAME_SIZE * s
	_video.position = Vector2((vp.x - _video.size.x) * 0.5, 0.0)

func _exit_tree() -> void:
	# 把在途的线程加载取回来再走：否则请求挂在 ResourceLoader 里，
	# 退出/切场景时报 ObjectDB 泄漏（数量随预取窗口浮动）。
	# 已失败/无效的请求直接丢弃：对它 load_threaded_get 只会再刷一条错误。
	for path in _requested.values():
		var p := str(path)
		var st := ResourceLoader.load_threaded_get_status(p)
		if st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			continue
		ResourceLoader.load_threaded_get(p)
	_requested.clear()

func _request(i: int) -> void:
	if _textures.has(i) or _requested.has(i):
		return
	var path: String = FMT % i
	if not ResourceLoader.exists(path):
		return
	if ResourceLoader.load_threaded_request(path) == OK:
		_requested[i] = path

func _poll() -> void:
	if _requested.is_empty():
		return
	for i in _requested.keys():
		var path: String = _requested[i]
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var res: Resource = ResourceLoader.load_threaded_get(path)
			if res is Texture2D:
				_textures[i] = res
			_requested.erase(i)
		elif status == ResourceLoader.THREAD_LOAD_FAILED:
			_requested.erase(i)
