extends Control

# 选卡界面：1 角色 + 1 曜彩骰（化学与材料科学学院无曜彩骰）
# 初始不选中任何项；选中角色后自动选其推荐曜彩（Excel H 列，仍可手动改选）
# 上一局结束后返回时，从 GameStateData 恢复上次的角色/曜彩选择

var _char_btns := {}
var _yc_btns := {}
var _sel_char: String = ""
var _sel_yc: String = ""
var _starting: bool = false
var _styles: ButtonStyles
var _lan_btn: Button
var _net_bar: Label
var _lan_dim: ColorRect
var _lan_panel: PanelContainer
var _lan_nick: LineEdit
var _lan_addr: LineEdit
var _lan_host_btn: Button
var _lan_join_btn: Button
var _lan_close_btn: Button
var _lan_disconnect_btn: Button
var _lan_status: Label
var _lan_host_hint: Label
var _lan_bound_session: LanSession

@onready var chars_grid: GridContainer = %CharsGrid
@onready var ycs_grid: GridContainer = %YcsGrid
@onready var info_label: RichTextLabel = %InfoLabel
@onready var start_btn: Button = %StartBtn
var glossary: GlossaryPanel

func _pool_text(cfg: Dictionary) -> String:
	var parts: Array = []
	for sides in Die.CHAIN:
		var n: int = int(cfg.pool.get(sides, 0))
		if n <= 0:
			continue
		# SIDES_TEXT 与 Die.CHAIN 同步维护；缺键时回退「N面」，避免新增骰型时选卡页裸下标崩溃
		var side_txt: String = str(GameData.SIDES_TEXT.get(sides, "%d面" % sides))
		parts.append("%s骰×%d" % [side_txt, n])
	return "骰池：%s" % "、".join(parts)

func _atk_text(cfg: Dictionary) -> String:
	return "?" if cfg.atk == 0 else str(cfg.atk)

func _ready() -> void:
	_styles = ButtonStyles.new()
	for id in GameData.CHARACTERS.keys():
		var cfg: Dictionary = GameData.CHARACTERS[id]
		var b := Button.new()
		b.text = "%s\n%d血 攻%s 防%d" % [cfg.name, cfg.hp, _atk_text(cfg), cfg.def]
		b.custom_minimum_size = Vector2(220, 64)
		b.pressed.connect(_on_char.bind(id))
		chars_grid.add_child(b)
		_char_btns[id] = b
	for yc_name in GameData.YAOCAI.keys():
		var b := Button.new()
		b.text = yc_name
		b.custom_minimum_size = Vector2(120, 40)
		b.pressed.connect(_on_yc.bind(yc_name))
		ycs_grid.add_child(b)
		_yc_btns[yc_name] = b
	start_btn.pressed.connect(_on_start)
	glossary = GlossaryPanel.new()
	add_child(glossary)
	info_label.meta_clicked.connect(func(meta: Variant) -> void: glossary.open(str(meta)))
	_build_lan_ui()
	# 从上一局返回时恢复上次选择；首次启动 GameStateData 为空，保持未选中角色/曜彩
	if GameStateData.char_id != "" and GameData.CHARACTERS.has(GameStateData.char_id):
		_sel_char = GameStateData.char_id
		var cfg: Dictionary = GameData.CHARACTERS[_sel_char]
		_sel_yc = GameStateData.yc_name
		if cfg.yc == 0:
			_sel_yc = ""
		elif not GameData.YAOCAI.has(_sel_yc):
			_sel_yc = str(cfg.yc_reco)
	_refresh_chars()
	_refresh_yc()
	_update_info()
	var s: LanSession = LanSession.current
	if s != null and is_instance_valid(s) and s.role != "":
		_bind_lan_session(s)
		s.enter_lobby()
		_update_lan_controls()
		_sync_local_selection()

func _refresh_chars() -> void:
	for k in _char_btns:
		_styles.apply(_char_btns[k], _sel_char != "" and k == _sel_char)

