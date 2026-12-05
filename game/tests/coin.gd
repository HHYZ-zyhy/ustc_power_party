extends SceneTree

# 先手硬币组件回归（无头）：两面静态姿态、play_and_wait 落面/关闭信号、自动隐藏。
# godot --headless -s res://tests/coin.gd

var _fails := 0

func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fails += 1
		push_error("COIN FAIL: " + msg)

func _init() -> void:
	var coin: Control = load("res://scenes/coin_flip.tscn").instantiate()
	root.add_child(coin)
	for i in range(3):
		await process_frame
	_check(not coin.visible, "初始应隐藏")
	_check(coin.get_node_or_null("View") != null, "缺少 3D 视口")
	coin.show_face(CoinVisuals.FACE_FIRST)
	_check(coin.visible, "show_face 应显示")
	_check(coin._face == CoinVisuals.FACE_FIRST, "红面编号")
	_check(not coin.result_label.visible, "静态展示不应显示结果文字")
	# 文字层参照原作「硬币显示」：顶部标题常驻，结果与胶囊副标题落定后才出现
	_check(coin._title != null and coin._title.text == "投掷硬币" and coin._title.visible,
		"顶部标题应为「投掷硬币」")
	_check(not coin._hint_panel.visible, "静态展示不应显示副标题")
	coin._show_result(CoinVisuals.FACE_FIRST, 1.0)
	_check(coin.result_label.text == "先手", "红面结果文字")
	_check(coin._hint.text == "由您先发起攻击", "红面副标题")
	coin._show_result(CoinVisuals.FACE_SECOND, 1.0)
	_check(coin.result_label.text == "后手", "蓝面结果文字")
	_check(coin._hint.text == "由对手先发起攻击", "蓝面副标题")
	# AI 自动对战观战：可用 hint_text 覆盖「您/对手」为蓝方/红方，默认空仍走原文案。
	coin.hint_text = "由蓝方先发起攻击"
	coin._show_result(CoinVisuals.FACE_FIRST, 1.0)
	_check(coin._hint.text == "由蓝方先发起攻击", "自定义蓝方副标题")
	coin.hint_text = "由红方先发起攻击"
	coin._show_result(CoinVisuals.FACE_SECOND, 1.0)
	_check(coin._hint.text == "由红方先发起攻击", "自定义红方副标题")
	coin.result_text = "红方先手"
	coin._show_result(CoinVisuals.FACE_SECOND, 1.0)
	_check(coin.result_label.text == "红方先手", "自定义先手方结果文字")
	coin.hint_text = ""
	coin.result_text = ""
	coin._hide_result()
	var red_rot: float = coin._coin.rotation.x
	coin.show_face(CoinVisuals.FACE_SECOND)
	_check(coin._face == CoinVisuals.FACE_SECOND, "蓝面编号")
	_check(absf(coin._coin.rotation.x - red_rot - PI) < 0.01, "蓝面应比红面多翻 180°")
	var got := [-1, "", false, "", false]
	coin.landed.connect(func(face: int) -> void:
		got[0] = face
		got[1] = coin.result_label.text
		got[2] = coin.result_label.visible
		got[3] = coin._hint.text
		got[4] = coin._hint_panel.visible)
	var ok: bool = await coin.play_and_wait(CoinVisuals.FACE_SECOND, true, 8.0)
	_check(ok, "play_and_wait 应完成")
	_check(got[0] == CoinVisuals.FACE_SECOND, "落面应为蓝面")
	_check(got[1] == "后手", "落面文字应为「后手」")
	_check(got[2], "落面时应显示结果文字")
	_check(got[3] == "由对手先发起攻击", "落面副标题应为「由对手先发起攻击」")
	_check(got[4], "落面时应显示副标题")
	_check(not coin.visible, "自动隐藏后应不可见")
	_check(not coin.result_label.visible, "自动隐藏后结果文字应隐藏")
	_check(not coin.is_busy(), "结束后不应 busy")
	# 跳过：抛掷中途 skip 应立即收层、解除 busy 并发出 closed，不能卡住开局。
	var closed_count := [0]
	coin.closed.connect(func() -> void: closed_count[0] += 1)
	coin.play(CoinVisuals.FACE_FIRST, false, 1.0)
	for i in range(2):
		await process_frame
	coin.skip()
	_check(not coin.visible, "skip 后应隐藏")
	_check(not coin.is_busy(), "skip 后不应 busy")
	_check(closed_count[0] == 1, "skip 应发出 closed")
	coin.queue_free()
	print("COIN OK fails=%d" % _fails)
	quit(0 if _fails == 0 else 1)
