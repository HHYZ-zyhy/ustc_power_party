extends Control

# 开场过场（无按钮）：110 帧原片（24fps）→ 白光 → 自动淡黑进入起始页。
# 「开始游戏」不再做点击层；起始页左侧 3D 骰盘 + 右侧单机/好友对决就是欢迎界面。
# 声音只保留原片音轨，进入起始页前淡出；选卡 BGM 由 select.tscn 自己播放。
# 循环帧素材（loop_*.jpg）仅供战斗页 ambient_bg.gd 使用，本场景不加载。

const INTRO_COUNT := 110
const INTRO_FPS := 24.0
# 启动预热：GDScript 首次编译 battle_ui 约 295ms、select_ui 约 62ms，是打开选卡页
# 与进入战斗时最大的单次卡顿来源（脚本编译完成后 select.tscn 同步 load 约 6ms、
# battle.tscn 约 11ms）。开场是主场景、启动时本来就有一段黑屏，把两个脚本的 preload
# 放在这里，把编译成本移到首帧之前，之后页面切换更跟手；不新增线程、不保留场景实例。
const _WARM_BATTLE_UI := preload("res://scripts/ui/battle_ui.gd")
const _WARM_SELECT_UI := preload("res://scripts/ui/select_ui.gd")
const _WARM_START_UI := preload("res://scripts/ui/start_ui.gd")
# 2026-12-02 用户裁决：仍用原片动画（VideoGen 生成动画被否决），仅轻度调色让观感更实。
# 生成动画抽帧 intro_real/ 与源视频已于 2026-12-04 按用户批准清理，不再保留。
const INTRO_FMT := "res://assets/intro/intro_%03d.jpg"

# 轻度质感修正：降霓虹饱和 + 提对比 + 压最亮高光，削弱"发光卡通"感；
# 不虚化、不叠加任何元素，画面内容仍是原片。
const INTRO_GRADE_CODE := """
shader_type canvas_item;
uniform float saturation = 0.80;
uniform float contrast = 1.06;
uniform float highlight_tame = 0.85;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	c.rgb = mix(vec3(l), c.rgb, saturation);
	c.rgb = (c.rgb - 0.5) * contrast + 0.5;
	c.rgb = c.rgb / (1.0 + max(vec3(0.0), c.rgb - highlight_tame) * 0.6);
	COLOR = c;
}
"""

const KEEP_AHEAD := 12
const KEEP_BEHIND := 3

# 调色着色器只编译一次，避免每次进开场重新编译。
static var _grade_mat: ShaderMaterial

static func _grade_material() -> ShaderMaterial:
	if _grade_mat == null:
		var sh := Shader.new()
		sh.code = INTRO_GRADE_CODE
		_grade_mat = ShaderMaterial.new()
		_grade_mat.shader = sh
	return _grade_mat

const T_FLASH_IN := 4.18
const T_SWAP := 4.54
const T_AUDIO_OUT := 4.18
const T_AUTO_FADE := 0.55

var qa_time := -1.0   # QA 用：>=0 时锁定时间轴，便于逐状态截图

var _t := 0.0
var _finished := false
var _headless := false

var _textures: Dictionary = {}
var _requested: Dictionary = {}
var _shown := -1
var _audio_faded := false

@onready var _video: TextureRect = $Video
@onready var _flash: ColorRect = $Flash
@onready var _audio: AudioStreamPlayer = $Audio
@onready var _fade: ColorRect = $FadeOut

func _ready() -> void:
	# 无头测试没有真实渲染后端：跳过逐帧纹理与音轨，但保留时间轴，
	# 让 ui_start 仍能验证“开场播完自动进入起始页”。
	_headless = DisplayServer.get_name() == "headless"
	if _headless:
		return
	var first := _load_sync(INTRO_FMT % 0)
	if first != null:
		_video.texture = first
		_shown = 0
	else:
		push_warning("opening: 缺少 %s，开场画面将保持黑屏" % (INTRO_FMT % 0))
	var grade_mat := _grade_material()
	_video.material = grade_mat
	if _audio.stream != null and GameStateData.SOUND_ENABLED:
		_audio.play()
	for i in range(1, KEEP_AHEAD + 1):
		_request_intro(i)

func _load_sync(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	return ResourceLoader.load(path) as Texture2D

func _process(delta: float) -> void:
	_poll_intro_requests()
	if _finished:
		return
	if qa_time >= 0.0:
		_t = qa_time
	else:
		_t += delta
	if _t < T_SWAP:
		_update_intro()
	_apply_timeline()
	if _t >= T_SWAP:
		_auto_advance()

# --- 原片段 ---------------------------------------------------------------

func _update_intro() -> void:
	if _headless:
		return
	var idx := clampi(int(_t * INTRO_FPS), 0, INTRO_COUNT - 1)
	if idx != _shown:
		if not _textures.has(idx):
			var tex := _load_sync(INTRO_FMT % idx)
			if tex != null:
				_textures[idx] = tex
		if _textures.has(idx):
			_video.texture = _textures[idx]
			_shown = idx
	for i in range(idx + 1, mini(idx + KEEP_AHEAD + 1, INTRO_COUNT)):
		_request_intro(i)
	for i in _textures.keys():
		if i < idx - KEEP_BEHIND and i != _shown:
			_textures.erase(i)

func _request_intro(i: int) -> void:
	if _textures.has(i) or _requested.has(i):
		return
	var path: String = INTRO_FMT % i
	if not ResourceLoader.exists(path):
		return
	if ResourceLoader.load_threaded_request(path) == OK:
		_requested[i] = path

func _poll_intro_requests() -> void:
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

# --- 时间轴 / 自动转场 -----------------------------------------------------

func _flash_alpha(t: float) -> float:
	if t < T_FLASH_IN:
		return 0.0
	return smoothstep(T_FLASH_IN, T_SWAP, t)

func _apply_timeline() -> void:
	_flash.color.a = _flash_alpha(_t)
	if not _audio_faded and _t >= T_AUDIO_OUT:
		_audio_faded = true
		if not _headless:
			create_tween().tween_property(_audio, "volume_db", -60.0,
				maxf(0.05, T_SWAP - T_AUDIO_OUT))

func _auto_advance() -> void:
	if _finished:
		return
	_finished = true
	_flash.color.a = 1.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_fade, "color:a", 1.0, T_AUTO_FADE)
	if not _headless:
		tw.tween_property(_audio, "volume_db", -80.0, T_AUTO_FADE)
	await tw.finished
	if not is_inside_tree():
		return
	var err := get_tree().change_scene_to_file("res://scenes/start.tscn")
	if err == OK:
		return
	push_error("opening: 切换到 start.tscn 失败（错误码 %d），重新播放开场" % err)
	# 不把玩家留在黑屏：复位时间轴，下次播到白光时再试一次。
	_finished = false
	_t = 0.0
	_flash.color.a = 0.0
	_fade.color.a = 0.0
	if not _headless:
		_audio.volume_db = 0.0
		if _audio.stream != null and GameStateData.SOUND_ENABLED:
			_audio.play()

# --- 退出清理 --------------------------------------------------------------

func _exit_tree() -> void:
	# 切到起始页时可能还有线程预取在途；先取回再释放，避免退出时报资源泄漏。
	# 已失败/无效的请求直接丢弃：对它 load_threaded_get 只会再刷一条错误。
	for path in _requested.values():
		var p := str(path)
		var st := ResourceLoader.load_threaded_get_status(p)
		if st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			continue
		ResourceLoader.load_threaded_get(p)
	_requested.clear()
	_audio.stop()
