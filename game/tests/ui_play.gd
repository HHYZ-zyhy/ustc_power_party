extends SceneTree

# 无头假人测试：实例化战斗场景，模拟人类点击走完整个对局
# godot --headless -s res://tests/ui_play.gd

const UiDriver = preload("res://tests/ui_driver.gd")

func _init() -> void:
	# 只加速演出等待；规则、随机与界面动作不变（与 shot/ui_stress 同一做法）
	Engine.time_scale = 10.0
	GameStateData.char_id = "physics"
	GameStateData.yc_name = "网络渗透"
	var ui: Node = load("res://scenes/battle.tscn").instantiate()
	root.add_child(ui)
	await process_frame   # 等 _ready/@onready 与 Battle.setup 完成
	if ui.battle == null or ui.battle.players.size() != 2:
		print("UI PLAY FAIL 战斗场景初始化失败")
		Engine.time_scale = 1.0
		quit(1)
		return
	var done := false
	for frame in range(60000):
		await process_frame
		if ui.battle.winner >= 0:
			done = true
			break
		UiDriver.click(ui, frame)
	Engine.time_scale = 1.0
	if not done:
		print("UI PLAY TIMEOUT round=", ui.battle.round)
		quit(1)
		return
	print("UI PLAY DONE winner=", ui.battle.winner, " round=", ui.battle.round)
	quit(0)
