extends RefCounted

# 仅用于测试动作选择的确定性 LCG（不是游戏随机数；游戏掷骰仍走 GameRng/Crypto）。
# soak/fuzz 共用，避免两份完全相同的实现漂移。

var _s: int

func _init(seed: int) -> void:
	_s = seed

func next(n: int) -> int:
	if n <= 0:
		return 0
	_s = (_s * 1103515245 + 12345) & 0x7fffffff
	return (_s >> 8) % n