func _on_char(id: String) -> void:
	if id == _sel_char:
		return   # 重复点击已选角色不重置手动改选的曜彩
	if not GameData.CHARACTERS.has(id):
		return
	_sel_char = id
	var cfg: Dictionary = GameData.CHARACTERS[id]
	# 用户要求：选中角色即自动选其推荐曜彩（化学无曜彩则为空；之后仍可手动改选）
	_sel_yc = "" if cfg.yc == 0 else str(cfg.yc_reco)
	_refresh_chars()
	_refresh_yc()
	_update_info()
	_sync_local_selection()

func _on_yc(yc_name: String) -> void:
	if _sel_char == "" or not GameData.CHARACTERS.has(_sel_char):
		return
	if int(GameData.CHARACTERS[_sel_char].yc) == 0:
		return
	if not GameData.YAOCAI.has(yc_name):
		return
	_sel_yc = yc_name
	_refresh_yc()
	_update_info()
	_sync_local_selection()

func _refresh_yc() -> void:
	var cfg: Dictionary = GameData.CHARACTERS.get(_sel_char, {})
	var no_char: bool = cfg.is_empty()
	var disabled: bool = no_char or cfg.yc == 0
	var reco: String = "" if no_char else str(cfg.yc_reco)
	for k in _yc_btns:
		var b: Button = _yc_btns[k]
		b.disabled = disabled
		b.text = ("★ %s" % k) if (not no_char and k == reco) else k
		b.tooltip_text = ("本角色推荐曜彩骰（Excel H 列推荐，不强制）" if (not no_char and k == reco) else "")
		var selected: bool = not no_char and _sel_yc != "" and k == _sel_yc
		_styles.apply(b, selected, disabled, not no_char and k == reco)

# Excel H 列推荐（gamedata.yc_reco）：仅展示给玩家参考，不强制
func _reco_line(cfg: Dictionary) -> String:
	if cfg.yc_reco == "":
		return "推荐曜彩骰：无（本院系无曜彩骰）"
	return "推荐曜彩骰：★%s（不强制）" % cfg.yc_reco

func _can_start() -> bool:
	if _sel_char == "" or not GameData.CHARACTERS.has(_sel_char):
		return false
	var cfg: Dictionary = GameData.CHARACTERS[_sel_char]
	if int(cfg.yc) == 0:
		return true
	return _sel_yc != "" and GameData.YAOCAI.has(_sel_yc)

func _update_info() -> void:
	start_btn.disabled = not _can_start()
	_styles.apply_primary(start_btn, not start_btn.disabled)
	if _sel_char == "" or not GameData.CHARACTERS.has(_sel_char):
		info_label.text = (GlossaryPanel.kw_bbcode("请选择角色。\n选中角色后会自动选择该角色的推荐曜彩骰，可再手动更改。"))
		_update_lan_controls()
		return
	var cfg: Dictionary = GameData.CHARACTERS[_sel_char]
	var head := "已选：%s\n%s\n%s\n%s" % [cfg.name, _pool_text(cfg), cfg.intro, _reco_line(cfg)]
	if _sel_yc == "" or not GameData.YAOCAI.has(_sel_yc):
		info_label.text = (GlossaryPanel.kw_bbcode(head + "\n曜彩骰：无"))
	else:
		info_label.text = (GlossaryPanel.kw_bbcode(head + "\n曜彩骰：%s（%d 次/局）\n%s" % [_sel_yc, cfg.yc, GameData.YAOCAI[_sel_yc].intro]))
	_update_lan_controls()

