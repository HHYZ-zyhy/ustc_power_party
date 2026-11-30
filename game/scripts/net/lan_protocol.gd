class_name LanProtocol
extends RefCounted

# 局域网 1v1 协议常量与纯校验。消息通过 LanSession 的可靠 RPC 发送，
# 不直接使用 PacketPeerUDP；端口固定 42420，v1 仅手动输入 IPv4/IPv6 地址。

const VERSION := 1
const PORT := 42420
const MAX_PACKET_BYTES := 65536
const DEFAULT_NICK := "玩家"
const NICK_MAX := 16

const ACTION_YAOCAI := "use_yaocai"
const ACTION_REROLL := "reroll"
const ACTION_COMMIT := "commit"

static func normalize_nickname(raw: String) -> String:
	var s := raw.strip_edges()
	if s == "":
		return DEFAULT_NICK
	return s

static func valid_nickname(raw: String) -> bool:
	var s := raw.strip_edges()
	return s.length() >= 1 and s.length() <= NICK_MAX

# 手动输入地址：去掉 IPv6 方括号，拒绝空值；主机的 "*" 只用于 ENet 绑定，不作为客户端地址。
static func normalize_ip(raw: String) -> String:
	var s := raw.strip_edges()
	if s.begins_with("[") and s.ends_with("]"):
		s = s.substr(1, s.length() - 2).strip_edges()
	return s

static func valid_ip(raw: String) -> bool:
	var s := normalize_ip(raw)
	return s != "" and s != "*" and s.is_valid_ip_address()

static func valid_selection(char_id: String, yc_name: String) -> bool:
	if not GameData.CHARACTERS.has(char_id):
		return false
	if yc_name == "":
		return true
	if not GameData.YAOCAI.has(yc_name):
		return false
	return int(GameData.CHARACTERS[char_id].yc) > 0

# 仅用于协议层/调试的大小检查；快照由 Battle 生成纯数据，不含 Object。
static func payload_bytes(data: Variant) -> int:
	return var_to_bytes(data).size()

static func payload_ok(data: Variant) -> bool:
	return payload_bytes(data) <= MAX_PACKET_BYTES
