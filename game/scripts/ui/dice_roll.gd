class_name DiceRoll
extends Node3D

# 投骰 3D 演出：真骰型 + 逐面数字，翻滚约 1.7 秒后停在所掷面，发出 finished
# 几何/刻字/网格/材质由 DieVisuals 静态模块提供（静态缓存跨场景保留）
# d4 正四面体 / d6 立方 / d8 正八面体 / d12 正十二面体（曜彩骰与 d6 同为立方）
# 骰型只影响外观与面数；掷出的点数取自 Die.value（曜彩骰为 Die.face 对应面点数）

signal finished

var _spawned: Array = []
var _cam: Camera3D
var _sv: SubViewport   # 所在 SubViewport：空闲时停更，投骰期间才逐帧渲染
var _token: int = 0   # 重入令牌：新一次 roll 开始后，旧等待不得再 emit finished
var _waiting: bool = false
var _wait_elapsed: float = 0.0
var _wait_total: float = 0.0
var _wait_token: int = 0

func _ready() -> void:
	var cam := Camera3D.new()
	cam.fov = 52.0
	cam.look_at_from_position(Vector3(0, 4.9, 5.7), Vector3(0, 0.9, 0))
	add_child(cam)
	cam.current = true
	_cam = cam
	# 灯光/环境光与静态选骰共用（DieVisuals）
	DieVisuals.add_lighting(self)
	set_process(false)   # 只在投骰演出期间启用帧计时
	# SubViewport 默认 UPDATE_ALWAYS：投骰视口在空闲时仍会每帧渲染整个 3D 场景，
	# 而 RollView 大部分时间是隐藏的。空闲改为 UPDATE_ONCE（保留最后一帧纹理），
	# roll() 开始时再切回 ALWAYS，投骰结束恢复 ONCE。
	_sv = get_parent() as SubViewport
	if _sv != null:
		_sv.render_target_update_mode = SubViewport.UPDATE_ONCE

# 骰子少时把镜头推近，单颗曜彩骰也有存在感
# spread > 1：起始页骰盘用，镜头与骰子摆位一起放大，骰子相对托盘更小、
# 行距更宽（骰体几何不缩放，默认 1.0 不影响战斗投骰）。
func _frame_for(n: int, spread: float = 1.0) -> void:
	var pos := Vector3(0, 4.9, 5.7) * spread
	var target := Vector3(0, 0.9, 0)
	if n <= 1:
		pos = Vector3(0, 3.0, 3.2) * spread
		target = Vector3(0, 1.2, 0)
	elif n <= 3:
		pos = Vector3(0, 4.5, 5.2) * spread
		target = Vector3(0, 0.95, 0)
	_cam.look_at_from_position(pos, target)

# ---------- 投骰 ----------

# 翻滚参数：每颗骰 6 个整数 [初始角x, 初始角y, 初始角z（0..628，弧度×100）, 翻滚圈数x/y/z（1..2）]。
# 单机/起始页不传参数，roll() 内部用 Crypto 随机；联机由主机先用 Crypto 生成同一份参数，
# 随动画快照发给客机，两端播放同一组随机翻滚——与单机同样是每次随机，且不引入种子通道。
const PARAM_ROT_MAX := 628
const PARAM_COUNT := 6

static func random_params(dice: Array, rng: GameRng) -> Array:
	var out: Array = []
	for _d in dice:
		out.append([
			rng.randi_range(0, PARAM_ROT_MAX), rng.randi_range(0, PARAM_ROT_MAX),
			rng.randi_range(0, PARAM_ROT_MAX), rng.randi_range(1, 2),
			rng.randi_range(1, 2), rng.randi_range(1, 2)])
	return out

# 客机收到的参数必须与骰数一致且逐项合法；不合法时调用方传空数组，roll() 回退到随机翻滚。
static func valid_params(raw: Variant, count: int) -> bool:
	if typeof(raw) != TYPE_ARRAY:
		return false
	var rows: Array = raw
	if rows.size() != count:
		return false
	for row in rows:
		if typeof(row) != TYPE_ARRAY or (row as Array).size() != PARAM_COUNT:
			return false
		var k := 0
		for v in row:
			if typeof(v) != TYPE_INT:
				return false
			var n := int(v)
			if k < 3:
				if n < 0 or n > PARAM_ROT_MAX:
					return false
			elif n < 1 or n > 2:
				return false
			k += 1
	return true