func _build_lan_ui() -> void:
	var box: VBoxContainer = start_btn.get_parent()
	_net_bar = Label.new()
	_net_bar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_net_bar.add_theme_font_size_override("font_size", 22)
	_net_bar.add_theme_color_override("font_color", ButtonStyles.GOLD)
	_net_bar.visible = false
	box.add_child(_net_bar)
	box.move_child(_net_bar, start_btn.get_index())

	_lan_btn = Button.new()
	_lan_btn.text = "局域网联机"
	_lan_btn.custom_minimum_size = Vector2(0, 48)
	_lan_btn.pressed.connect(_open_lan_panel)
	_styles.apply(_lan_btn, false)
	box.add_child(_lan_btn)

	_lan_dim = ColorRect.new()
	_lan_dim.color = Color(0.0, 0.0, 0.0, 0.66)
	_lan_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lan_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_lan_dim.visible = false
	add_child(_lan_dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lan_dim.add_child(center)
	_lan_panel = PanelContainer.new()
	_lan_panel.custom_minimum_size = Vector2(640, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.14, 0.18, 1.0)
	sb.border_color = Color(0.45, 0.48, 0.55)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 28.0
	sb.content_margin_right = 28.0
	sb.content_margin_top = 22.0
	sb.content_margin_bottom = 22.0
	_lan_panel.add_theme_stylebox_override("panel", sb)
	center.add_child(_lan_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_lan_panel.add_child(v)
	var title := Label.new()
	title.text = "局域网联机"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	v.add_child(title)

	_lan_nick = LineEdit.new()
	_lan_nick.placeholder_text = "昵称（1–16 字符）"
	_lan_nick.max_length = LanProtocol.NICK_MAX
	_lan_nick.text = LanProtocol.DEFAULT_NICK
	_lan_addr = LineEdit.new()
	_lan_addr.placeholder_text = "主机地址，例如 192.168.1.10 或 ::1"
	_lan_addr.max_length = 64
	v.add_child(_make_lan_row("昵称", _lan_nick))
	v.add_child(_make_lan_row("主机地址", _lan_addr))

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	_lan_host_btn = Button.new()
	_lan_host_btn.text = "作为主机"
	_lan_host_btn.custom_minimum_size = Vector2(0, 44)
	_lan_host_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lan_host_btn.pressed.connect(_on_lan_host)
	_styles.apply_primary(_lan_host_btn, true)
	_lan_join_btn = Button.new()
	_lan_join_btn.text = "加入主机"
	_lan_join_btn.custom_minimum_size = Vector2(0, 44)
	_lan_join_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lan_join_btn.pressed.connect(_on_lan_join)
	_styles.apply(_lan_join_btn, false)
	_lan_close_btn = Button.new()
	_lan_close_btn.text = "关闭"
	_lan_close_btn.custom_minimum_size = Vector2(100, 44)
	_lan_close_btn.pressed.connect(_close_lan_panel)
	_styles.apply(_lan_close_btn, false)
	_lan_disconnect_btn = Button.new()
	_lan_disconnect_btn.text = "断开联机"
	_lan_disconnect_btn.custom_minimum_size = Vector2(120, 44)
	_lan_disconnect_btn.visible = false
	_lan_disconnect_btn.pressed.connect(_on_lan_disconnect)
	_styles.apply(_lan_disconnect_btn, false)
	h.add_child(_lan_host_btn)
	h.add_child(_lan_join_btn)
	h.add_child(_lan_close_btn)
	h.add_child(_lan_disconnect_btn)
	v.add_child(h)

	_lan_status = Label.new()
	_lan_status.text = "未连接"
	_lan_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lan_status.custom_minimum_size = Vector2(0, 48)
	v.add_child(_lan_status)
	_lan_host_hint = Label.new()
	_lan_host_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lan_host_hint.add_theme_color_override("font_color", Color(0.72, 0.75, 0.82))
	v.add_child(_lan_host_hint)

func _make_lan_row(text: String, edit: LineEdit) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var lab := Label.new()
	lab.text = text
	lab.custom_minimum_size = Vector2(90, 0)
	row.add_child(lab)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(edit)
	return row

func _open_lan_panel() -> void:
	var s: LanSession = LanSession.current
	if s != null and is_instance_valid(s) and s.role != "":
		_lan_status.text = s.status_text()
		# 重新打开浮层时恢复主机地址提示；否则关闭面板后客人就看不到可输入的 IP。
		_lan_host_hint.text = _host_addresses_text() if s.is_host() else ""
	else:
		_lan_status.text = "输入昵称；作为主机等待客机，或填写主机地址加入。"
		_lan_host_hint.text = ""
		_lan_nick.text = LanProtocol.DEFAULT_NICK if _lan_nick.text.strip_edges() == "" else _lan_nick.text
		_lan_addr.text = "127.0.0.1" if _lan_addr.text.strip_edges() == "" else _lan_addr.text
	_lan_dim.visible = true
	_lan_nick.grab_focus()

func _close_lan_panel() -> void:
	_lan_dim.visible = false

func _on_lan_disconnect() -> void:
	_starting = false
	var s: LanSession = LanSession.current
	if s != null and is_instance_valid(s):
		s.close_session("已断开联机")
	_lan_bound_session = null
	_lan_host_hint.text = ""
	if _lan_status != null:
		_lan_status.text = "已断开联机"
	_update_lan_controls()

func _ensure_lan_session() -> LanSession:
	var s: LanSession = LanSession.current
	if s != null and is_instance_valid(s):
		if s.role != "" and not s.finished:
			_lan_status.text = "已有联机会话；请先断开或等待它结束。"
			return null
		# 对局已结束/连接已断：允许从选卡页重新建立会话，不要被旧 session 卡住。
		s.close_session()
		_lan_bound_session = null
	s = LanSession.ensure_current(get_tree())
	_bind_lan_session(s)
	return s

func _on_lan_host() -> void:
	if _starting:
		return
	var s := _ensure_lan_session()
	if s == null:
		return
	var err := s.host_game(_lan_nick.text)
	if err != "":
		_lan_status.text = err
		return
	_lan_status.text = s.status_text()
	_lan_host_hint.text = _host_addresses_text()

func _on_lan_join() -> void:
	if _starting:
		return
	var s := _ensure_lan_session()
	if s == null:
		return
	var err := s.join_game(_lan_nick.text, _lan_addr.text)
	if err != "":
		_lan_status.text = err
		return
	_lan_status.text = s.status_text()
	_lan_host_hint.text = ""

func _host_addresses_text() -> String:
	var v4: Array = []
	var v6: Array = []
	for a in IP.get_local_addresses():
		var text: String = str(a)
		if ":" in text:
			v6.append(text)
		else:
			v4.append(text)
	var lines: Array = ["把下面的地址告诉客机（端口固定 %d）：" % LanProtocol.PORT]
	if v4.size() > 0:
		lines.append("IPv4：%s" % "、".join(v4))
	if v6.size() > 0:
		lines.append("IPv6：%s" % "、".join(v6))
	return "\n".join(lines)

func _bind_lan_session(s: LanSession) -> void:
	if _lan_bound_session == s:
		return
	_lan_bound_session = s
	s.status_changed.connect(_on_lan_status)
	s.peer_ready.connect(_on_lan_peer_ready)
	s.lobby_changed.connect(_on_lan_lobby_changed)
	s.game_start.connect(_on_lan_game_start)
	s.session_ended.connect(_on_lan_session_ended)
	s.connection_failed.connect(_on_lan_connection_failed)

func _on_lan_status(text: String) -> void:
	if _lan_status != null:
		_lan_status.text = text
	_update_lan_controls()

func _on_lan_peer_ready() -> void:
	_close_lan_panel()
	var s: LanSession = LanSession.current
	if s != null and is_instance_valid(s):
		s.enter_lobby()
	_sync_local_selection()
	_update_lan_controls()

func _on_lan_lobby_changed() -> void:
	_update_lan_controls()

func _on_lan_game_start(payload: Dictionary) -> void:
	_starting = true
	var s: LanSession = LanSession.current
	if s == null or not is_instance_valid(s):
		_starting = false
		return
	var i: int = int(s.local_index)
	var chars: Array = payload.get("char_ids", [])
	var ycs: Array = payload.get("yc_names", [])
	if i < 0 or i >= chars.size() or i >= ycs.size():
		_starting = false
		_lan_status.text = "开局数据无效"
		return
	GameStateData.char_id = str(chars[i])
	GameStateData.yc_name = str(ycs[i])
	var err := get_tree().change_scene_to_file("res://scenes/battle.tscn")
	if err != OK:
		_starting = false
		_lan_status.text = "进入战斗失败（错误码 %d）" % err

func _on_lan_session_ended(reason: String, _local_winner: int) -> void:
	var was_starting := _starting
	_starting = false
	if _lan_status != null:
		_lan_status.text = reason
	# 选卡页里的断线/联机结束已经没有可继续的会话：直接清掉，恢复单机/重新建房入口。
	# 正在切进战斗（_starting）时不关，让战斗界面按“结果先于场景到达”补放终局。
	var s: LanSession = LanSession.current
	if not was_starting and s != null and is_instance_valid(s) and s._ended:
		s.close_session()
		_lan_bound_session = null
	_update_lan_controls()

func _on_lan_connection_failed(reason: String) -> void:
	_starting = false
	if _lan_status != null:
		_lan_status.text = reason
	_update_lan_controls()

func _update_lan_controls() -> void:
	if _net_bar == null:
		return
	var s: LanSession = LanSession.current
	if s == null or not is_instance_valid(s) or s.role == "":
		_net_bar.visible = false
		if _lan_disconnect_btn != null:
			_lan_disconnect_btn.visible = false
		if not _starting:
			start_btn.text = "开始对局"
			# 断线/连接失败后会话已清空：必须恢复单机开始按钮的可用状态，
			# 否则会停在联机等待时的 disabled=true，用户只能通过重选角色绕开。
			start_btn.disabled = not _can_start()
			_styles.apply_primary(start_btn, not start_btn.disabled)
		return
	_net_bar.visible = true
	if _lan_disconnect_btn != null:
		_lan_disconnect_btn.visible = true
	var remote_state: String = "已就绪" if s.remote_ready() else "选择中"
	_net_bar.text = "联机｜%s：%s　对手：%s（%s）" % [
		s.role_text(), s.local_nick, s.remote_nick, remote_state]
	if s.is_host():
		start_btn.text = "开始对局（主机）" if s.can_host_start() else ("等待客机返回…" if s.both_ready() else "等待客机选角…")
		start_btn.disabled = not (s.can_host_start() and _can_start())
	else:
		start_btn.text = "等待主机开始"
		start_btn.disabled = true
	_styles.apply_primary(start_btn, not start_btn.disabled)

func _sync_local_selection() -> void:
	var s: LanSession = LanSession.current
	if s == null or not is_instance_valid(s) or s.role == "":
		return
	if not _can_start():
		return
	s.set_local_selection(_sel_char, _sel_yc)

func _on_start() -> void:
	if _starting or not _can_start():
		return
	var s: LanSession = LanSession.current
	if s != null and is_instance_valid(s) and s.role != "":
		if not s.is_host() or not s.can_host_start():
			return
		_starting = true
		start_btn.disabled = true
		var err := s.host_start()
		if err != "":
			_starting = false
			start_btn.disabled = false
			_lan_status.text = err
			_update_lan_controls()
		return
	_starting = true
	start_btn.disabled = true
	GameStateData.char_id = _sel_char
	GameStateData.yc_name = _sel_yc
	var err: int = get_tree().change_scene_to_file("res://scenes/battle.tscn")
	if err != OK:
		_starting = false
		start_btn.disabled = false
		info_label.text = "[center]进入战斗失败（错误码 %d），请重试[/center]" % err
