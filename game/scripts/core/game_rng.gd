class_name GameRng
extends RefCounted

# 全部随机数经 Crypto 类获得（构思.txt 公平性要求），正式对局与模拟一致
var _crypto: Crypto = Crypto.new()

func randi_range(from: int, to: int) -> int:
	var span := to - from + 1
	if span <= 1:
		return from   # 非法区间/单点直接返回，绝不执行 u % 0
	# 拒绝采样消除模偏差（fz 要求 Crypto 公平性）；极少数落点重抽一次即可。
	const U32 := 4294967296
	var limit := U32 - (U32 % span)
	var u := 0
	while true:
		var bytes: PackedByteArray = _crypto.generate_random_bytes(4)
		u = (bytes[0] << 24) | (bytes[1] << 16) | (bytes[2] << 8) | bytes[3]
		if u < limit:
			break
	return from + (u % span)

func coin_flip() -> int:
	return randi_range(0, 1)
