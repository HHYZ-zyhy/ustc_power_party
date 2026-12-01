class_name LanProtocol
extends RefCounted

# 局域网 1v1 协议常量与纯校验。消息通过 LanSession 的可靠 RPC 发送，
# 不直接使用 PacketPeerUDP；端口固定 42420，LAN v1 仅手动输入 IPv4/IPv6 地址。

# 2026-12-01：大厅改为「准备 + 3 秒同步倒计时」，新增 READY/COUNTDOWN 消息；
# 旧客机没有准备握手，直接拒绝，避免一方等待另一方按钮。
# v4：新增战斗内实时选骰预览（SELECTION），用于双方显示对手当前选骰合计。
const VERSION := 4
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
# 注意：Godot/ENet 的 create_client 对带 %zone 的 IPv6 字面量不能建立连接，
# 因此这里不接受作用域后缀；链路本地地址请改用全局 IPv6。
static func normalize_ip(raw: String) -> String:
	var s := raw.strip_edges()
	if s.begins_with("[") and s.ends_with("]"):
		s = s.substr(1, s.length() - 2).strip_edges()
	return s

static func valid_ip(raw: String) -> bool:
	var s := normalize_ip(raw)
	return s != "" and s != "*" and not s.contains("%") and s.is_valid_ip_address()

# 战斗内实时选骰预览：只接受正整数 die.id，去重并限制数量。
# 预览仅用于界面显示，不参与结算；非法项静默丢弃，避免坏包影响对战。
static func valid_preview_ids(ids: Variant, max_count: int = 16) -> Array:
	if typeof(ids) != TYPE_ARRAY:
		return []
	var out: Array = []
	var seen := {}
	for raw in ids:
		if typeof(raw) != TYPE_INT:
			continue
		var id := int(raw)
		if id <= 0 or seen.has(id):
			continue
		seen[id] = true
		out.append(id)
		if out.size() >= max_count:
			break
	return out

static func valid_selection(char_id: String, yc_name: String) -> bool:
	if not GameData.CHARACTERS.has(char_id):
		return false
	var need_yc: bool = int(GameData.CHARACTERS[char_id].yc) > 0
	if yc_name == "":
		# 有曜彩骰的角色必须带一个曜彩；只有化学这类 yc=0 的角色允许空曜彩。
		return not need_yc
	if not GameData.YAOCAI.has(yc_name):
		return false
	return need_yc

# 仅用于协议层/调试的大小检查；快照由 Battle 生成纯数据，不含 Object。
static func payload_bytes(data: Variant) -> int:
	return var_to_bytes(data).size()

static func payload_ok(data: Variant) -> bool:
	return payload_bytes(data) <= MAX_PACKET_BYTES
