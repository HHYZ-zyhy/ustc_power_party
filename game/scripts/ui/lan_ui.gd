class_name LanUi
extends RefCounted

# 局域网 UI 共用文案：主机地址列表在起始页与选卡页保持一致。
# 纯展示，不包含连接状态或 RPC 逻辑。

static func _is_loopback_v6(text: String) -> bool:
	# IP.get_local_addresses() 可能把 ::1 返回成展开形式 0:0:0:0:0:0:0:1。
	return text == "::1" or text == "0:0:0:0:0:0:0:1"

static func _is_public_v6(text: String) -> bool:
	# 公网 IPv6 属于 2000::/3；其余 fd00::/7（VPN/ULA）单独列出，避免被当成公网地址。
	var first: String = text.get_slice(":", 0)
	if first == "" or not first.is_valid_hex_number():
		return false
	var n: int = first.hex_to_int()
	return n >= 0x2000 and n <= 0x3fff

static func _addr_line(text: String, iface: String) -> String:
	return "  %s（%s）" % [text, iface] if iface != "" else "  %s" % text

static func host_addresses_text() -> String:
	var v4: Array = []
	var v6_public: Array = []
	var v6_other: Array = []
	var v6_link: Array = []
	var seen := {}

	var ifaces: Array = IP.get_local_interfaces()
	if ifaces.is_empty():
		# 极端平台兜底：拿不到网卡名时仍按地址类型分组显示。
		for a in IP.get_local_addresses():
			ifaces.append({"friendly": "", "addresses": [str(a)]})
	for item in ifaces:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var info: Dictionary = item
		var iface := str(info.get("friendly", info.get("name", ""))).strip_edges()
		var addrs: Variant = info.get("addresses", [])
		# Godot 当前返回 Array[String]；部分平台/版本可能给 PackedStringArray，一并兼容。
		if typeof(addrs) != TYPE_ARRAY and typeof(addrs) != TYPE_PACKED_STRING_ARRAY:
			continue
		for a in addrs:
			var text := str(a).strip_edges()
			if text == "" or seen.has(text):
				continue
			seen[text] = true
			if ":" in text:
				if _is_loopback_v6(text):
					continue
				if text.begins_with("fe80:"):
					v6_link.append(_addr_line(text, iface))
				elif _is_public_v6(text):
					v6_public.append(_addr_line(text, iface))
				else:
					v6_other.append(_addr_line(text, iface))
			elif text != "0.0.0.0" and not text.begins_with("127.") \
					and not text.begins_with("169.254."):
				v4.append(_addr_line(text, iface))

	var lines: Array = [
		"把下面任意一个地址告诉客机（端口固定 %d）：" % LanProtocol.PORT,
		"本机双窗测试：127.0.0.1 或 [::1]",
	]
	if v4.is_empty():
		lines.append("IPv4（局域网）：无")
	else:
		lines.append("IPv4（局域网）：")
		lines.append_array(v4)
	if v6_public.is_empty():
		lines.append("公网 IPv6：无（需系统/路由器启用 IPv6）")
	else:
		lines.append("公网 IPv6：")
		lines.append_array(v6_public)
	if not v6_other.is_empty():
		lines.append("其他 IPv6（VPN/内网）：")
		lines.append_array(v6_other)
	if not v6_link.is_empty():
		lines.append("链路本地 IPv6（带 %%zone 的写法本版本不支持；跨机请优先用上方公网 IPv6）：")
		lines.append_array(v6_link)
	return "\n".join(lines)