# quick=true 用于重投：只滚所选骰，时长压到约 1.3s，避免每回合节奏被拖慢
# params 非空且与骰数一致时按参数翻滚（联机主机/客机播放同一组随机参数）；
# 留空则本机用 Crypto 随机（单机/起始页），分布与参数生成完全一致。
func roll(dice_a: Array, dice_b: Array, quick: bool = false, spread: float = 1.0,
		params: Array = []) -> void:
	if not is_inside_tree():
		return
	_token += 1
	# 投骰期间必须逐帧渲染，空闲的 UPDATE_ONCE 不能支撑翻滚动画。
	if _sv != null:
		_sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var my_token := _token
	# 参数齐全时（联机主机/客机）不需要本机随机：GameRng 内会建 Crypto，
	# 按需懒创建，避免每次投骰都分配一个用不到的随机源。
	var grng: GameRng = null
	for n in _spawned:
		n.visible = false   # 先隐藏再延迟释放，避免下一轮同帧叠出旧骰
		n.queue_free()
	_spawned.clear()
	_frame_for(maxi(dice_a.size(), dice_b.size()), spread)
	var use_params: bool = params.size() == dice_a.size() + dice_b.size()
	var spin: float = 0.95 if quick else 1.7
	var hop_h: float = 1.55 if quick else 2.10
	var up_t: float = 0.38 if quick else 0.55
	var down_t: float = 0.48 if quick else 0.75
	var total: float = 1.30 if quick else 2.3
	var rows := [dice_a, dice_b]
	# 只有一行骰子时居中；两行同时存在时前后分开
	var both: bool = not dice_a.is_empty() and not dice_b.is_empty()
	var k := 0   # 翻滚参数按行优先顺序与骰子一一对应
	for r in range(rows.size()):
		var row: Array = rows[r]
		if row.is_empty():
			continue
		var z := (r * 2.0 - 1.0) * 1.3 * spread if both else 0.0
		var spacing: float = minf(2.25, 12.6 / maxf(1.0, float(row.size() - 1))) * spread
		for i in range(row.size()):
			var d: Die = row[i]
			var spec := DieVisuals._faces_for(d)
			var faces: Array = spec.faces
			var mi := DieVisuals.make_die_instance(d, spec)
			# 回合开始尚未投出的骰子先按占位「1」装配刻字；投出后的真实点数由
			# DiceRoll 调用方传入，apply_face_label_visibility 会恢复全部真实刻字。
			DieVisuals.apply_face_label_visibility(mi, d)
			mi.position = Vector3((i - (row.size() - 1) / 2.0) * spacing, 0.9, z)
			var pr: Array = []
			if use_params and typeof(params[k]) == TYPE_ARRAY:
				pr = params[k]
			k += 1
			var rot0: Vector3
			var turns: Vector3
			if pr.size() == PARAM_COUNT:
				rot0 = Vector3(pr[0], pr[1], pr[2]) / 100.0
				turns = Vector3(TAU * float(pr[3]), TAU * float(pr[4]), TAU * float(pr[5]))
			else:
				if grng == null:
					grng = GameRng.new()
				rot0 = Vector3(
					grng.randi_range(0, PARAM_ROT_MAX) / 100.0,
					grng.randi_range(0, PARAM_ROT_MAX) / 100.0,
					grng.randi_range(0, PARAM_ROT_MAX) / 100.0)
				turns = Vector3(
					TAU * grng.randi_range(1, 2),
					TAU * grng.randi_range(1, 2),
					TAU * grng.randi_range(1, 2))
			mi.rotation = rot0
			add_child(mi)
			_spawned.append(mi)
			# 翻滚：欧拉角加整圈数，落点精确停在所掷面
			var fi := DieVisuals._face_index_for(d, faces)
			if fi < 0 or fi >= faces.size():
				fi = 0   # 面表异常时兜底，避免 faces[fi] 越界导致 finished 永不发出
			var rest := DieVisuals._rest_rotation(d, faces, fi)
			if quick:
				turns = Vector3(TAU, TAU, TAU)   # 重投少转一圈，缩短演出
			# tween 绑到骰子自身：下一次 roll 释放旧骰时随之 kill，
			# 不会留下指向已释放节点的 tween（重入/看门狗强制继续时会出现）
			var tw := mi.create_tween()
			tw.tween_property(mi, "rotation", rest.get_euler() + turns, spin).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			var tw2 := mi.create_tween()
			tw2.tween_property(mi, "position:y", hop_h, up_t).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
			tw2.tween_property(mi, "position:y", 0.9, down_t).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	# 用本节点的 _process 做帧计时：节点释放后回调自然停止，不会像 await 帧循环
	# 那样在已释放实例上恢复并报错；delta 仍受 Engine.time_scale 影响，压力测试可快进。
	# 重入（上一轮还在等）时直接覆盖等待状态：上一轮的 finished 不会再发出，
	# 调用方 battle_ui._animate_roll 有 8 秒真实时间看门狗兜底，不会死等。
	_waiting = true
	_wait_elapsed = 0.0
	_wait_total = total
	_wait_token = my_token
	set_process(true)

func _process(delta: float) -> void:
	if not _waiting:
		return
	_wait_elapsed += delta
	if _wait_elapsed < _wait_total:
		return
	_waiting = false
	set_process(false)
	# 停稳后只保留最后一帧纹理，避免隐藏的投骰视口继续每帧渲染。
	if _sv != null:
		_sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	if _wait_token != _token or not is_inside_tree():
		return
	finished.emit()
