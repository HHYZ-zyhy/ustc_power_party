extends Control

# 战斗界面：PVE 人类 = 玩家0、AI = 玩家1；LAN 主机 = 玩家0、客机 = 玩家1（客机视图置换后本地恒为 0）。
# 异步编排 Battle 的分步 API；LAN 客机不跑权威结算，只应用主机快照。

# 血条飘字的视觉参数集中定义，单机/LAN 主机/LAN 客机共用同一套字号与节奏。
const HP_DAMAGE_COLOR := Color(1.0, 0.2, 0.15)
const HP_DAMAGE_FLASH := Color(1.0, 0.25, 0.2)
const HP_HEAL_COLOR := Color(0.35, 0.78, 1.0)
const HP_FLOAT_FONT_SIZE := 52
const HP_FLOAT_FONT_SIZE_KIND := 44
const HP_FLOAT_FONT_SIZE_ENEMY := 30
const HP_FLOAT_LIFE := 1.4
const HP_FLOAT_RISE := 72.0
const HP_FLOAT_STACK_Y := 60.0
const HP_FLOAT_STACK_X := 110.0
const HP_FLOAT_TOP_MARGIN := 4.0
const HP_FLOAT_OUTLINE := 8
const HP_FLASH_IN := 0.15
const HP_FLASH_OUT := 0.45

var battle: Battle
var rng: GameRng
var ai: AIController
var _phase: String = ""
var _human_active: bool = false
var _active_idx: int = -1   # 当前正在选骰的一方：0=我方，1=对方，-1=无人选骰
var _sel: Array = []
var _need: int = 0
var _en_rolled: bool = false
var _en_committed: bool = false
var _phase_done: bool = false   # 人类阶段是否已成功确认（_on_confirm 置 true）
var _roll_done: bool = false    # 当前投骰演出是否已收到 finished（看门狗用）
var _roll_cb: Callable         # 当前投骰的 finished 回调（超时/重入时断开，防串台）
var _leaving: bool = false      # 防止总结页重复切场景
# 中心合计隐藏分两个原因，避免「动画结束」把结算/终局的隐藏状态错误恢复：
#   _sum_anim_hidden  = 投骰/重投/曜彩 3D 演出期间
#   _sum_phase_hidden = 结算/终局/超时/断线等非选骰阶段
var _sum_anim_hidden: bool = false
var _sum_phase_hidden: bool = false
var _sum_hidden: bool = false   # 派生缓存 = 上面任一为真
var _enemy_live_ids: Array = [] # LAN 对手当前实时选骰（die.id；仅显示，不参与结算）
var _lan_cur_phase: String = "" # 当前阶段（attack/defense，用于拒绝过期选骰预览）
# 拖拽选骰：按住左键从左/右滑过多个骰子，按首个骰子的原状态统一选择或取消。
var _drag_active: bool = false
var _drag_select: bool = true
var _drag_start: Die
var _drag_moved: bool = false
var _drag_touched := {}
var _drag_suppress_die: Die
var _drag_suppress_until: int = 0
var _lan: LanSession
var _lan_host: bool = false
var _lan_view_idx: int = 0
var _lan_local_idx: int = 0
var _lan_revision: int = 0
var _lan_remote_actions: Array = []
var _lan_last_action_seq: int = 0
var _lan_action_pending: bool = false
var _lan_pending_seq: int = 0
var _lan_pending_kind: String = ""
var _lan_phase_pending: String = ""
var _lan_human_deadline_ms: int = 0
var _lan_end_reason: String = ""
var _lan_force_end: bool = false
var _lan_first_snapshot: bool = true
var _lan_boot_rev: int = -1          # 已尝试恢复过的开局快照 revision（坏快照不逐帧重试）
var _lan_restore_fails: int = 0      # 连续快照恢复失败次数（防御性：坏包不能静默卡死）
var _lan_anim_queue: Array = []   # 客机待播放的动画：[{kind, idx, ids, quick}]
var _lan_animating: bool = false
var _lan_result_pending: bool = false
var _lan_result_seen: bool = false
var _mode_label: Label
var _rematch_btn: Button
var _rematch_pending: bool = false
var _gauntlet_mode: bool = false
var _gauntlet_result_recorded: bool = false
var lan_action_timeout_ms: int = 60000

@onready var enemy_name: Label = %EnemyName
@onready var enemy_hp: Label = %EnemyHp
@onready var enemy_hp_bar: ProgressBar = %EnemyHpBar
@onready var enemy_yc: Label = %EnemyYc
@onready var enemy_status: RichTextLabel = %EnemyStatus
@onready var enemy_passive: RichTextLabel = %EnemyPassive
@onready var enemy_dice: GridContainer = %EnemyDice
@onready var enemy_dice_label: Label = %EnemyDiceLabel
@onready var enemy_dice_block: VBoxContainer = %EnemyDiceBlock
@onready var enemy_dice_head: HBoxContainer = %EnemyDiceHead
@onready var enemy_dice_total: Label = %EnemyDiceTotal
@onready var enemy_bar: PanelContainer = $EnemyBar
@onready var player_bar: PanelContainer = $PlayerBar
@onready var banner: Label = %Banner
@onready var big: Label = %Big
@onready var sel_sum: Control = %SelSum
@onready var sel_sum_ring: Panel = %SelSumRing
@onready var sel_sum_value: Label = %SelSumValue
@onready var sel_sum_title: Label = %SelSumTitle
@onready var player_dice_block: VBoxContainer = %PlayerDiceBlock
@onready var player_dice: GridContainer = %PlayerDice
@onready var player_dice_total: Label = %PlayerDiceTotal
@onready var player_dice_label: Label = %PlayerDiceLabel
@onready var info_label: RichTextLabel = %InfoLabel
@onready var player_passive: RichTextLabel = %PlayerPassive
@onready var player_name: Label = %PlayerName
@onready var player_hp: Label = %PlayerHp
@onready var player_hp_bar: ProgressBar = %PlayerHpBar
@onready var player_yc: Label = %PlayerYc
@onready var player_status: RichTextLabel = %PlayerStatus
@onready var dice_row: HBoxContainer = %DiceRow
@onready var dice_tip: Label = %DiceTip
@onready var btn_yc: Button = %BtnYc
@onready var btn_reroll: Button = %BtnReroll
@onready var btn_confirm: Button = %BtnConfirm
@onready var log_line: Label = %LogLine
@onready var round_label: Label = %RoundLabel
@onready var yc_dim: ColorRect = %YcDim
@onready var yc_popup: PanelContainer = %YcPopup
@onready var yc_title: Label = %YcTitle
@onready var yc_intro: RichTextLabel = %YcIntro
@onready var yc_faces: GridContainer = %YcFaces
@onready var yc_uses: Label = %YcUses
@onready var yc_use_btn: Button = %YcUseBtn
@onready var yc_close_btn: Button = %YcCloseBtn
@onready var roll_view: SubViewportContainer = %RollView
@onready var summary_view: Control = %SummaryView
@onready var sum_panel: PanelContainer = %SumPanel
@onready var sum_title: Label = %SumTitle
@onready var sum_stats: RichTextLabel = %SumStats
@onready var sum_btn: Button = %SumBtn
var roller: Node
var glossary: GlossaryPanel
var _badge_atk := {}   # idx -> Label：攻等级徽章（被动改等级后需随 refresh 更新）
var _badge_def := {}   # idx -> Label：防等级徽章
var _hit_seen: int = 0 # battle.hits 已消费到的位置（每次掉血只飘一次字/闪一次红）
var _heal_seen: int = 0 # battle.heals 已消费到的位置（每次回血只飘一次蓝色 +N）
var _die_views := {}   # Die -> DieView：玩家候选行池化，避免每次 refresh 重建 SubViewport
var _enemy_views := {} # Die -> DieView：敌方骰块（信息条框外）缩小行池化
var _player_views := {} # Die -> DieView：我方已选骰块（右下，与敌方骰块中心对称）池化
var _sum_style_own: StyleBoxFlat
var _sum_style_enemy: StyleBoxFlat
var _sum_side: int = -1   # 当前中心圆环阵营：0=我方、1=对方；-1=尚未套过样式
var _tip_state: int = -1   # 选骰提示颜色态：-1 未知 / 0 未选够 / 1 已选够
var _preview_lit: int = -1 # 预期效果行颜色态：-1 未知 / 0 无效果 / 1 有效果
var _primary: ButtonStyles

func _ready() -> void:
	# 拖拽兜底只在按住左键期间需要；平时关闭 _process，避免每帧空转。
	set_process(false)
	rng = GameRng.new()
	ai = AIController.new()
	battle = Battle.new()
	_lan = LanSession.current
	# 以“会话已开局”而不是 game_active 判断：若主机在客机战斗场景加载完成前就
	# 结束/掉线，game_active 已变 false，但客机仍必须进入联机终局，不能误开一局 PVE。
	var lan_mode: bool = _lan != null and is_instance_valid(_lan) and _lan.role != "" \
		and not _lan.start_payload.is_empty()
	if lan_mode:
		if not _prepare_lan_battle():
			_fail_to_select("联机战斗初始化失败，正在返回选卡")
			return
	else:
		_lan = null
		# 直接运行 battle.tscn 调试时没有选卡结果：统一校验/回退（非法角色→physics，非法曜彩→推荐）
		GameStateData.sanitize()
		_gauntlet_mode = GameStateData.gauntlet_active
		if _gauntlet_mode:
			if not _setup_gauntlet_battle():
				_fail_to_select("单挑中科大初始化失败：挑战数据无效，正在返回选卡")
				return
		else:
			var ids: Array = GameData.CHARACTERS.keys()
			if ids.is_empty():
				_fail_to_select("战斗初始化失败：角色数据为空，正在返回选卡")
				return
			var others: Array = ids.duplicate()
			others.erase(GameStateData.char_id)
			# 只有一个角色时允许镜像对局，避免 randi_range(0, -1) 越界
			var ai_id: String = GameStateData.char_id
			if not others.is_empty():
				ai_id = str(others[rng.randi_range(0, others.size() - 1)])
			var ai_cfg: Dictionary = GameData.CHARACTERS[ai_id]
			var yc_keys: Array = GameData.YAOCAI.keys()
			var ai_yc: String = ""
			if int(ai_cfg.yc) > 0 and not yc_keys.is_empty():
				ai_yc = str(yc_keys[rng.randi_range(0, yc_keys.size() - 1)])
			if not battle.setup([GameStateData.char_id, ai_id], [GameStateData.yc_name, ai_yc], rng):
				_fail_to_select("战斗初始化失败：角色/曜彩配置非法，正在返回选卡")
				return
	_hit_seen = 0
	_heal_seen = 0
	btn_yc.pressed.connect(_on_yc)
	btn_reroll.pressed.connect(_on_reroll)
	btn_confirm.pressed.connect(_on_confirm)
	yc_use_btn.pressed.connect(_on_yc_use)
	yc_close_btn.pressed.connect(_on_yc_close)
	yc_dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed \
				and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_hide_yc_popup())
	glossary = GlossaryPanel.new()
	add_child(glossary)
	for r in [info_label, enemy_status, player_status, enemy_passive, player_passive, yc_intro, sum_stats]:
		r.meta_clicked.connect(_on_kw_meta)
	roller = get_node("RollView/SubViewport/DiceRoll")
	_style_hp_bar(enemy_hp_bar)
	_style_hp_bar(player_hp_bar)
	_pad_info_bar(enemy_bar)
	_pad_info_bar(player_bar)
	# 中心合计圆环按当前选骰方换色：我方蓝、敌方红。复制场景里已有的蓝环样式，
	# 避免在脚本里重复定义一套 StyleBox 的圆角/描边参数。
	var base_ring: StyleBox = sel_sum_ring.get_theme_stylebox("panel")
	if base_ring is StyleBoxFlat:
		_sum_style_own = (base_ring as StyleBoxFlat).duplicate()
		_sum_style_enemy = (base_ring as StyleBoxFlat).duplicate()
		_sum_style_enemy.bg_color = Color(0.094, 0.031, 0.055, 0.82)
		_sum_style_enemy.border_color = Color(SUM_ENEMY_COLOR.r, SUM_ENEMY_COLOR.g, SUM_ENEMY_COLOR.b, 0.85)
		_sum_style_enemy.shadow_color = Color(SUM_ENEMY_COLOR.r, SUM_ENEMY_COLOR.g, SUM_ENEMY_COLOR.b, 0.25)
	_primary = ButtonStyles.new()
	_primary.apply_primary(sum_btn, true)
	_rematch_btn = Button.new()
	_rematch_btn.text = "再来一局"
	_rematch_btn.custom_minimum_size = Vector2(0, 64)
	_rematch_btn.visible = false
	_rematch_btn.pressed.connect(_on_rematch)
	sum_btn.get_parent().add_child(_rematch_btn)
	_primary.apply(_rematch_btn, false)
	sum_stats.add_theme_constant_override("table_h_separation", 32)
	sum_stats.add_theme_constant_override("table_v_separation", 10)
	sum_stats.add_theme_constant_override("line_separation", 3)
	get_viewport().size_changed.connect(func() -> void:
		_fit_yc_popup()
		_fit_sum_panel())
	_fit_yc_popup()
	_fit_sum_panel()
	_setup_mode_ui()
	if battle.players.size() == 2:
		_refresh_static()
	_reconcile_lan_finished()
	# 客机 UI 完全就绪后再通知主机开局，确保第一段投骰动画不会早于
	# snapshot_received 绑定而丢失（否则两端动画数量会不一致）。
	if _lan != null and not _lan_host:
		_lan.send_battle_ready()
	_run()

# 初始化失败（角色表为空/Battle.setup 拒绝）：不能停在无响应的战斗界面；
# 先显示原因，下一帧回选卡页（_ready 内直接切场景会释放当前节点，故延迟一帧）
func _fail_to_select(msg: String) -> void:
	push_error("battle_ui: " + msg)
	banner.text = msg
	big.text = ""
	if _gauntlet_mode:
		GameStateData.clear_gauntlet()
	# 联机初始化失败时不能让对端继续等一个不存在的战斗场景：结束会话后回选卡。
	if _lan != null and is_instance_valid(_lan):
		_lan.close_session()
		_lan = null
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var err: int = get_tree().change_scene_to_file("res://scenes/select.tscn")
	if err != OK:
		banner.text = "返回选卡失败（错误码 %d）" % err

# 单挑中科大：对手顺序与 AI 曜彩都由选卡页/GameStateData 固定，战斗页只按当前下标
# 取对手；AI 使用该学院的推荐曜彩，玩家保持本轮选定的角色/曜彩（每场 Battle.setup 满血）。
func _setup_gauntlet_battle() -> bool:
	# 挑战进度是权威来源；不要依赖可能被调试/外部改写的 char_id/yc_name。
	if not GameStateData.gauntlet_is_valid():
		return false
	var player_id := GameStateData.gauntlet_char_id
	var player_yc := GameStateData.gauntlet_yc_name
	var opp_id := GameStateData.gauntlet_current_opponent()
	if opp_id == "" or opp_id == player_id:
		return false
	var cfg: Dictionary = GameData.CHARACTERS.get(opp_id, {})
	if cfg.is_empty():
		return false
	var opp_yc := ""
	if int(cfg.get("yc", 0)) > 0:
		opp_yc = str(cfg.get("yc_reco", ""))
		if opp_yc == "" or not GameData.YAOCAI.has(opp_yc):
			return false
	return battle.setup([player_id, opp_id], [player_yc, opp_yc], rng)

func _prepare_lan_battle() -> bool:
	_lan_host = _lan.is_host()
	_lan_local_idx = int(_lan.local_index)
	_lan_view_idx = 0 if _lan_host else 1
	_lan.action_received.connect(_on_lan_action)
	_lan.action_ack.connect(_on_lan_action_ack)
	_lan.selection_preview_received.connect(_on_lan_selection_preview)
	_lan.result_received.connect(_on_lan_result)
	_lan.session_ended.connect(_on_lan_session_ended)
	_lan.connection_failed.connect(_on_lan_connection_failed)
	_lan.peer_lost.connect(_on_lan_peer_lost)
	_lan.rematch_state.connect(_on_lan_rematch_state)
	_lan.rematch_go.connect(_on_lan_rematch_go)
	if _lan_host:
		var p: Dictionary = _lan.start_payload
		var chars: Array = p.get("char_ids", [])
		var ycs: Array = p.get("yc_names", [])
		if chars.size() != 2 or ycs.size() != 2:
			return false
		if not battle.setup(chars, ycs, rng):
			return false
	else:
		_lan.snapshot_received.connect(_on_lan_snapshot)
	return true

# 结果/断线 RPC 可能在战斗场景加载完成前已经到达 LanSession；在 UI 初始化完成后
# 补放一次，否则客机会停在没有结果的空战场（或误按 PVE 继续）。
func _reconcile_lan_finished() -> void:
	if _lan == null or not _lan.finished:
		return
	if not _lan.latest_result.is_empty():
		_on_lan_result(_lan.latest_result)
	elif _lan.last_end_reason != "":
		_on_lan_session_ended(_lan.last_end_reason, _lan.last_end_winner)
	else:
		_lan_force_end = true
		_lan_end_reason = "联机已结束"

func _setup_mode_ui() -> void:
	# 单机/联机都显示同一块左上角状态标签（同位置、同字体、同三行）。
	# 单机/挑战的「我方」已经指明本地玩家，不再重复写 ★=你；
	# 联机要给两个昵称区分本地/远端，★ 只在此时保留。
	_mode_label = Label.new()
	# 左上角可用宽度只到敌方信息条（x=360）；单行长昵称会压住敌方条，
	# 因此固定 330px 宽、最多三行，昵称上限 16 字符也不会越界。
	_mode_label.add_theme_font_size_override("font_size", 16)
	_mode_label.add_theme_color_override("font_color", Color(0.88, 0.91, 0.97))
	_mode_label.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.05, 0.9))
	_mode_label.add_theme_constant_override("outline_size", 3)
	_mode_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mode_label.position = Vector2(20, 12)
	_mode_label.custom_minimum_size = Vector2(330, 96)
	_mode_label.size = Vector2(330, 96)
	_mode_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mode_label.clip_text = true
	if _lan != null:
		var host_nick: String = _lan.local_nick if _lan_host else _lan.remote_nick
		var client_nick: String = _lan.remote_nick if _lan_host else _lan.local_nick
		# ★ 标本地玩家，避免“（你）”把 16 字符昵称顶到下一行被裁掉。
		_mode_label.text = "局域网联机（★ 是你）\n主机：%s%s\n客机：%s%s" % [
			"★" if _lan_host else "", host_nick,
			"★" if not _lan_host else "", client_nick]
	elif _gauntlet_mode:
		# 固定三行：场次并入标题，避免「第 N/M 场 · 我方：长院系名」换行后
		# 把第三行敌方名挤出 330×96 的标签并被裁掉。
		_mode_label.text = "单挑中科大 第 %d/%d 场\n我方：%s\n敌方：%s（AI）" % [
			GameStateData.gauntlet_index + 1, GameStateData.gauntlet_total(),
			battle.players[0].cfg.name, battle.players[1].cfg.name]
	else:
		_mode_label.text = "单机对战\n我方：%s\n敌方：%s（AI）" % [
			battle.players[0].cfg.name, battle.players[1].cfg.name]
	add_child(_mode_label)

func _style_hp_bar(bar: ProgressBar) -> void:
	bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.16, 0.09, 0.13)
	bg.border_color = Color(0.45, 0.20, 0.29)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", bg)
	var fill := StyleBoxFlat.new()
	fill.bg_color = HP_RED
	fill.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("fill", fill)

# 信息栏复制主题 panel 样式后加内边距，保留原有底色/圆角；
# 同时裁切内容，避免将来更长的名字/文案越出黑色面板压到右侧按钮列
func _pad_info_bar(bar: PanelContainer) -> void:
	var sb: StyleBox = bar.get_theme_stylebox("panel").duplicate()
	sb.content_margin_left = INFO_PAD_X
	sb.content_margin_right = INFO_PAD_X
	sb.content_margin_top = INFO_PAD_Y
	sb.content_margin_bottom = INFO_PAD_Y
	# 玻璃感：降低不透明度让背景透出来 + 更亮描边 + 软阴影把面板托起
	# （gl_compatibility 没有屏幕纹理，真模糊不可用，用半透+亮边+阴影近似）
	if sb is StyleBoxFlat:
		var f := sb as StyleBoxFlat
		f.bg_color = Color(0.043, 0.066, 0.118, 0.72)
		f.border_color = Color(0.22, 0.36, 0.52, 0.95)
		f.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
		f.shadow_size = 8
	bar.add_theme_stylebox_override("panel", sb)
	bar.clip_contents = true

# 帧驱动等待：不用 SceneTreeTimer（场景释放后它仍会 timeout，协程可能在已释放节点上恢复）。
# get_process_delta_time() 受 Engine.time_scale 影响，ui_stress 的 time_scale=10 仍能快进。
func _wait(sec: float) -> bool:
	var elapsed := 0.0
	while elapsed < sec:
		if not is_inside_tree():
			return false
		# 联机已判负/超时/断线后不再等满演出时间：让终局界面尽快出现，
		# 也避免在会话结束后继续推进回合（_run_lan_host 会先检查 force_end）。
		if _lan != null and _lan_force_end:
			return is_inside_tree()
		await get_tree().process_frame
		elapsed += get_process_delta_time()
	return is_inside_tree()

func _fx_list_text(fx_arr: Array) -> String:
	var parts: Array = []
	for fx in fx_arr:
		parts.append(_fx_text(fx))
	return "、".join(parts)

# 效果名唯一映射：预期效果/骰下提示与战绩统计共用，避免 _fx_text / _fx_name 两份文案漂移
const FX_NAMES := {
	"combo": "连击", "pierce": "洞穿", "counter": "反击", "hack": "骇入",
	"instant": "瞬伤", "instant_per_pair": "瞬伤", "thorns": "荆棘", "field": "力场",
	"unyielding": "不屈", "unyielding_once": "不屈", "leech": "虹吸",
	"heal": "治愈", "heal_same": "治愈", "upgrade_sel": "升级",
	"strength": "力量", "strength_set": "力量", "leap_perm": "跃升",
	"atk_add": "攻击值加成", "mingding": "命定", "yaocai_use_add": "曜彩次数增加",
	"yaocai": "曜彩投掷", "reroll": "重投",
	"atk_level_add": "攻击等级变化", "atk_level_set": "攻击等级变化", "def_level_add": "防御等级变化",
}

func _fx_text(fx: Dictionary) -> String:
	match fx.op:
		# 无参数效果与战绩统计共用同一套中文名，避免两份文案漂移
		"combo", "pierce", "hack", "field", "unyielding", "unyielding_once", "counter", "mingding":
			return _fx_name(fx.op)
		"atk_add": return "攻击值+%d" % fx.n
		"upgrade_sel": return "升级所选骰"
		"instant": return "瞬伤%d" % fx.n
		"instant_per_pair": return "每对瞬伤%d" % fx.n
		"thorns": return "荆棘%d" % fx.n
		"heal_same": return "治愈（同点数）"
		"heal": return "治愈%d" % fx.n
		"strength": return "力量%d" % fx.n
		"strength_set": return "力量=攻击值×%d%%" % fx.pct
		"leech": return "虹吸%d%%" % fx.pct
		"yaocai_use_add": return "曜彩次数+%d" % fx.n
		"leap_perm": return "永久跃升"
		"atk_level_add": return "攻击等级+%d" % fx.n
		"def_level_add": return "防御等级+%d" % fx.n
		"atk_level_set": return "攻击等级=%d" % fx.n
	return fx.op

const BADGE_ATK_BG := Color(0.82, 0.32, 0.22)
const BADGE_DEF_BG := Color(0.23, 0.45, 0.80)

# HP 进度条（用户指定色 #E9517D）与掉血飘字的来源文案
const HP_RED := Color(0.914, 0.318, 0.490)
const HIT_KIND_TEXT := {
	"combo": "连击", "counter": "反击", "instant": "瞬伤", "thorns": "荆棘", "poison": "中毒",
}
const YC_POPUP_BASE := Vector2(580, 500)
const YC_POPUP_MARGIN := 40.0
const YC_POPUP_TOP := 100.0
const SUM_PANEL_BASE := Vector2(1040, 520)
const SUM_PANEL_MIN_H := 300.0
# 信息栏文字与深色面板边缘的呼吸空间（默认 panel 样式 content margin 为 0，文字贴边）
const INFO_PAD_X := 20.0
const INFO_PAD_Y := 8.0
# 敌方骰块在信息条框外、名字正下方：信息条只按名字/被动/状态内容收紧，不再为骰块预留高度
const ENEMY_BAR_EMPTY_MIN := 120.0
const ENEMY_BAR_FIT_PAD := 4.0
const ENEMY_DICE_GAP := 4.0
const ENEMY_TOTAL_MIN_H := 30.0
# 信息条布局完成判据：被动 RichTextLabel 宽度低于该值说明首帧布局还没跑，
# 此时 fit_content 的最小高度会按逐字竖排算成上千像素（不能用来给信息条定高）
const INFO_LAYOUT_MIN_W := 100.0
# 骰块每行最多 5 颗：5 颗仍不越过居中横幅文字，第 6 颗（曜彩骰）自动换第二行
const ENEMY_DICE_COLS := 5
const PLAYER_DICE_COLS := 5
# 我方已选骰块与敌方骰块中心对称：敌块左缘 380，我方右缘取 1920-380=1540；
# 底部贴到玩家信息条上沿（910）前 4px，避免压住面板。
const PLAYER_DICE_RIGHT := 1540.0
const PLAYER_DICE_BOTTOM := 906.0
const SUM_OWN_COLOR := Color(0.31, 0.89, 1, 1)
const SUM_ENEMY_COLOR := Color(1, 0.36, 0.40, 1)
const SUM_OWN_TITLE := Color(0.62, 0.72, 0.92, 1)
const SUM_ENEMY_TITLE := Color(1, 0.64, 0.68, 0.92)
# 选骰提示颜色：选够=金色，未选够=灰蓝
const DICE_TIP_READY := Color(1.0, 0.85, 0.3)
const DICE_TIP_IDLE := Color(0.72, 0.74, 0.80)
# 骰下效果提示：未选中呈浅色（只是「可能出现」），选中且当前选骰已触发时加深为金色
const HINT_FX_DIM := Color(0.62, 0.66, 0.74)
const HINT_FX_LIT := GlossaryPanel.GOLD   # 与效果词链接/效果显示同一金色

func _make_badge(txt: String, bg: Color, tip: String) -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	panel.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(l)
	panel.custom_minimum_size = Vector2(0, 44)
	panel.tooltip_text = tip
	return panel

func _atk_badge_text(p: Dictionary) -> String:
	var v: int = battle.atk_eff(p)
	return "?" if v == 0 else str(v)

func _def_level_shown(p: Dictionary) -> int:
	# 防御等级徽章 = def_eff + 网安「下次防御+3」类 def_pending，按普通骰数封顶（与 selection_count 口径一致）
	return mini(battle.def_eff(p) + p.def_pending, Battle.pool_count(p))

func _add_stat_badges(row: Node, p: Dictionary, idx: int) -> void:
	var atk_b := _make_badge("攻 %s" % _atk_badge_text(p), BADGE_ATK_BG, "攻击等级：进攻时需选定的骰子数")
	var def_b := _make_badge("防 %d" % _def_level_shown(p), BADGE_DEF_BG, "防御等级：防御时需选定的骰子数")
	row.add_child(atk_b)
	row.add_child(def_b)
	row.move_child(atk_b, 1)
	row.move_child(def_b, 2)
	_badge_atk[idx] = atk_b.get_child(0)
	_badge_def[idx] = def_b.get_child(0)

# 徽章文本原只在 _refresh_static 求值一次；被动改等级（数学洞穿+1、AI 受伤+1、工程变5、网安下次防御+3）
# 后必须随 refresh 更新，否则双方成长在界面上永远看不到
func _refresh_badges() -> void:
	for idx in [0, 1]:
		if _badge_atk.has(idx):
			_badge_atk[idx].text = "攻 %s" % _atk_badge_text(battle.players[idx])
		if _badge_def.has(idx):
			_badge_def[idx].text = "防 %d" % _def_level_shown(battle.players[idx])

func _refresh_static() -> void:
	var me: Dictionary = battle.players[0]
	var en: Dictionary = battle.players[1]
	player_name.text = me.cfg.name
	enemy_name.text = en.cfg.name
	player_passive.text = (GlossaryPanel.kw_bbcode(me.cfg.intro))
	enemy_passive.text = (GlossaryPanel.kw_bbcode(en.cfg.intro))
	_add_stat_badges(enemy_name.get_parent(), en, 1)
	_add_stat_badges(player_name.get_parent(), me, 0)

func _yc_text(p: Dictionary) -> String:
	if p.yc_name == "":
		return "无曜彩"
	return "%s 剩%d次" % [p.yc_name, p.yc_uses]

func refresh() -> void:
	var me: Dictionary = battle.players[0]
	var en: Dictionary = battle.players[1]
	player_hp.text = "HP %d/%d" % [me.hp, me.hp_max]
	enemy_hp.text = "HP %d/%d" % [en.hp, en.hp_max]
	player_hp_bar.max_value = maxi(1, me.hp_max)
	player_hp_bar.value = me.hp
	enemy_hp_bar.max_value = maxi(1, en.hp_max)
	enemy_hp_bar.value = en.hp
	player_yc.text = _yc_text(me)
	enemy_yc.text = _yc_text(en)
	_refresh_badges()
	if _human_active:
		for d in me.dice:
			if _is_mingding(d) and not _sel.has(d):
				_sel.append(d)
	round_label.text = "回合 %d" % battle.round
	enemy_status.text = (GlossaryPanel.kw_bbcode(_status_text(en)))
	player_status.text = (GlossaryPanel.kw_bbcode(_status_text(me)))
	if _human_active:
		_refresh_preview()
	else:
		info_label.text = ""
	var en_dice: Array = []
	if _en_committed:
		# 回合收尾会移除曜彩骰，但 en.sel 要到下回合 round_open 才清空；
		# 只展示仍在骰池里的实体，避免「总计」把已消失的骰子算进去
		en_dice = _enemy_selected(en)
		en_dice.sort_custom(_die_less)
	else:
		# 本回合尚未提交：始终显示敌方当前骰行。未投掷的骰子 value=0，
		# DieView 显示占位「1」（核心点数仍为 0，tooltip 仍为“未投掷”）；
		# 第 2 回合起未重投前仍显示上回合点数（同原作）。
		en_dice = en.dice.duplicate()
		en_dice.sort_custom(_die_less)
	_sync_enemy_row(en, en_dice)
	var my_dice: Array = me.dice.duplicate()
	my_dice.sort_custom(_die_less)
	# 提示被动只随阶段/不屈状态变化：本帧预计算一次，逐骰金色判定复用（_die_lit_fx 默认仍可自取）
	var hint_pas: Array = _hint_passives(me) if _human_active else []
	var fx_hints: Dictionary = _die_fx_hints(me, _need) if _human_active else {}
	_sync_dice_row(my_dice, fx_hints, hint_pas)
	_sync_player_selected_row(_own_selected())
	var has_yc: bool = me.yc_name != ""
	btn_yc.disabled = not _human_active or not has_yc
	if not has_yc:
		btn_yc.text = "无曜彩骰"
	elif not _human_active:
		btn_yc.text = "曜彩 %s\n剩%d次" % [me.yc_name, me.yc_uses]
	else:
		var reason: String = battle.yaocai_reason(0, _phase)
		if reason == "":
			btn_yc.text = "曜彩 %s\n剩%d次·可用" % [me.yc_name, me.yc_uses]
		else:
			btn_yc.text = "曜彩 %s\n%s" % [me.yc_name, reason]
	if not _human_active or not has_yc:
		_hide_yc_popup()
	if not _human_active:
		btn_reroll.text = "重投"
		btn_reroll.disabled = true
	elif _phase == "attack":
		btn_reroll.text = "重投所选%d颗\n（剩%d次）" % [_sel.size(), battle.rerolls_left(0)]
		btn_reroll.disabled = not (battle.rerolls_left(0) > 0 and _sel.size() >= 1)
	else:
		btn_reroll.text = "重投\n防守方剩0次"
		btn_reroll.disabled = true
	if not _human_active:
		btn_confirm.text = "确认选骰"
	elif _need > 0:
		btn_confirm.text = "确认选骰 %d/%d" % [_sel.size(), _need]
	else:
		btn_confirm.text = "确认选骰 %d/任意" % _sel.size()
	# 选够才能确认：按钮直接置灰，比点了以后再报错更直观
	var sel_ok: bool = _selection_ready()
	btn_confirm.disabled = not _human_active or not sel_ok
	_primary.apply_primary(btn_confirm, not btn_confirm.disabled)
	if _human_active and not sel_ok:
		btn_confirm.tooltip_text = ("需选 %d 颗" % _need) if _need > 0 else "至少选 1 颗"
	else:
		btn_confirm.tooltip_text = ""
	_update_dice_tip()
	_update_sel_sum()
	if battle.log.size() > 0:
		log_line.text = _log_text(battle.log[battle.log.size() - 1])
	_flush_hp_events()

# 选骰是否满足确认条件（需选恰好 N 颗；自由选骰至少 1 颗）：按钮/提示/确认/骰下金色共用
func _selection_ready() -> bool:
	return _sel_ready(_sel, _need)

# 就绪判断的唯一实现：传入任意选骰集合，避免 _die_lit_fx 之类按骰判定的函数隐式读取 _sel
func _sel_ready(sel: Array, need: int) -> bool:
	return (sel.size() == need) if need > 0 else (sel.size() >= 1)

# 候选骰上方的操作提示：明确「3D 骰可直接点」，并实时显示已选/需选数量
func _update_dice_tip() -> void:
	var txt := ""
	var state := 0
	if _human_active:
		var need_txt: String = ("需选 %d 颗" % _need) if _need > 0 else "任意数量，至少 1 颗"
		var sel_ok: bool = _selection_ready()
		txt = "点击骰子选择/取消 · 已选 %d 颗（%s）%s" % [
			_sel.size(), need_txt, "· 可以确认" if sel_ok else ""]
		state = 1 if sel_ok else 0
	if dice_tip.text != txt:
		dice_tip.text = txt
	# 颜色只在就绪态切换时重套：每次 refresh 都 add_theme_color_override 会触发主题传播
	if _tip_state != state:
		_tip_state = state
		dice_tip.add_theme_color_override("font_color", DICE_TIP_READY if state == 1 else DICE_TIP_IDLE)

# 敌方已提交的选择里仍在骰池中的骰子（round_close 后 sel 可能含已移除的曜彩骰）；
# 敌方骰块展示与中心合计共用同一过滤，避免「总计」与中心数字口径不一。
func _enemy_selected(en: Dictionary) -> Array:
	var out: Array = []
	for d in en.sel:
		if en.dice.has(d):
			out.append(d)
	return out

# 页面中心只显示「当前正在选骰的一方」的骰子点数（参考原作大圆环）：
# 我方选骰时蓝色，对手选骰时红色；无人选骰/演出/结算/终局时隐藏。
# 非选骰方已提交的合计不再放中心，而是贴在各自骰块旁（见 _sync_enemy_row /
# _sync_player_selected_row），便于防御方同时比较双方。
func _update_sel_sum() -> void:
	if battle == null or battle.players.size() != 2:
		sel_sum.visible = false
		return
	var show_sum: bool = not _sum_hidden and battle.winner < 0 and _active_idx >= 0
	sel_sum.visible = show_sum
	if not show_sum:
		return
	if _active_idx == 0:
		_set_sum_side(false)
		var own_txt: String = str(Battle.dice_sum(_sel))
		if sel_sum_value.text != own_txt:
			sel_sum_value.text = own_txt
		return
	_set_sum_side(true)
	# 对手正在选骰：LAN 用实时预览；没有预览包时退回已提交合计（PVE AI 一次性提交）。
	var enemy_total: int = _enemy_sum_now()
	var enemy_txt: String = str(maxi(0, enemy_total))
	if sel_sum_value.text != enemy_txt:
		sel_sum_value.text = enemy_txt

# 对手当前可见合计：LAN 实时预览优先，其次已提交的 players[1].sel；
# 都没有返回 -1（调用方按 0 显示）。预览只作 UI，不参与权威结算。
func _enemy_sum_now() -> int:
	if battle == null or battle.players.size() != 2:
		return -1
	var live: Array = _enemy_live_dice()
	if not live.is_empty():
		return Battle.dice_sum(live)
	if _en_committed:
		var shown: Array = _enemy_selected(battle.players[1])
		if not shown.is_empty():
			return Battle.dice_sum(shown)
	return -1

# 中心合计的阵营配色/标题：敌方用红色，我方用蓝色（用户 2026-12-01 口径）。
# 只在阵营切换时重套 StyleBox/颜色，避免每个 SELECTION 预览包都触发一次主题重算。
func _set_sum_side(enemy: bool) -> void:
	var side := 1 if enemy else 0
	if _sum_side == side:
		return
	_sum_side = side
	if _sum_style_own != null and _sum_style_enemy != null:
		sel_sum_ring.add_theme_stylebox_override("panel",
			_sum_style_enemy if enemy else _sum_style_own)
	sel_sum_value.add_theme_color_override("font_color", SUM_ENEMY_COLOR if enemy else SUM_OWN_COLOR)
	sel_sum_title.text = "敌方骰子点数" if enemy else "我方骰子点数"
	sel_sum_title.add_theme_color_override("font_color", SUM_ENEMY_TITLE if enemy else SUM_OWN_TITLE)

# 中心合计隐藏的两类原因分开管理：动画结束只清动画标志，不会误恢复结算/终局的隐藏。
func _refresh_sum_hidden() -> void:
	_sum_hidden = _sum_anim_hidden or _sum_phase_hidden
	_update_sel_sum()

func _set_sum_anim_hidden(hidden: bool) -> void:
	_sum_anim_hidden = hidden
	_refresh_sum_hidden()

func _set_sum_phase_hidden(hidden: bool) -> void:
	_sum_phase_hidden = hidden
	_refresh_sum_hidden()

func _reset_sum_hidden() -> void:
	_sum_anim_hidden = false
	_sum_phase_hidden = false
	_refresh_sum_hidden()

# LAN 对手实时选骰预览：把 id 映射回客机视图下的敌方骰（players[1]）。
# 任一 id 已不在当前骰池（迟到包/换回合）就整包丢弃，避免显示过期合计。
func _enemy_live_dice() -> Array:
	var out: Array = []
	if _enemy_live_ids.is_empty() or battle == null or battle.players.size() != 2:
		return out
	var by_id := {}
	for d in battle.players[1].dice:
		by_id[int(d.id)] = d
	for raw_id in _enemy_live_ids:
		var d: Die = by_id.get(int(raw_id))
		if d == null:
			return []
		out.append(d)
	return out

func _clear_enemy_preview() -> void:
	_enemy_live_ids.clear()

# 客机/主机都可能在选骰过程中收到对手的实时预览；只在对手阶段且未提交时接受。
# 预览只影响敌方合计数字，不走整页 refresh（避免提前消费掉血飘字等副作用）。
func _on_lan_selection_preview(ids: Array, round_no: int, phase: String) -> void:
	if _lan == null or _lan_force_end or _human_active or _en_committed:
		return
	if battle == null or battle.players.size() != 2:
		return
	if round_no != battle.round or phase != _lan_cur_phase or _lan_cur_phase == "":
		return
	var by_id := {}
	for d in battle.players[1].dice:
		by_id[int(d.id)] = true
	var clean: Array = []
	for raw_id in ids:
		var id := int(raw_id)
		if not by_id.has(id):
			return
		clean.append(id)
	# 可靠 RPC 可能重发/重复（例如提交前最后一次预览），内容相同不再重绘
	if clean == _enemy_live_ids:
		return
	_enemy_live_ids = clean
	_update_sel_sum()

# 本地选骰变化时把 die.id 发给对手（仅 UI 预览；值仍由主机 Battle 权威决定）。
func _lan_send_preview() -> void:
	if _lan == null or battle == null:
		return
	var ids: Array = []
	for d in _sel:
		ids.append(int(d.id))
	_lan.send_selection_preview(ids, battle.round, _phase)

# 按 Die 对象池化 DieView：玩家候选行与敌方行共用创建/复用逻辑，避免两处各写一份
func _obtain_view(cache: Dictionary, parent: Node, d: Die, enemy: bool) -> DieView:
	var v: DieView = cache.get(d)
	if v == null:
		v = DieView.new()
		cache[d] = v
		parent.add_child(v)
		if enemy:
			v.setup_enemy(d)
		else:
			v.setup(d)
			v.die_pressed.connect(_on_die)
			# 拖拽选骰只在玩家候选行启用：按下记录起点，滑动经过其他骰子统一选择/取消。
			var btn: Button = v.get_die_button()
			btn.button_down.connect(_on_die_button_down.bind(d))
			btn.button_up.connect(_on_die_button_up.bind(d))
		v.keyword_clicked.connect(_on_kw_meta)
	else:
		v.set_die(d)
	return v

func _prune_views(cache: Dictionary, parent: Node, live: Dictionary) -> void:
	for d in cache.keys().duplicate():
		if not live.has(d):
			var v: DieView = cache[d]
			cache.erase(d)
			parent.remove_child(v)
			v.queue_free()

# 玩家候选骰行：按 Die 对象池化 DieView，refresh 只更新点数/面/选中/锁定/提示，
# 不重建 SubViewport（每次点选都重建 World3D 会掉帧并闪烁）
func _sync_dice_row(my_dice: Array, fx_hints: Dictionary, hint_pas: Array = []) -> void:
	var live := {}
	var me: Dictionary = battle.players[0]
	for i in range(my_dice.size()):
		var d: Die = my_dice[i]
		live[d] = true
		var v: DieView = _obtain_view(_die_views, dice_row, d, false)
		var locked: bool = _is_mingding(d)
		v.set_locked(locked)
		v.set_selected(_sel.has(d))
		v.set_interactive(_human_active and not locked)
		v.set_dimmed(not _human_active)
		var lit: Dictionary = _die_hint_lit(me, d, _sel, hint_pas) if _human_active else {}
		v.set_hint(_dice_hint_bbcode(d, fx_hints, lit))
		v.set_tooltip(_die_text(d))
		# refresh 频率很高（每次点选）；顺序已正确时不要重复 move_child 触发容器重排
		if v.get_index() != i:
			dice_row.move_child(v, i)
	_prune_views(_die_views, dice_row, live)

# 我方已提交的选择：右下骰块（与左上敌方骰块中心对称），只显示仍在骰池里的骰子。
# 提交后候选行隐藏，所选骰子移到右下；新回合 round_open 清空 sel 后恢复候选行。
func _own_selected() -> Array:
	var out: Array = []
	if battle == null or battle.players.is_empty():
		return out
	var me: Dictionary = battle.players[0]
	for d in me.sel:
		if me.dice.has(d):
			out.append(d)
	out.sort_custom(_die_less)
	return out

func _sync_player_selected_row(shown: Array) -> void:
	var n: int = shown.size()
	player_dice_block.visible = n > 0
	if n == 0:
		_prune_views(_player_views, player_dice, {})
		return
	dice_row.visible = false
	var live := {}
	for d in shown:
		live[d] = true
		var v: DieView = _obtain_view(_player_views, player_dice, d, true)
		v.set_interactive(false)
		v.set_dimmed(false)
		v.set_selected(false)
		v.set_locked(false)
		var lit: Dictionary = _die_hint_lit(battle.players[0], d, shown) if d.is_yaocai() else {}
		v.set_hint(_dice_hint_bbcode(d, {}, lit))
		v.set_tooltip(_die_text(d))
	_prune_views(_player_views, player_dice, live)
	var pos := 0
	for d in shown:
		var v: DieView = _player_views.get(d)
		if v != null:
			if v.get_index() != pos:
				player_dice.move_child(v, pos)
			if not v.visible:
				v.visible = true
				v.arm_render()
			pos += 1
	var total_txt: String = "总计 %d" % Battle.dice_sum(shown)
	if player_dice_total.text != total_txt:
		player_dice_total.text = total_txt
	player_dice_total.visible = true
	# 右下块与敌方块同尺寸（96×132、5 列），右缘/底缘对齐镜像锚点；
	# 第 6 颗自动换第二行，块向上生长，不压玩家信息条。
	var h_sep: float = float(player_dice.get_theme_constant("h_separation"))
	var v_sep: float = float(player_dice.get_theme_constant("v_separation"))
	var cols: int = mini(n, PLAYER_DICE_COLS)
	var rows: int = int(ceil(float(n) / float(PLAYER_DICE_COLS)))
	var grid_w: float = float(cols) * DieView.ENEMY_SIZE.x + float(maxi(0, cols - 1)) * h_sep
	var total_h: float = maxf(22.0, player_dice_total.get_combined_minimum_size().y)
	var label_h: float = maxf(22.0, player_dice_label.get_combined_minimum_size().y)
	var block_sep: float = float(player_dice_block.get_theme_constant("separation"))
	var block_h: float = total_h + block_sep + float(rows) * DieView.ENEMY_SIZE.y \
		+ float(maxi(0, rows - 1)) * v_sep + block_sep + label_h
	player_dice_block.offset_right = PLAYER_DICE_RIGHT
	player_dice_block.offset_left = PLAYER_DICE_RIGHT - maxf(grid_w, 120.0)
	player_dice_block.offset_bottom = PLAYER_DICE_BOTTOM
	player_dice_block.offset_top = PLAYER_DICE_BOTTOM - block_h

# 敌方骰块（信息条框外、名字正下方；玩家候选行的缩小版，不可点击）：p.dice 全部保留视图，
# 只显示本回合应展示的骰子（已提交=所选；否则=上回合/本回合投出）
func _sync_enemy_row(en: Dictionary, shown: Array) -> void:
	var shown_set := {}
	for d in shown:
		shown_set[d] = true
	# 敌方普通骰不显示被动提示；已提交的曜彩骰面效果与玩家选中态一样加深，
	# 展示上回合骰子（未提交）时保持浅色
	var live := {}
	var all_dice: Array = en.dice
	for d in all_dice:
		live[d] = true
		var v: DieView = _obtain_view(_enemy_views, enemy_dice, d, true)
		v.set_interactive(false)
		v.set_dimmed(false)
		v.set_selected(false)
		v.set_locked(false)
		var lit: Dictionary = _die_hint_lit(en, d, shown) if _en_committed and d.is_yaocai() else {}
		v.set_hint(_dice_hint_bbcode(d, {}, lit))
		v.set_tooltip(_die_text(d))
	_prune_views(_enemy_views, enemy_dice, live)
	var pos := 0
	for d in shown:
		var v: DieView = _enemy_views.get(d)
		if v != null:
			if v.get_index() != pos:
				enemy_dice.move_child(v, pos)
			if not v.visible:
				v.visible = true
				v.arm_render()   # 隐藏期间没有渲染，重新显示时补一帧
			pos += 1
	for d in all_dice:
		if not shown_set.has(d):
			var v: DieView = _enemy_views.get(d)
			if v != null:
				if v.get_index() != pos:
					enemy_dice.move_child(v, pos)
				v.visible = false
				pos += 1
	var total_h: float = 0.0
	if _en_committed and shown.size() > 0:
		var total_txt: String = "总计 %d" % Battle.dice_sum(shown)
		if enemy_dice_total.text != total_txt:
			enemy_dice_total.text = total_txt
		enemy_dice_total.visible = true
		# 合计移到骰块下方（用户 2026-12-01 口径：对手合计在骰子下方）
		total_h = maxf(ENEMY_TOTAL_MIN_H, enemy_dice_total.get_combined_minimum_size().y) \
			+ float(enemy_dice_block.get_theme_constant("separation"))
	else:
		enemy_dice_total.visible = false
	# 敌方骰块来源提示：本回合已提交 / 上回合残留 / 本回合未投 / 本回合已投
	if shown.is_empty():
		enemy_dice_label.text = ""
	elif _en_committed:
		enemy_dice_label.text = "敌方所选"
	elif not _en_rolled and battle.round > 1:
		enemy_dice_label.text = "敌方上回合"
	elif not _en_rolled:
		enemy_dice_label.text = "敌方未投掷"
	else:
		enemy_dice_label.text = "敌方骰子"
	# 信息条只按内容收紧（名字/HP 行 + 被动/状态），骰块移到框外、与名字左对齐。
	# 首帧 refresh 早于布局，RichTextLabel 宽度未定时 fit_content 会把最小高度算成
	# 上千像素（同 _show_summary 的坑），会把敌方信息条撑成覆盖屏幕中部的大黑块；
	# 未完成布局时先按空条高度，等布局后的 refresh 再按真实换行高度收紧。
	var laid_out: bool = enemy_passive.size.x >= INFO_LAYOUT_MIN_W
	var fit_h: float = float(ENEMY_BAR_EMPTY_MIN)
	if laid_out:
		fit_h = enemy_bar.get_combined_minimum_size().y + ENEMY_BAR_FIT_PAD
	var bar_bottom: float = enemy_bar.offset_top + maxf(ENEMY_BAR_EMPTY_MIN, fit_h)
	enemy_bar.offset_bottom = bar_bottom
	# 骰块：框外名字正下方，最多 5 列；第 6 颗（曜彩骰）换第二行，块宽不越过居中横幅文字
	var n: int = shown.size()
	enemy_dice_label.visible = n > 0
	var h_sep: float = float(enemy_dice.get_theme_constant("h_separation"))
	var v_sep: float = float(enemy_dice.get_theme_constant("v_separation"))
	var rows: int = 0 if n == 0 else int(ceil(float(n) / float(ENEMY_DICE_COLS)))
	var full_cols: int = mini(n, ENEMY_DICE_COLS)
	var grid_w: float = float(full_cols) * DieView.ENEMY_SIZE.x + float(maxi(0, full_cols - 1)) * h_sep
	var head_min: Vector2 = enemy_dice_head.get_combined_minimum_size()
	var block_w: float = maxf(grid_w, head_min.x)
	var block_h: float = head_min.y + float(enemy_dice_block.get_theme_constant("separation")) \
		+ float(rows) * DieView.ENEMY_SIZE.y + float(maxi(0, rows - 1)) * v_sep + total_h
	enemy_dice_block.visible = n > 0
	if n > 0:
		enemy_dice_block.offset_left = enemy_bar.offset_left + INFO_PAD_X
		enemy_dice_block.offset_right = enemy_dice_block.offset_left + clampf(block_w, DieView.ENEMY_SIZE.x, 680.0)
		enemy_dice_block.offset_top = bar_bottom + ENEMY_DICE_GAP
		enemy_dice_block.offset_bottom = enemy_dice_block.offset_top + block_h

# 骰子下方提示：普通骰取消面数标注，只列「参与某个刚好 need 颗的选择即可触发」的效果词；
# 未选中呈浅色（只是可能），选中且确定会生效时加深为金色（lit 由 _die_hint_lit 逐骰给出）。
# 曜彩骰保留骰名与当前面效果，面效果随其入选才加深。
func _dice_hint_bbcode(d: Die, fx_hints: Dictionary, lit: Dictionary) -> String:
	if d.is_yaocai():
		var head := "[color=#cabaff]%s[/color]" % d.yaocai
		if d.face < 0:
			# 未投掷的曜彩骰还没有面效果，不能按第 0 面提示
			return "%s · [color=#7f8696]未投掷[/color]" % head
		var fx_arr: Array = _yaocai_face_fx(d)
		if fx_arr.is_empty():
			return "%s · [color=#7f8696]无效果[/color]" % head
		var yc_parts: Array = []
		for fx in fx_arr:
			yc_parts.append(_fx_hint_item(_fx_text(fx), lit))
		return "%s · %s" % [head, "、".join(yc_parts)]
	if not fx_hints.has(d) or (fx_hints[d] as Array).is_empty():
		return ""
	var parts: Array = []
	for t in fx_hints[d]:
		parts.append(_fx_hint_item(str(t), lit))
	return "、".join(parts)

# 单个效果提示词：整段同色并保留关键词点击解释；lit 含该词（确定会生效）时金色加深
func _fx_hint_item(t: String, lit: Dictionary) -> String:
	var col: Color = HINT_FX_LIT if lit.has(t) else HINT_FX_DIM
	return "[color=#%s]%s[/color]" % [col.to_html(false), GlossaryPanel.kw_bbcode(t, col)]

# 演出期间锁骰：不改 _sel，只禁用点击并把骰子调暗（不重建视图）
func _set_dice_input(on: bool) -> void:
	for d in _die_views:
		var v: DieView = _die_views[d]
		v.set_interactive(on and not _is_mingding(d))
		v.set_dimmed(not on)

func _arm_views(cache: Dictionary) -> void:
	for v in cache.values():
		(v as DieView).arm_render()

func _log_text(s: String) -> String:
	var out: String = s
	if s.begins_with("KO: player"):
		out = "%s 被击倒！" % battle.players[int(s.right(1))].cfg.name
	elif s.begins_with("yc roll p"):
		# 日志格式 "yc roll p<idx> <曜彩名> face<N>=<V>"（p0=人类），按序号归属，
		# 避免旧实现用名字 find 匹配在「人类无曜彩/双方同名曜彩」时误判
		out = "%s投出了曜彩骰" % ("你" if s.get_slice(" ", 2) == "p0" else "敌方")
	# 单独一行居中显示，加前缀避免被误认成骰行标签
	return "战报｜" + out

# 本回合待结算/生效中的状态（荆棘在结算开始才扣血，故需在信息条预告）
func _status_text(p: Dictionary) -> String:
	var parts: Array = []
	if p.thorns > 0:
		parts.append("荆棘%d（待结算）" % p.thorns)
	if p.field:
		parts.append("力场")
	if p.unyielding_round:
		parts.append("不屈")
	if p.poison > 0:
		parts.append("中毒%d" % p.poison)
	if p.strength.size() > 0:
		# 力量数组可能混合永久层与「下回合」临时层：只要含本回合获得的临时层就标注，
		# 不能只看第一层（地球永久力量 + 理实积淀临时力量同场时会漏标）
		var next_turn := false
		for e in p.strength:
			if e.expire == battle.round + 1:
				next_turn = true
				break
		parts.append("力量%d%s" % [battle.strength_total(p), "（下回合）" if next_turn else ""])
	if p.leap_round:
		parts.append("跃升")
	return "、".join(parts)

# 当前阶段生效的被动：攻击后（attack_after）只在攻击阶段的预览/提示里展示
func _phase_passives(p: Dictionary) -> Array:
	var out: Array = []
	for pas in p.cfg.passives:
		if pas.t == _phase or (_phase == "attack" and pas.t == "attack_after"):
			out.append(pas)
	return out

# 选骰条件求值的统一上下文：atk_value 含已有力量层数（网安「攻击值≥19」等条件在选骰时
# 就要看准）；预期效果行与骰下金色判定共用
func _fx_ctx(p: Dictionary, sel: Array) -> Dictionary:
	return {"flags": {}, "sel": sel, "values": [], "atk_value": Battle.dice_sum(sel) + battle.strength_total(p), "bonus": 0, "face_points": 0}

# 当前选骰会触发的效果（中文名 → 来源次数），与结算同口径复用 Battle.eval_cond；
# 预期效果行使用（骰下提示的加深另由 _die_lit_fx 按骰归属判定）
func _active_fx(p: Dictionary, sel: Array) -> Dictionary:
	var out := {}
	var ctx: Dictionary = _fx_ctx(p, sel)
	for pas in _phase_passives(p):
		if Battle.eval_cond(pas.c, p, sel, ctx):
			for fx in pas.fx:
				if not _fx_hint_ok(p, fx):
					continue
				var t: String = _fx_text(fx)
				out[t] = int(out.get(t, 0)) + 1
	for d in sel:
		if d.is_yaocai():
			for fx in _yaocai_face_fx(d):
				var t: String = _fx_text(fx)
				out[t] = int(out.get(t, 0)) + 1
	return out

# 选骰效果预览：已选组合触发的效果（金色，InfoLabel 汇总行）
func _refresh_preview() -> void:
	var counts: Dictionary = _active_fx(battle.players[0], _sel)
	var triggered: Array = []
	# 连击可多来源叠加显示「连击×N」；其余效果同名去重（字典键天然去重）
	for t in counts:
		var n: int = counts[t]
		triggered.append("连击×%d" % n if t == "连击" and n > 1 else t)
	var txt: String
	var lit := 0
	if triggered.size() > 0:
		lit = 1
		txt = "[center]%s[/center]" % GlossaryPanel.kw_bbcode("预期效果：%s" % "、".join(triggered))
	else:
		txt = "[center]预期效果：无[/center]"
	if info_label.text != txt:
		info_label.text = txt
	if _preview_lit != lit:
		_preview_lit = lit
		info_label.add_theme_color_override("default_color", HINT_FX_LIT if lit == 1 else HINT_FX_DIM)

# 逐骰效果提示（参照原作：骰子点数下方标注可能出现的效果）
# 只标注「该骰参与某个刚好 need 颗的选择即可触发」的骰值相关被动；条件判定直接复用
# Battle.eval_cond，避免与结算逻辑出现两套口径。命定骰必须入选，作为固定成员参与穷举。
# 计数类（少年班连击/洞穿）与满血/always 等与骰值无关的条件不标注；
# 按用户 2026-11-27 验收：网安 sum_ge、地球「力量=攻击值×50%」、工程 round_end 不逐骰标注。
# 对子类只在「该骰能在触发组合里凑成对子」时标注（信息/核科学：只在相同点数的骰下显示）。
const HINT_COND_TYPES := ["has_pair", "pairs_ge", "all_eq_value", "all_even", "all_same"]
# 对子类条件：加骰不会破坏对子，选中对子即可确定会生效；其余条件必须选满才确定
const HINT_PAIR_CONDS := ["has_pair", "pairs_ge"]

# 骰下提示可用的效果：不屈只能触发 1 次，已用过就不再提示（假玩家字典缺字段也安全）
func _fx_hint_ok(p: Dictionary, fx: Dictionary) -> bool:
	return fx.op != "unyielding_once" or not bool(p.get("unyielding_used", false))

# 曜彩骰当前面的效果表（越界面号按第 1 面处理，避免越界）
func _yaocai_face_fx(d: Die) -> Array:
	# 未投掷（face<0）的曜彩骰还没有面效果，不能按第 0 面显示误导玩家
	if d.face < 0:
		return []
	var faces: Array = GameData.YAOCAI[d.yaocai].faces
	return faces[clampi(d.face, 0, faces.size() - 1)].fx

# 某被动可用于骰下提示的效果词（同名去重；不屈已触发过则跳过）
func _hint_fx_texts(p: Dictionary, pas: Dictionary) -> Array:
	var out: Array = []
	for fx in pas.fx:
		if not _fx_hint_ok(p, fx):
			continue
		var t: String = _fx_text(fx)
		if not out.has(t):
			out.append(t)
	return out

# 参与骰下提示的被动：阶段被动 → 骰值条件白名单 → 有效果词，三重过滤只此一处；
# 浅色提示（_die_fx_hints）与金色加深（_die_lit_fx）共用，避免两套口径漂移
func _hint_passives(p: Dictionary) -> Array:
	var out: Array = []
	for pas in _phase_passives(p):
		if not HINT_COND_TYPES.has(pas.c.t):
			continue
		var texts: Array = _hint_fx_texts(p, pas)
		if texts.is_empty():
			continue
		out.append({"pas": pas, "texts": texts, "pair": HINT_PAIR_CONDS.has(pas.c.t)})
	return out

# 选中集合里是否有与 d 同点数的另一颗骰（对子类提示只挂在能凑对的骰下）
func _has_value_twin(d: Die, sel: Array) -> bool:
	var n := 0
	for x in sel:
		if x.value == d.value:
			n += 1
	return n >= 2

func _value_counts(sel: Array) -> Dictionary:
	var out := {}
	for d in sel:
		out[d.value] = int(out.get(d.value, 0)) + 1
	return out

func _die_fx_hints(p: Dictionary, need: int) -> Dictionary:
	var result := {}
	if need <= 0 or need > p.dice.size():
		return result
	var mandatory: Array = []
	for d in p.dice:
		if _is_mingding(d):
			mandatory.append(d)
	if mandatory.size() > need:
		return result
	var strength: int = battle.strength_total(p)
	var hint_pas: Array = _hint_passives(p)
	if hint_pas.is_empty():
		return result
	var ctx := {"atk_value": 0}
	for d in p.dice:
		if d.is_yaocai():
			continue
		var fixed: Array = [d]
		for m in mandatory:
			if not fixed.has(m):
				fixed.append(m)
		var slots: int = need - fixed.size()
		if slots < 0:
			continue
		var rest: Array = []
		for x in p.dice:
			if not fixed.has(x):
				rest.append(x)
		if slots > rest.size():
			continue
		var combos: Array = AIController.combinations(rest, slots)
		var texts: Array = []
		for hp in hint_pas:
			var pas: Dictionary = hp.pas
			var hit := false
			for extra in combos:
				var sel: Array = fixed.duplicate()
				sel.append_array(extra)
				ctx["atk_value"] = Battle.dice_sum(sel) + strength
				if not Battle.eval_cond(pas.c, p, sel, ctx):
					continue
				if hp.pair and not _has_value_twin(d, sel):
					continue
				hit = true
				break
			if not hit:
				continue
			for t in hp.texts:
				if not texts.has(t):
					texts.append(t)
		if not texts.is_empty():
			result[d] = texts
	return result

# 骰下提示是否加深（金色）：该骰已入选、条件在当前选骰成立、且该骰确实是触发者。
# 对子类选中对子即可加深（加骰不会破坏）；全偶数/全相同/全为某值须选满才确定，
# 避免化学「全偶数」选到两颗偶数就提前变金（用户 2026-11-27 验收口径）。
# hint_pas 可由调用方预计算传入（整行刷新只过滤一次）；为空时自取，测试/单骰调用无需关心。
func _die_lit_fx(p: Dictionary, d: Die, sel: Array, hint_pas: Array = []) -> Dictionary:
	var out := {}
	if d.is_yaocai() or not sel.has(d):
		return out
	var ready: bool = _sel_ready(sel, _need)
	var counts: Dictionary = _value_counts(sel)
	var ctx: Dictionary = _fx_ctx(p, sel)
	var passes: Array = hint_pas if not hint_pas.is_empty() else _hint_passives(p)
	for hp in passes:
		if not hp.pair and not ready:
			continue
		if hp.pair and int(counts.get(d.value, 0)) < 2:
			continue
		if not Battle.eval_cond(hp.pas.c, p, sel, ctx):
			continue
		for t in hp.texts:
			out[t] = true
	return out

# 单颗骰的提示加深集合：曜彩骰入选后其面效果即生效；普通骰走被动条件判定
func _die_hint_lit(p: Dictionary, d: Die, sel: Array, hint_pas: Array = []) -> Dictionary:
	var out := {}
	if d.is_yaocai():
		if not sel.has(d):
			return out
		for fx in _yaocai_face_fx(d):
			out[_fx_text(fx)] = true
		return out
	return _die_lit_fx(p, d, sel, hint_pas)

func _die_head(d: Die) -> String:
	return d.yaocai if d.is_yaocai() else GameData.SIDES_TEXT.get(d.sides, "%d面" % d.sides)

func _die_text(d: Die) -> String:
	if d.value <= 0:
		return "%s\n未投掷" % _die_head(d)
	return "%s\n%d" % [_die_head(d), d.value]

func _die_less(a: Die, b: Die) -> bool:
	if a.value != b.value:
		return a.value < b.value
	return (1 if a.is_yaocai() else 0) < (1 if b.is_yaocai() else 0)

func _is_mingding(d: Die) -> bool:
	return battle.is_mingding(d)

func _run() -> void:
	if _lan != null:
		if _lan_host:
			await _run_lan_host()
		else:
			await _run_lan_view()
		if not is_inside_tree():
			return
	else:
		while battle.winner < 0 and battle.round <= 80:
			await _round_ui()
			if not is_inside_tree():
				return
	if not is_inside_tree():
		return
	if _lan == null and battle.players.size() == 2 and battle.winner < 0:
		# PVE 达到回合上限仍未 KO：按 HP 判定胜者（与 driver.gd run_game 一致）。
		# LAN 的胜负必须由主机结果/断线/超时决定，不能在这里按本地 HP 猜。
		battle.winner = 0 if battle.players[0].hp > battle.players[1].hp else 1
	await _show_summary()
	if not is_inside_tree():
		return
	# 允许返回失败后重试；_leaving 防止切场景过程中重复触发
	while is_inside_tree():
		await sum_btn.pressed
		if _leaving or not is_inside_tree():
			return
		_leaving = true
		# 联机终局用「再来一局」保持连接；「返回选卡」视为退出本次联机，
		# 否则一方回选卡、另一方点再来一局会互相等待到无法继续。
		if _lan != null and is_instance_valid(_lan):
			_lan.close_session()
			_lan = null
			if _rematch_btn != null:
				_rematch_btn.visible = false
				_rematch_btn.disabled = true
				_rematch_pending = false
		var err: int = get_tree().change_scene_to_file("res://scenes/select.tscn")
		if err == OK:
			# 切场景成功后再清挑战状态；失败时保留进度，重试「返回选卡」仍可用。
			if _gauntlet_mode:
				GameStateData.clear_gauntlet()
			return
		_leaving = false
		sum_title.text = "返回选卡失败（错误码 %d），请再点一次" % err

func _lan_publish(kind: String, extra: Dictionary = {}) -> void:
	if _lan == null or not _lan_host or not is_inside_tree():
		return
	if _lan_force_end or _lan.finished:
		return
	var meta := extra.duplicate(true)
	meta["kind"] = kind
	meta["round"] = battle.round
	_lan_revision += 1
	if not _lan.send_snapshot(battle.snapshot(), _lan_revision, meta):
		var why: String = _lan.last_send_error if _lan.last_send_error != "" else "未知原因"
		_lan_end_reason = "状态同步失败：%s" % why
		_lan_force_end = true

# 把权威方 idx 换成当前视图 idx：主机视图不变，客机视图置换后本地恒为 0。
# 非法值统一返回 -1（无人选骰），大厅/坏包都不能让中心合计误显示。
func _view_active_idx(active: int) -> int:
	if active < 0 or active > 1:
		return -1
	return active if _lan_host else 1 - active

func _lan_dice_by_ids(idx: int, ids: Array) -> Array:
	var by_id := {}
	for d in battle.players[idx].dice:
		by_id[int(d.id)] = d
	var out: Array = []
	for raw_id in ids:
		var id := int(raw_id)
		if not by_id.has(id):
			return []
		out.append(by_id[id])
	return out

func _lan_dice_row_for(idx: int) -> Control:
	return dice_row if idx == 0 else enemy_dice

# 动画随快照一起下发：客机和主机用同一批 die.id、同一 quick 参数播放同一段 3D 演出。
# 骰值由主机 Battle 决定；客机只按 id 取快照里已经恢复好的 Die，不再自己随机。
func _lan_anim_meta(kind: String, idx: int, dice: Array, quick: bool = false) -> Dictionary:
	var ids: Array = []
	for d in dice:
		ids.append(int(d.id))
	return {"anim": kind, "anim_ids": ids, "anim_idx": idx, "anim_quick": quick}

# 主机发布“某玩家本次投骰/曜彩/重投”的快照：统一先隐藏对应骰行，再带 anim meta 发送，
# 保证客户端不会先闪出新点数；awaiting 区分阶段开始（roll）与阶段内追加动作（yaocai/reroll）。
# 仅主机调用；客机只发意图，由主机换算并广播。
func _lan_publish_anim(kind: String, idx: int, phase: String, dice: Array,
		quick: bool = false, awaiting: bool = true) -> void:
	var meta := {"active": idx, "phase": phase, "awaiting": awaiting}
	meta.merge(_lan_anim_meta(kind, idx, dice, quick))
	_lan_dice_row_for(idx).visible = false
	# 先隐藏中心合计再发布：refresh 在动画开始前调用，不能先闪一帧旧点数
	_set_sum_anim_hidden(true)
	_lan_publish(kind, meta)

# 客机侧动画播放（由 _run_lan_view 串行调用）：同一时刻只允许一段动画，
# 期间锁输入；曜彩/重投是当前阶段内的追加动作，动画结束且主机 ACK 到达后恢复输入。
func _lan_play_anim(a: Dictionary) -> bool:
	var idx := int(a.get("idx", -1))
	var kind := str(a.get("kind", ""))
	if idx < 0 or idx > 1:
		return true
	var ids: Array = a.get("ids", [])
	var dice := _lan_dice_by_ids(idx, ids)
	if dice.is_empty():
		# 快照里找不到对应骰（理论上不会发生）：恢复骰行并解锁当前阶段，
		# 不能把客机留在“骰行隐藏 + 无输入”的状态。
		_lan_dice_row_for(idx).visible = true
		if idx == 1:
			enemy_dice_label.visible = enemy_dice_label.text != ""
		if idx == 0 and (kind == "yaocai" or kind == "reroll") and not _lan_action_pending:
			_human_active = true
		_set_sum_anim_hidden(false)
		refresh()
		return true
	_lan_animating = true
	_human_active = false
	var ok: bool = await _animate_roll(dice, idx, bool(a.get("quick", false)), true)
	_lan_animating = false
	if not is_inside_tree():
		return false
	if idx == 0 and (kind == "yaocai" or kind == "reroll"):
		_human_active = not _lan_action_pending
	refresh()
	return ok

# 终局/断线时丢弃尚未播放的动画与实时选骰预览，避免在总结页后面继续弹 UI。
func _lan_abort_pending_visuals() -> void:
	_lan_anim_queue.clear()
	_clear_enemy_preview()
	_active_idx = -1
	_set_sum_phase_hidden(true)

# 客机动作里的 die_ids 必须是去重后的 id 列表；重复 id 会让同一颗骰被重复计入选骰合计。
func _lan_ids_unique(ids: Array) -> bool:
	var seen := {}
	for raw_id in ids:
		var id := int(raw_id)
		if seen.has(id):
			return false
		seen[id] = true
	return true

func _lan_wait_client_battle_ready() -> bool:
	if _lan == null or not _lan_host:
		return true
	var deadline: int = Time.get_ticks_msec() + 12000
	while is_inside_tree() and not _lan_force_end and _lan != null and is_instance_valid(_lan) \
			and not _lan.client_battle_ready:
		if Time.get_ticks_msec() >= deadline:
			push_warning("battle_ui: 客机战斗场景就绪超时，继续开局")
			return true
		await get_tree().process_frame
	return is_inside_tree() and not _lan_force_end and _lan != null and is_instance_valid(_lan)

func _run_lan_host() -> void:
	_lan_publish("start", {"active": -1})
	# 等客机战斗场景挂好 snapshot_received 再开始第一轮：否则主机先播完的开场动画
	# 客机收不到（LanSession 只保留最新快照），两端看到的投骰段数会不同。
	if not await _lan_wait_client_battle_ready():
		return
	while battle.winner < 0 and battle.round <= 80 and not _lan_force_end:
		_open_round_ui()
		_lan_publish("round_open", {"active": -1})
		var order := [[battle.attacker, "attack"], [1 - battle.attacker, "defense"]]
		var def_skipped := false
		for step in order:
			# 攻方 commit 的瞬伤可能已击倒守方：不再给已阵亡方显示防御回合。
			# 与 PVE 一致，仍要执行下面的 settle + round_close，保证 round 与战绩口径一致。
			if battle.winner >= 0:
				def_skipped = true
				break
			if _lan_force_end:
				break
			big.text = ""   # 新阶段先清空上一阶段结算大字（与 PVE _round_ui 一致）
			var ok: bool = await _lan_host_phase(int(step[0]), str(step[1]))
			if not is_inside_tree():
				return
			if not ok and battle.winner < 0:
				break
		if not is_inside_tree():
			return
		if _lan_force_end:
			break
		_settle_round_ui(def_skipped)
		# 结算大字传给客机：客机只渲染快照，不跑 settle，需要 host 的同一份文案。
		_lan_publish("settle", {"active": -1, "big": big.text})
		if not await _wait(2.0):
			return
		if _lan_force_end:
			break   # 等待期间断线/超时/结果已到：不再关闭本回合，直接进入终局
		battle.round_close()
		_lan_publish("round_close", {"active": -1})
		refresh()
	if _lan_force_end and battle.winner < 0:
		battle.winner = 0 if _lan_local_idx == 0 else 1
	if battle.players.size() == 2 and battle.winner < 0:
		battle.winner = 0 if battle.players[0].hp > battle.players[1].hp else 1
	if _lan_end_reason == "":
		_lan_end_reason = "正常结束"
	if not _lan.finished:
		_lan.send_result({"winner": battle.winner, "reason": _lan_end_reason,
			"score": [_lan.host_wins, _lan.client_wins]})
	refresh()

func _lan_host_phase(idx: int, phase: String) -> bool:
	# 新阶段开始前先丢弃上一阶段残留的意图。不能放到 _lan_wait_remote() 里：
	# 主机会先广播“轮到你”的快照，客户端可能立刻回包，若此时再 clear 会把
	# 合法动作吞掉，客机只能等 60 秒超时。
	_lan_remote_actions.clear()
	_lan_cur_phase = phase
	_active_idx = 0 if idx == _lan_local_idx else 1
	_clear_enemy_preview()
	battle.roll_phase(idx)
	# “敌方是否已投”要看客机本回合是否真的投过，不能按当前阶段 idx 判断：
	# 客机先手进攻、主机后手防御时，idx=0 也不能把敌方已投出的骰子标成“上回合”。
	_en_rolled = bool(battle.players[1].rolled)
	var rolled: Array = battle.players[idx].dice.duplicate()
	# 先隐藏本阶段骰行再刷新/广播：快照里的新点数不能先闪一帧再被 3D 动画盖住。
	_lan_publish_anim("roll", idx, phase, rolled, false, idx == 1)
	refresh()
	if idx == _lan_local_idx:
		_phase = phase
		banner.text = "%s%s" % ["你", "进攻" if phase == "attack" else "防御"]
		if not await _animate_roll(rolled, idx, false, true):
			return false
		_lan_human_deadline_ms = Time.get_ticks_msec() + lan_action_timeout_ms
		await _human_phase(phase)
		if _lan_force_end or battle.winner >= 0:
			if battle.winner >= 0:
				_lan_publish("ko", {"active": -1})
			return false
		# 我方提交后也让客机完整看到 0.9 秒“敌方选骰合计”，再进入下一阶段；
		# 否则主机会立刻开始下一段投骰，客机的合计会和下一段动画叠在一起。
		if not await _wait(0.9):
			return false
		# commit 的快照已由 _on_confirm() 在本地提交后发布；这里不再重复广播。
		return true
	# 客机阶段：主机只等待意图，不调用 AI；但客机的投骰动画必须在主机侧同样播放，
	# 否则两端看到的演出不一致（客机自己看得到，主机只看到静态点数）。
	_human_active = false
	_lan_action_pending = false
	_lan_phase_pending = ""
	banner.text = "%s%s" % ["客机", "进攻" if phase == "attack" else "防御"]
	_lan_publish("await", {"active": 1, "phase": phase, "awaiting": true})
	refresh()
	if not await _animate_roll(rolled, idx, false, true):
		return false
	if not is_inside_tree():
		return false
	refresh()
	return await _lan_wait_remote(idx, phase)

const LAN_ACTION_REJECTED := 0
const LAN_ACTION_CONTINUED := 1
const LAN_ACTION_PHASE_DONE := 2

func _lan_wait_remote(idx: int, phase: String) -> bool:
	var deadline: int = Time.get_ticks_msec() + lan_action_timeout_ms
	while is_inside_tree() and battle.winner < 0 and not _lan_force_end:
		await get_tree().process_frame
		if _lan_force_end or battle.winner >= 0:
			return false
		if not _lan_remote_actions.is_empty():
			var action: Dictionary = _lan_remote_actions.pop_front()
			var seq := int(action.get("seq", 0))
			if seq > _lan_last_action_seq:
				_lan_last_action_seq = seq
				var state: int = await _lan_apply_remote_action(idx, phase, action)
				if state == LAN_ACTION_PHASE_DONE:
					return true
				if state == LAN_ACTION_CONTINUED:
					# 合法的曜彩/重投也是“有动作”：60 秒无动作计时从这次动作重新开始，
					# 避免活跃玩家在刚重投后立刻被同一阶段的旧 deadline 判负。
					deadline = Time.get_ticks_msec() + lan_action_timeout_ms
					continue
		if Time.get_ticks_msec() > deadline:
			_lan_end_reason = "操作超时（客机）"
			battle.winner = 1 - idx
			# 先发超时快照再置 force_end：_lan_publish 看到 force_end 会拒绝发送。
			_lan_publish("timeout", {"active": -1})
			_lan_force_end = true
			return false
	return false

func _lan_apply_remote_action(idx: int, phase: String, action: Dictionary) -> int:
	var kind := str(action.get("type", ""))
	var seq := int(action.get("seq", 0))
	# 客机只发意图，但动作可能跨阶段/跨回合迟到。主机以自己当前的 round/phase
	# 为准；旧包一律拒绝，避免上一回合的曜彩/重投在新阶段被误执行。
	if str(action.get("phase", "")) != phase or int(action.get("round", -1)) != battle.round:
		_lan.send_action_ack(seq, false, "阶段已变化，请重新操作")
		return LAN_ACTION_REJECTED
	if kind == LanProtocol.ACTION_YAOCAI:
		if battle.yaocai_usable(idx, phase):
			var before: int = battle.players[idx].dice.size()
			if battle.roll_yaocai(idx, phase):
				var new_dice: Array = battle.players[idx].dice.slice(before)
				_lan_publish_anim("yaocai", idx, phase, new_dice)
				refresh()
				if not await _animate_roll(new_dice, idx, false, true):
					return LAN_ACTION_CONTINUED
				if not is_inside_tree():
					return LAN_ACTION_CONTINUED
				refresh()
				_lan.send_action_ack(seq, true)
				return LAN_ACTION_CONTINUED
		_lan.send_action_ack(seq, false, "当前阶段不能使用曜彩")
		return LAN_ACTION_REJECTED
	if kind == LanProtocol.ACTION_REROLL:
		var raw_ids: Variant = action.get("die_ids", [])
		if typeof(raw_ids) != TYPE_ARRAY:
			_lan.send_action_ack(seq, false, "重投数据格式错误")
			return LAN_ACTION_REJECTED
		var ids: Array = raw_ids
		if phase != "attack" or ids.is_empty() or not _lan_ids_unique(ids):
			_lan.send_action_ack(seq, false, "重投目标无效")
			return LAN_ACTION_REJECTED
		var picks := _lan_dice_by_ids(idx, ids)
		var actual := battle.do_reroll(idx, picks)
		if actual.is_empty():
			var why := "重投被拒绝"
			if battle.rerolls_left(idx) <= 0:
				why = "重投次数已用完"
			_lan.send_action_ack(seq, false, why)
			return LAN_ACTION_REJECTED
		_lan_publish_anim("reroll", idx, phase, actual, true)
		refresh()
		if not await _animate_roll(actual, idx, true, true):
			return LAN_ACTION_CONTINUED
		if not is_inside_tree():
			return LAN_ACTION_CONTINUED
		refresh()
		_lan.send_action_ack(seq, true)
		return LAN_ACTION_CONTINUED
	if kind == LanProtocol.ACTION_COMMIT:
		var raw_ids: Variant = action.get("die_ids", [])
		if typeof(raw_ids) != TYPE_ARRAY:
			_lan.send_action_ack(seq, false, "选骰数据格式错误")
			return LAN_ACTION_REJECTED
		var ids: Array = raw_ids
		if ids.is_empty():
			_lan.send_action_ack(seq, false, "至少选择 1 颗骰")
			return LAN_ACTION_REJECTED
		if not _lan_ids_unique(ids):
			_lan.send_action_ack(seq, false, "选骰数据重复")
			return LAN_ACTION_REJECTED
		var sel := _lan_dice_by_ids(idx, ids)
		if sel.size() != ids.size():
			_lan.send_action_ack(seq, false, "选骰已过期，请重新选择")
			return LAN_ACTION_REJECTED
		if battle.commit_selection(idx, phase, sel):
			_en_committed = true
			_active_idx = -1
			_clear_enemy_preview()
			_lan_publish("commit", {"active": -1, "phase": phase, "committer": idx})
			refresh()
			_lan.send_action_ack(seq, true)
			await _wait(0.9)
			return LAN_ACTION_PHASE_DONE
		_lan.send_action_ack(seq, false, "提交未通过主机校验")
		return LAN_ACTION_REJECTED
	_lan.send_action_ack(seq, false, "未知动作")
	return LAN_ACTION_REJECTED

func _run_lan_view() -> void:
	# 客机只渲染主机快照；初始快照可能在场景加载前已经到达 LanSession。
	# 同一份开局快照只尝试恢复一次：坏快照逐帧重校验会空转，等更新 revision 再试。
	while is_inside_tree():
		if battle.players.size() != 2 and not _lan.latest_snapshot.is_empty() \
				and _lan.snapshot_revision != _lan_boot_rev:
			_lan_boot_rev = _lan.snapshot_revision
			_apply_net_snapshot(_lan.latest_snapshot, _lan.latest_snapshot_meta,
				_lan.snapshot_revision)
		# 正常终局先等已排队的 3D 演出播完，再收面板：否则客机会少播最后一段
		# 投骰/曜彩，主机与客机的视觉不一致。断线/异常仍立即收手。
		if _lan_result_pending and _lan_anim_queue.is_empty() and not _lan_animating:
			_lan_result_pending = false
			_lan_force_end = true
			_lan_abort_pending_visuals()
			if battle.players.size() == 2:
				refresh()
			break
		if _lan_force_end:
			break
		# 动画必须先于阶段进入处理：客机的“轮到你”和动画可能在同一批快照里，
		# 先让 3D 投骰演出播完，再开启选骰输入。
		if not _lan_anim_queue.is_empty():
			var anim: Dictionary = _lan_anim_queue.pop_front()
			if not await _lan_play_anim(anim):
				return
			continue
		if _lan_phase_pending != "" and battle.players.size() == 2:
			var phase := _lan_phase_pending
			_lan_phase_pending = ""
			await _human_phase(phase)
			continue
		await get_tree().process_frame
	# 补放的结果/断线要放在最后：快照里的 winner 可能早于结果（例如超时局最后一份
	# 快照仍是 winner=-1），不能让旧快照覆盖已到达的 RESULT / 断线判负。
	if is_inside_tree() and _lan != null and is_instance_valid(_lan):
		if not _lan.latest_result.is_empty():
			_on_lan_result(_lan.latest_result)
		elif _lan.last_end_reason != "":
			_on_lan_session_ended(_lan.last_end_reason, _lan.last_end_winner)

func _on_lan_snapshot(data: Dictionary, revision: int, meta: Dictionary) -> void:
	if _lan == null or _lan_host or _lan_force_end:
		return
	_apply_net_snapshot(data, meta, revision)

func _apply_net_snapshot(data: Dictionary, meta: Dictionary, _revision: int) -> void:
	if not battle.restore_snapshot(data, _lan_view_idx):
		# 主机快照由 Battle.snapshot() 生成且两端同版本，正常不会失败；若连续坏包，
		# 静默保持旧状态会让客机长期对不上主机，这里直接收局并给出明确原因。
		_lan_restore_fails += 1
		if _lan_restore_fails >= 3 and not _lan_force_end:
			_lan_restore_fails = 0
			_lan_end_reason = "状态同步失败（快照无效）"
			_lan_force_end = true
			_lan_abort_pending_visuals()
			push_error("battle_ui: 连续 3 份快照恢复失败，已中止联机对局")
		return
	_lan_restore_fails = 0
	# 客机也要在新回合清空本地高亮，否则对手阶段/新回合仍显示上回合已选骰金框。
	# 与主机 _run_lan_host() 的 round_open 清空口径一致。
	var kind := str(meta.get("kind", ""))
	if kind == "start" or kind == "round_open":
		_sel.clear()
		_clear_enemy_preview()
		_lan_cur_phase = ""
		_active_idx = -1
		_reset_sum_hidden()
		# 客机上回合若已提交，候选行曾被右下所选块替代；新回合 sel 已清空，恢复候选行。
		dice_row.visible = true
	# 新阶段/提交/结算的旧实时预览一律作废；提交后的合计改由快照内的 sel 驱动。
	if kind == "roll" or kind == "await":
		_clear_enemy_preview()
		_lan_cur_phase = str(meta.get("phase", ""))
		# 只显示当前正在选骰的一方的中心合计（客机视图：0=本地，1=主机）
		_active_idx = _view_active_idx(int(meta.get("active", -1)))
	elif kind == "commit" or kind == "settle" or kind == "ko" or kind == "round_close" \
			or kind == "timeout" or kind == "abort":
		_clear_enemy_preview()
		_lan_cur_phase = ""
		_active_idx = -1
	if kind == "settle" or kind == "ko" or kind == "round_close" \
			or kind == "timeout" or kind == "abort":
		_set_sum_phase_hidden(true)
	# 主机把本次随机结果和动画信息一起放进快照：客机先隐藏对应骰行，再按同一批
	# die.id 排队播放 3D 动画，避免先闪出新点数再被动画盖住。
	var anim := str(meta.get("anim", ""))
	if anim != "":
		var raw_anim_idx := int(meta.get("anim_idx", -1))
		var raw_anim_ids: Variant = meta.get("anim_ids", [])
		if raw_anim_idx >= 0 and raw_anim_idx <= 1 \
				and typeof(raw_anim_ids) == TYPE_ARRAY and not (raw_anim_ids as Array).is_empty():
			# 只有确实排入动画时才隐藏中心合计；坏包不能把合计永久藏住
			_set_sum_anim_hidden(true)
			var view_anim_idx: int = raw_anim_idx if _lan_host else 1 - raw_anim_idx
			_lan_dice_row_for(view_anim_idx).visible = false
			_lan_anim_queue.append({
				"kind": anim, "idx": view_anim_idx,
				"ids": (raw_anim_ids as Array).duplicate(),
				"quick": bool(meta.get("anim_quick", false)),
			})
	var first: bool = _lan_first_snapshot
	if first:
		_lan_first_snapshot = false
		_hit_seen = battle.hits.size()
		_heal_seen = battle.heals.size()
		_refresh_static()
	else:
		_hit_seen = mini(_hit_seen, battle.hits.size())
		_heal_seen = mini(_heal_seen, battle.heals.size())
	# 已发出、尚未收到主机 ACK 的动作不能被快照提前解锁，否则同一阶段可能重复发意图。
	if _lan_pending_seq == 0:
		_lan_action_pending = false
	_en_rolled = battle.players[1].rolled
	_en_committed = not battle.players[1].sel.is_empty()
	var active := int(meta.get("active", -1))
	var view_active: int = _view_active_idx(active)
	# active<0 表示没有人在操作（开局/结算/回合关闭/终局/超时）；此时若还残留
	# 上一份快照排队的“轮到你”，必须丢弃，避免回合已结束后客机重新进入操作阶段。
	if active < 0:
		_lan_phase_pending = ""
	if kind == "start" or kind == "round_open":
		big.text = ""
	# 客机不跑主机编排，阶段横幅和结算大字必须由快照 meta 驱动，
	# 否则客机只看到静态骰行，看不到“你/敌方进攻”和攻防/掉血结果。
	if (kind == "roll" or kind == "await") and view_active >= 0:
		var ph := str(meta.get("phase", ""))
		if ph == "attack" or ph == "defense":
			banner.text = "%s%s" % ["你" if view_active == 0 else "敌方",
				"进攻" if ph == "attack" else "防御"]
	if kind == "settle":
		var big_txt := str(meta.get("big", ""))
		if big_txt != "":
			big.text = big_txt
	# 提交后的敌方合计由 _en_committed（快照内 players[1].sel）持续显示，
	# 不再使用 0.9 秒短时弹窗；_enemy_live_ids 只服务对手选骰过程中的实时预览。
	# “轮到你”只由阶段开始快照触发；曜彩/重投是当前阶段内的追加动作，
	# 其 awaiting 快照不能再排一次 _human_phase，否则会清空已选骰。
	var phase_start: bool = kind == "roll" or kind == "await" or kind == ""
	if bool(meta.get("awaiting", false)) and view_active == 0 and battle.winner < 0 \
			and not _human_active and phase_start:
		_lan_phase_pending = str(meta.get("phase", ""))
	elif view_active != 0:
		_human_active = false
	refresh()

func _on_lan_action(action: Dictionary) -> void:
	if not _lan_host:
		return
	# 正常客机同一时刻最多只有 1 个未 ACK 动作；上限只用于挡住异常/恶意连发，
	# 避免动作队列无界增长。超出后丢弃，客机侧仍会按 ACK/超时恢复。
	if _lan_remote_actions.size() >= 64:
		return
	_lan_remote_actions.append(action)

func _on_lan_action_ack(seq: int, ok: bool, reason: String) -> void:
	if _lan == null or _lan_host or seq <= 0 or seq != _lan_pending_seq \
			or _lan_force_end or _lan_result_pending:
		return
	var kind := _lan_pending_kind
	_lan_pending_seq = 0
	_lan_pending_kind = ""
	_lan_action_pending = false
	if ok:
		if kind == LanProtocol.ACTION_COMMIT:
			_phase_done = true
			_human_active = false
			_active_idx = -1
		elif _lan_animating or not _lan_anim_queue.is_empty():
			# 动画还没播完（或还没开始）时不提前解锁输入；动画结束时按 ACK 状态恢复。
			_human_active = false
		else:
			_human_active = true
			# 没有待播动画（异常/动画包缺失）时必须恢复中心合计，不能停在隐藏态
			_set_sum_anim_hidden(false)
		refresh()
		return
	# 主机拒绝时恢复输入，客机不能因为一次非法/过期意图卡到超时。
	if kind == LanProtocol.ACTION_COMMIT:
		_phase_done = false
		_active_idx = 0
	_human_active = true
	_set_sum_anim_hidden(false)
	refresh()
	info_label.text = "[center]联机动作被主机拒绝：%s[/center]" % (
		reason if reason != "" else "请重新选择后确认")

func _on_lan_result(result: Dictionary) -> void:
	if _lan == null or _lan_result_seen:
		return
	_lan_result_seen = true
	# 结果已定：不再显示选骰合计（客机还要等排队动画播完才收面板）
	_set_sum_phase_hidden(true)
	var raw := int(result.get("winner", -1))
	if raw == 0 or raw == 1:
		battle.winner = raw if _lan_host else 1 - raw
	_lan_end_reason = str(result.get("reason", "对局结束"))
	if _lan_host:
		_lan_force_end = true
		_lan_abort_pending_visuals()
	else:
		# 客机先记住结果，等 _run_lan_view 把已排队的最后几段动画播完再收面板。
		# 同时结束当前人类阶段：结果已到，不再等待任何 ACK/输入。
		_lan_result_pending = true
		_phase_done = true
		_human_active = false
	if battle.players.size() == 2:
		refresh()

func _on_lan_session_ended(reason: String, local_winner: int) -> void:
	if _lan == null:
		return
	# 结果已经到达后再断线（例如一方点了「返回选卡」）：保留正常结果文案，
	# 只把重赛入口关掉；不要把“正常结束”覆盖成“主机/客机已断开”。
	var result_known: bool = _lan.finished and not _lan.latest_result.is_empty()
	if not result_known:
		_lan_end_reason = reason
		if battle.winner < 0 and (local_winner == 0 or local_winner == 1):
			battle.winner = 0 if local_winner == 0 else 1
	_lan_force_end = true
	_lan_abort_pending_visuals()
	if _rematch_btn != null and not _lan.can_rematch():
		_rematch_btn.visible = false
		_rematch_btn.disabled = true
		_rematch_pending = false
	if battle.players.size() == 2:
		refresh()

func _on_lan_connection_failed(reason: String) -> void:
	_lan_end_reason = reason
	_lan_force_end = true
	_lan_abort_pending_visuals()

func _on_lan_peer_lost(reason: String) -> void:
	if _rematch_btn != null:
		_rematch_btn.visible = false
		_rematch_btn.disabled = true
		_rematch_pending = false
	if _lan != null and not _lan.finished:
		_lan_end_reason = reason
		_lan_force_end = true
		_lan_abort_pending_visuals()

func _on_gauntlet_rematch() -> void:
	if _leaving:
		return
	var restart: bool = GameStateData.gauntlet_cleared or GameStateData.gauntlet_failed
	var old_idx := GameStateData.gauntlet_index
	var old_wins := GameStateData.gauntlet_wins
	var old_cleared := GameStateData.gauntlet_cleared
	var old_failed := GameStateData.gauntlet_failed
	var ok: bool = GameStateData.gauntlet_restart() if restart else GameStateData.gauntlet_advance()
	if not ok:
		sum_title.text = "挑战进度已结束，请返回选卡"
		return
	GameStateData.char_id = GameStateData.gauntlet_char_id
	GameStateData.yc_name = GameStateData.gauntlet_yc_name
	_leaving = true
	_rematch_btn.disabled = true
	var err: int = get_tree().change_scene_to_file("res://scenes/battle.tscn")
	if err != OK:
		_leaving = false
		_rematch_btn.disabled = false
		# 切场景失败必须回滚本场推进；重新挑战还要恢复 cleared/failed/wins，
		# 否则第二次点击会被当成「下一场」而跳过第一个对手。
		GameStateData.gauntlet_index = old_idx
		if restart:
			GameStateData.gauntlet_wins = old_wins
			GameStateData.gauntlet_cleared = old_cleared
			GameStateData.gauntlet_failed = old_failed
		sum_title.text = "进入下一场失败（错误码 %d），请再点一次" % err

func _on_rematch() -> void:
	if _rematch_pending or _leaving or not is_inside_tree():
		return
	if _gauntlet_mode:
		_on_gauntlet_rematch()
		return
	if _lan == null:
		# 单机「再来一局」：沿用当前角色/曜彩重开一局，与联机按钮同文案、
		# 同位置、同样式，避免结算页两种模式看起来不一样。
		_rematch_pending = true
		_rematch_btn.disabled = true
		_rematch_btn.text = "再来一局"
		_primary.apply(_rematch_btn, false, true)
		_leaving = true
		var err: int = get_tree().change_scene_to_file("res://scenes/battle.tscn")
		if err != OK:
			_leaving = false
			_rematch_pending = false
			_rematch_btn.disabled = false
			_primary.apply(_rematch_btn, false)
			sum_title.text = "重新开局失败（错误码 %d），请再点一次" % err
		return
	if _rematch_pending or not _lan.can_rematch():
		return
	_rematch_pending = true
	_rematch_btn.disabled = true
	_rematch_btn.text = "等待对方…"
	_primary.apply(_rematch_btn, false, true)
	_lan.request_rematch()

func _on_lan_rematch_state(host_ready: bool, client_ready: bool) -> void:
	if _rematch_btn == null or _leaving:
		return
	var other_ready: bool = client_ready if _lan_host else host_ready
	if _rematch_pending:
		_rematch_btn.text = "双方已准备…" if other_ready else "等待对方…"
	elif other_ready:
		_rematch_btn.text = "对手已准备，再来一局"

func _on_lan_rematch_go() -> void:
	if _leaving or not is_inside_tree():
		return
	_leaving = true
	var err: int = get_tree().change_scene_to_file("res://scenes/select.tscn")
	if err != OK:
		_leaving = false
		sum_title.text = "返回选卡失败（错误码 %d），请再点一次" % err

# 单挑中科大的单场结算：记录一次结果（防重复调用），并返回标题/按钮所需进度。
func _gauntlet_summary_data() -> Dictionary:
	# 挑战状态在战斗中被清空/破坏时不要显示「第 1/0 场」：降级为只可返回选卡。
	if not GameStateData.gauntlet_is_valid():
		return {"invalid": true, "total": 0, "index": 0, "win": false,
			"wins": 0, "cleared": false, "failed": false}
	var total := GameStateData.gauntlet_total()
	var idx := clampi(GameStateData.gauntlet_index, 0, maxi(0, total - 1))
	var win: bool = battle.winner == 0
	if not _gauntlet_result_recorded:
		_gauntlet_result_recorded = true
		if win:
			GameStateData.gauntlet_record_win()
		else:
			GameStateData.gauntlet_record_loss()
	return {
		"total": total, "index": idx, "win": win,
		"wins": GameStateData.gauntlet_wins,
		"cleared": GameStateData.gauntlet_cleared,
		"failed": GameStateData.gauntlet_failed,
	}

# 单挑中科大的总结按钮：下一场是主操作；失败/通关后提供重新挑战，返回选卡始终保留。
func _setup_gauntlet_summary_buttons(g: Dictionary) -> void:
	sum_btn.text = "返回选卡"
	_primary.apply_primary(sum_btn, true)
	if _rematch_btn == null:
		return
	if bool(g.get("invalid", false)):
		_rematch_btn.visible = false
		_rematch_btn.disabled = true
		_rematch_pending = false
		return
	_rematch_btn.visible = true
	_rematch_btn.disabled = false
	_rematch_pending = false
	if bool(g.win) and not bool(g.cleared) and not bool(g.failed):
		_rematch_btn.text = "下一场"
		_primary.apply_primary(_rematch_btn, true)
		_primary.apply(sum_btn, false)
	else:
		_rematch_btn.text = "重新挑战"
		_primary.apply(_rematch_btn, false)

func _show_summary() -> void:
	_hide_yc_popup()
	_close_glossary()
	_end_die_drag(false)
	# 终局可能发生在投骰/重投演出中途（如断线/超时）：收起演出层并恢复骰行，
	# 避免总结页后面还留着一个 3D 投骰视口或半隐藏的骰行。
	_set_sum_phase_hidden(true)
	_active_idx = -1
	roll_view.visible = false
	# 我方已提交时候选行已被右下所选块替代；收面板时不要重新露出候选行压住所选块。
	dice_row.visible = not player_dice_block.visible
	enemy_dice.visible = true
	_human_active = false
	_lan_abort_pending_visuals()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.14, 0.17, 1.0)
	sb.border_color = Color(0.45, 0.48, 0.55)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sum_panel.add_theme_stylebox_override("panel", sb)
	var result_text := "对局中断" if battle.winner < 0 else ("你赢了！" if battle.winner == 0 else "你输了")
	var title := "对局结束：%s" % result_text
	# 单机/联机都保留第二行结束原因，标题高度一致；单机正常 KO 显示“正常结束”。
	if _lan != null and _lan_end_reason != "":
		title += "\n%s" % _lan_end_reason
	else:
		title += "\n正常结束" if battle.winner >= 0 else "\n对局中断"
	var g := {}
	if _gauntlet_mode:
		g = _gauntlet_summary_data()
		if bool(g.get("invalid", false)):
			title = "单挑中科大：挑战数据已失效\n请返回选卡重新开始"
		elif bool(g.win):
			if bool(g.cleared):
				title = "单挑中科大：通关！\n已击败全部 %d 个学院" % int(g.total)
			else:
				var next_name := GameStateData.gauntlet_opponent_name_at(int(g.index) + 1)
				title = "挑战继续：第 %d/%d 场胜利\n下一场：%s（AI）" % [
					int(g.index) + 1, int(g.total), next_name]
		else:
			title = "单挑中科大：挑战失败\n第 %d/%d 场止步" % [
				int(g.index) + 1, int(g.total)]
	sum_title.text = title
	# 单机/联机共用同一个结算页按钮文案；联机返回选卡仍会结束本次会话。
	sum_btn.text = "返回选卡"
	var title_color := Color(0.82, 0.84, 0.90)
	if battle.winner == 0:
		title_color = Color(1.0, 0.85, 0.3)
	elif battle.winner == 1:
		title_color = Color(1.0, 0.4, 0.35)
	sum_title.add_theme_color_override("font_color", title_color)
	sum_stats.text = (GlossaryPanel.kw_bbcode(_summary_text()))
	if _gauntlet_mode:
		_setup_gauntlet_summary_buttons(g)
	elif _rematch_btn != null:
		_rematch_btn.visible = _lan == null or _lan.can_rematch()
		_rematch_btn.disabled = false
		_rematch_btn.text = "再来一局"
		_rematch_pending = false
		if _lan != null:
			_primary.apply(_rematch_btn, false)
	summary_view.visible = true
	# 先让面板以目标宽度完成一次布局：RichTextLabel 在宽度 1px 时 fit_content 会把最小高度
	# 算成逐字竖排的 1700+px；布局后再按实际换行高度收面板，避免固定 520px 的中部空白
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_fit_sum_panel()

func _open_round_ui() -> void:
	# 单机与联机主机共用的回合开始：开回合、清高亮、刷新骰行。
	# 这里不预投双方：每人只在自己的阶段投掷并播放演出。预投会让首回合防御方
	# 在尚未投骰时就提前露出真实结果；未投掷的骰子现在统一显示占位「1」。
	battle.round_open()
	_end_die_drag(true)   # 新回合开始不能带着上一回合的拖拽状态/迟到的 pressed
	_sel.clear()   # 上回合的高亮不带到新回合（human_phase 开始时会再清一次）
	_en_rolled = bool(battle.players[1].rolled)
	_en_committed = false
	_active_idx = -1
	_clear_enemy_preview()
	_lan_cur_phase = ""
	_reset_sum_hidden()
	dice_row.visible = true   # 新回合恢复候选行（上回合所选块已随 sel 清空隐藏）
	refresh()

# 单机与联机主机共用的结算大字：保证两种模式的攻防/主伤害/掉血文案完全一致。
func _settle_round_ui(def_skipped: bool) -> Dictionary:
	_set_sum_phase_hidden(true)
	var def_idx: int = 1 - battle.attacker
	var hp_before: int = battle.players[def_idx].hp
	var ended_early: bool = battle.winner >= 0
	var s: Dictionary = battle.settle()
	var hp_after: int = battle.players[def_idx].hp
	var lost: int = maxi(0, hp_before - hp_after)
	var diff: int = maxi(0, s.atk - s.def)
	var settled_ko: bool = battle.winner >= 0
	var notes: Array = _settle_notes(def_skipped, ended_early, settled_ko, s, diff)
	var note := "" if notes.is_empty() else "（%s）" % "、".join(notes)
	# 「主伤害」= 结算公式算出的名义伤害（溢出击杀、不屈保命时会高于实际掉血）；
	# 「共掉血」= HP 差值（含连击/荆棘/中毒），与掉血飘字、战绩统计同口径
	big.text = "攻击值 %d ｜ 防御值 %d\n差值 %d ｜ 主伤害 %d%s\n守方生命 %d → %d（共掉血 %d）" % [
		s.atk, s.def, diff, s.dmg, note, hp_before, hp_after, lost]
	refresh()
	return s

func _round_ui() -> void:
	_open_round_ui()
	var order := [[battle.attacker, "attack"], [1 - battle.attacker, "defense"]]
	var def_skipped := false
	for step in order:
		# 攻方 commit 阶段的瞬伤可能已击倒守方：不再给已阵亡方显示防御回合
		if battle.winner >= 0:
			def_skipped = true
			break
		var idx: int = step[0]
		var phase: String = step[1]
		banner.text = "%s%s" % ["你" if idx == 0 else "敌方", "进攻" if phase == "attack" else "防御"]
		big.text = ""
		await _phase_ui(idx, phase)
		if not is_inside_tree():
			return
	_settle_round_ui(def_skipped)
	if not await _wait(2.0):
		return
	if not battle.round_close():
		push_warning("battle_ui: round_close 被拒绝（round=%d）" % battle.round)
	refresh()

# 结算横幅注记：区分「防御阶段已跳过」「commit 已分胜负」「结算中（荆棘/中毒等）分出胜负」
# 与「力场挡下」——后三种都会让主伤害为 0，不能仅凭 dmg==0 判定为力场
func _settle_notes(def_skipped: bool, ended_early: bool, settled_ko: bool, s: Dictionary, diff: int) -> Array:
	var notes: Array = []
	if def_skipped:
		notes.append("守方已被击倒，防御阶段跳过")
	elif ended_early:
		notes.append("攻方已被击倒，伤害不再结算")
	elif settled_ko and s.dmg == 0 and s.get("dmg2", 0) == 0 and s.get("counter", 0) == 0:
		notes.append("结算中已分出胜负，主伤害未造成")
	elif s.get("pierce", false):
		notes.append("洞穿：无视防御")
	elif s.dmg == 0 and diff > 0:
		notes.append("力场挡下")
	if s.get("dmg2", 0) > 0:
		var combo_n: int = int(s.get("combo_n", 1))
		if combo_n > 1:
			notes.append("连击 %d（%d 段）" % [s.dmg2, combo_n])
		else:
			notes.append("连击 %d" % s.dmg2)
	return notes

func _phase_ui(idx: int, phase: String) -> void:
	_lan_cur_phase = phase
	_active_idx = idx
	_clear_enemy_preview()
	battle.roll_phase(idx)
	if idx == 1:
		_en_rolled = true
	# 投骰演出期间隐藏对应骰行，避免静态 3D 骰提前露出停骰结果（演出与重投共用 _animate_roll）
	var row: Control = dice_row if idx == 0 else enemy_dice
	_set_sum_anim_hidden(true)
	row.visible = false
	refresh()
	if not await _animate_roll(battle.players[idx].dice, idx):
		return
	if idx == 0:
		await _human_phase(phase)
	else:
		await _ai_phase(idx, phase)

# 单次投骰/重投演出：只把传入的骰子放进 3D 视口；重投走 quick 短版动画
# sync=true 仅联机使用：两端按同一批 die.id/点数算出同一段翻滚轨迹。
# 返回 false 表示节点已离开场景树（调用方应立即收手）；动画超时则强制继续并返回 true
func _animate_roll(dice: Array, idx: int, quick: bool = false, sync: bool = false) -> bool:
	var row: Control = dice_row if idx == 0 else enemy_dice
	_set_sum_anim_hidden(true)
	row.visible = false
	if idx == 1:
		enemy_dice_label.visible = false   # 骰行隐藏时标题也别悬在空处
	if dice.is_empty():
		row.visible = true
		if idx == 1:
			enemy_dice_label.visible = enemy_dice_label.text != ""
		_set_sum_anim_hidden(false)
		return is_inside_tree()
	roll_view.visible = true
	# 先挂 finished 再启动演出：即使 DiceRoll 将来在无骰/异常路径同步 emit，
	# 也不会错过信号而白等 8 秒看门狗。旧回调若因异常路径残留，先断开防串台。
	if _roll_cb.is_valid() and roller.finished.is_connected(_roll_cb):
		roller.finished.disconnect(_roll_cb)
	_roll_done = false
	_roll_cb = func() -> void: _roll_done = true
	roller.finished.connect(_roll_cb, CONNECT_ONE_SHOT)
	if idx == 0:
		roller.roll(dice, [], quick, 1.0, sync)
	else:
		roller.roll([], dice, quick, 1.0, sync)
	# 看门狗：dice_roll 异常/信号丢失时不能让整个回合永久等待。
	# 用真实时间而非缩放 delta：ui_stress 的 time_scale=60 下单帧 delta 可能 >8，
	# 会把正常演出误判成超时（2026-12-02 复查实测）。
	var deadline := Time.get_ticks_msec() + 8000
	while not _roll_done and Time.get_ticks_msec() < deadline:
		if not is_inside_tree():
			if is_instance_valid(roller) and roller.finished.is_connected(_roll_cb):
				roller.finished.disconnect(_roll_cb)
			return false
		await get_tree().process_frame
	if not is_inside_tree():
		return false
	if is_instance_valid(roller) and roller.finished.is_connected(_roll_cb):
		roller.finished.disconnect(_roll_cb)
	if not _roll_done:
		push_warning("battle_ui: 投骰演出超时，强制继续")
	roll_view.visible = false
	row.visible = true
	if idx == 1:
		enemy_dice_label.visible = enemy_dice_label.text != ""
	_arm_views(_die_views if idx == 0 else _enemy_views)
	_set_sum_anim_hidden(false)
	return is_inside_tree()

# 曜彩骰投掷的 3D 演出：普通骰在 _phase_ui 已有演出，曜彩骰此前只在 2D 行直接出现、无动画
func _animate_yaocai(idx: int) -> bool:
	var yc_die: Die = null
	for d in battle.players[idx].dice:
		if d.is_yaocai():
			yc_die = d
			break
	if yc_die == null:
		return true
	var ok: bool = await _animate_roll([yc_die], idx)
	return ok

func _ai_phase(idx: int, phase: String) -> void:
	var p: Dictionary = battle.players[idx]
	if battle.yaocai_usable(idx, phase) and ai.choose_yaocai(p, phase):
		if battle.roll_yaocai(idx, phase):
			refresh()
			if not await _animate_yaocai(idx):
				return
	if phase == "attack":
		while battle.rerolls_left(idx) > 0:
			var picks: Array = ai.choose_reroll(p)
			if picks.is_empty():
				break
			# do_reroll 会把命定曜彩骰强制加入并返回实际重投集合，演出必须用它
			picks = battle.do_reroll(idx, picks)
			if picks.is_empty():
				break
			if not await _animate_roll(picks, idx, true):
				return
			refresh()
	var count: int = battle.selection_count(idx, phase)
	var sel: Array = ai.choose_selection(p, phase, count)
	if not battle.commit_selection(idx, phase, sel):
		# AI 选骰异常时用空选兜底（commit 会自动补足/截断），避免整局在没有有效提交的情况下结算
		push_warning("battle_ui: AI commit 被拒绝（idx=%d phase=%s），改用空选兜底" % [idx, phase])
		if not battle.commit_selection(idx, phase, []):
			push_error("battle_ui: AI 空选兜底仍被拒绝（idx=%d phase=%s）" % [idx, phase])
	_en_committed = true
	_active_idx = -1   # AI 已提交：中心改为隐藏，敌合计贴在其骰块下方
	# AI 是一次性提交选骰：提交后在中场停留 0.9 秒，让玩家看清其合计再进入结算
	refresh()
	if not await _wait(0.9):
		return
	refresh()

func _lan_local_action_done() -> void:
	# 主机本地阶段使用曜彩/重投也算一次动作，重置“60 秒无动作”计时。
	if _lan != null and _lan_host:
		_lan_human_deadline_ms = Time.get_ticks_msec() + lan_action_timeout_ms

func _human_phase(phase: String) -> void:
	_phase = phase
	_lan_cur_phase = phase
	_active_idx = 0
	_end_die_drag(true)   # 阶段切换时清掉上一阶段残留的拖拽
	_sel.clear()
	_clear_enemy_preview()
	_reset_sum_hidden()
	_need = battle.selection_count(0, phase)
	_phase_done = false
	_human_active = true
	_lan_send_preview()   # 清掉上一段留在对手界面的实时合计
	refresh()
	# 不直接 await 信号：confirm 失败/节点释放/winner 已定时也要能退出，避免永久软锁
	while not _phase_done and battle.winner < 0 and is_inside_tree() and not _lan_force_end:
		# 客机的重投/曜彩要让主机参与结算：动作 ACK 到达前本阶段仍处于等待中，
		# 但主机发来的 3D 动画必须在这里先播完，否则骰行会一直保持快照里的隐藏状态。
		# 不能只依赖 _run_lan_view 的队列：它此时正 await 本函数。
		if _lan != null and not _lan_host and not _lan_animating \
				and not _lan_anim_queue.is_empty():
			var anim: Dictionary = _lan_anim_queue.pop_front()
			var resume_human: bool = _human_active
			if not await _lan_play_anim(anim):
				return
			if not is_inside_tree():
				return
			if resume_human and not _lan_action_pending and battle.winner < 0:
				_human_active = true
				refresh()
			continue
		if _lan != null and _lan_host and _lan_human_deadline_ms > 0 \
				and Time.get_ticks_msec() > _lan_human_deadline_ms:
			_lan_end_reason = "操作超时（主机）"
			battle.winner = 1 - _lan_local_idx
			_lan_publish("timeout", {"active": -1})
			_lan_force_end = true
			break
		await get_tree().process_frame
	_human_active = false
	_active_idx = -1
	if is_inside_tree():
		refresh()   # 场景已释放时不得再刷 UI（会创建 Tween/触发延迟渲染）

func _on_die(d: Die) -> void:
	if not _human_active:
		return
	# 拖拽已经处理过起点：本次 release 的 pressed 不能再 toggle 一次。
	if _drag_active and _drag_moved and d == _drag_start:
		_end_die_drag(true)
		return
	if d == _drag_suppress_die:
		if Time.get_ticks_msec() <= _drag_suppress_until:
			return
		_drag_suppress_die = null
	if _is_mingding(d):
		return
	if _sel.has(d):
		_sel.erase(d)
	else:
		_sel.append(d)
	_lan_send_preview()
	refresh()

# 拖拽选骰：按下时只记录起点，滑动到另一颗骰子后才进入拖拽（简单点击仍走原 toggle）。
# 起点原本未选 → 整段拖拽选择；起点原本已选 → 整段拖拽取消；命定骰不可取消。
func _on_die_button_down(d: Die) -> void:
	if not _human_active or d == null or _is_mingding(d):
		return
	_end_die_drag(false)   # 上一段异常未收尾/重复按下时先清状态，不继承 suppress
	_drag_suppress_die = null
	_drag_active = true
	_drag_select = not _sel.has(d)
	_drag_start = d
	_drag_moved = false
	_drag_touched.clear()
	_drag_touched[d] = true
	set_process(true)

func _on_die_button_up(d: Die) -> void:
	if _drag_active and d == _drag_start:
		_end_die_drag(true)

func _end_die_drag(suppress_click: bool = true) -> void:
	if not _drag_active:
		return
	if suppress_click and _drag_moved and _drag_start != null:
		_drag_suppress_die = _drag_start
		_drag_suppress_until = Time.get_ticks_msec() + 200
	_drag_active = false
	_drag_start = null
	_drag_moved = false
	_drag_touched.clear()
	set_process(false)

func _drag_apply(d: Die) -> bool:
	if d == null or _is_mingding(d):
		return false
	if _drag_select:
		if _sel.has(d):
			return false
		_sel.append(d)
		return true
	if not _sel.has(d):
		return false
	_sel.erase(d)
	return true

# 滑过一颗新骰子：首次离开起点时把起点也按同一状态处理，之后每颗只处理一次。
func _drag_hit(d: Die) -> void:
	if not _drag_active or not _human_active or d == null:
		return
	if d == _drag_start or _drag_touched.has(d):
		return
	_drag_touched[d] = true
	var changed := false
	if not _drag_moved:
		_drag_moved = true
		changed = _drag_apply(_drag_start)
	if _drag_apply(d):
		changed = true
	if changed:
		_lan_send_preview()
		refresh()

func _drag_check_at(pos: Vector2) -> void:
	if not _drag_active:
		return
	for d in _die_views:
		var v: DieView = _die_views[d]
		if not v.visible or not v.is_interactive():
			continue
		if v.get_global_rect().has_point(pos):
			_drag_hit(d)
			return

# 拖拽期间用全局 _input 跟踪鼠标（GUI 的 Button/提示会拦截事件，不能只靠 _gui_input）。
func _input(event: InputEvent) -> void:
	if not _drag_active:
		return
	if not _human_active:
		_end_die_drag(false)
		return
	if event is InputEventMouseMotion:
		_drag_check_at((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			_end_die_drag(true)

# 松开在窗口外/阶段被外部结束时兜底收尾；只在拖拽期间检查，平时开销可忽略。
func _process(_delta: float) -> void:
	if not _drag_active:
		return
	if not _human_active or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_end_die_drag(true)

func _on_kw_meta(meta: Variant) -> void:
	glossary.open(str(meta))

# 关闭效果显示：动作按钮/终局时调用，避免非模态面板继续盖住骰行、结算横幅或战绩页
func _close_glossary() -> void:
	if glossary != null:
		glossary.visible = false

# Esc 关闭当前弹窗（曜彩/效果显示）；不抢占按钮的鼠标操作
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo or key.keycode != KEY_ESCAPE:
		return
	if yc_popup.visible:
		_hide_yc_popup()
		get_viewport().set_input_as_handled()
	elif glossary != null and glossary.visible:
		glossary.visible = false
		get_viewport().set_input_as_handled()

func _summary_text() -> String:
	# LAN 客机可能在首份快照前就断线：此时 Battle 还没有双方玩家，不能访问 players[0/1]。
	if battle.players.size() != 2:
		return "对局未建立或已中断。"
	# round_close 每回合结束都 round+=1（终局那回合也不例外），故实际打完的回合数 = battle.round - 1
	# 用 BBCode 表格固定三列，避免名字长短不同导致「造成/承受」数字错位
	var lines: Array = [
		"总回合数 %d" % (battle.round - 1),
		"[table=3,3]",
		"[cell][color=#9aa0ad]玩家[/color][/cell]"
		+ "[cell][color=#9aa0ad]造成伤害[/color][/cell]"
		+ "[cell][color=#9aa0ad]承受伤害[/color][/cell]",
	]
	for i in [0, 1]:
		var p: Dictionary = battle.players[i]
		var st: Dictionary = battle.stats[i]
		var fx_parts: Array = []
		for op in st.fx:
			fx_parts.append("%s×%d" % [_fx_name(op), st.fx[op]])
		var name_text: String = "%s（%s）" % [p.cfg.name, "你" if i == 0 else "敌"]
		if fx_parts.size() > 0:
			name_text += "\n[color=#9aa0ad]　触发：%s[/color]" % "、".join(fx_parts)
		lines.append("[cell]%s[/cell][cell][color=#ffb366]%d[/color][/cell][cell]%d[/cell]" % [
			name_text, st.dmg_dealt, st.dmg_taken])
	lines.append("[/table]")
	if _lan != null:
		lines.append("[color=#9aa0ad]本次会话：主机 %d 胜 － 客机 %d 胜[/color]" % [
			_lan.host_wins, _lan.client_wins])
	if _gauntlet_mode and GameStateData.gauntlet_active:
		lines.append("[color=#9aa0ad]单挑中科大：第 %d/%d 场 · 已胜 %d 场[/color]" % [
			GameStateData.gauntlet_index + 1, GameStateData.gauntlet_total(),
			GameStateData.gauntlet_wins])
	return "\n".join(lines)

func _fx_name(op: String) -> String:
	return str(FX_NAMES.get(op, op))

# 曜彩弹窗窄窗口适配：基准 580×500，右缘 40px 固定；窗口变窄时整体收窄，
# 六面卡片从 3 列降为 2/1 列并同步降低卡片最小宽度，避免固定尺寸把弹窗顶出屏幕
func _fit_yc_popup(vp: Vector2 = Vector2.ZERO) -> void:
	vp = _viewport_size(vp)
	var w: float = minf(YC_POPUP_BASE.x, maxf(vp.x - YC_POPUP_MARGIN * 2.0, 240.0))
	var h: float = minf(YC_POPUP_BASE.y, maxf(vp.y - YC_POPUP_TOP - YC_POPUP_MARGIN, 220.0))
	yc_popup.offset_left = -YC_POPUP_MARGIN - w
	yc_popup.offset_right = -YC_POPUP_MARGIN
	yc_popup.offset_top = YC_POPUP_TOP
	yc_popup.offset_bottom = YC_POPUP_TOP + h
	var cols: int = 3
	if w < 520.0:
		cols = 2
	if w < 360.0:
		cols = 1
	yc_faces.columns = cols
	var cell_w: float = minf(170.0, (w - 48.0 - 10.0 * float(cols - 1)) / float(cols))
	cell_w = maxf(90.0, cell_w)
	for c in yc_faces.get_children():
		if c is Control:
			(c as Control).custom_minimum_size = Vector2(cell_w, 94.0)

# 战绩面板：宽度基准 1040 居中；高度取内容最小高度（上限 520），
# 避免固定高度在战绩行数少时留下大片空白，窄窗口下同时受视口约束
func _fit_sum_panel(vp: Vector2 = Vector2.ZERO) -> void:
	vp = _viewport_size(vp)
	var w: float = minf(SUM_PANEL_BASE.x, maxf(vp.x - 48.0, 320.0))
	var max_h: float = minf(SUM_PANEL_BASE.y, maxf(vp.y - 48.0, 240.0))
	var content_h: float = sum_panel.get_combined_minimum_size().y
	var h: float = clampf(content_h, minf(SUM_PANEL_MIN_H, max_h), max_h)
	sum_panel.offset_left = -w * 0.5
	sum_panel.offset_right = w * 0.5
	sum_panel.offset_top = -h * 0.5
	sum_panel.offset_bottom = h * 0.5

func _viewport_size(vp: Vector2) -> Vector2:
	return get_viewport_rect().size if vp == Vector2.ZERO else vp

func _on_yc() -> void:
	if not _human_active or battle.players[0].yc_name == "":
		return
	_close_glossary()
	if yc_popup.visible:
		_hide_yc_popup()
		return
	var p: Dictionary = battle.players[0]
	yc_title.text = "曜彩「%s」" % p.yc_name
	yc_intro.text = (GlossaryPanel.kw_bbcode(GameData.YAOCAI[p.yc_name].intro))
	for c in yc_faces.get_children():
		yc_faces.remove_child(c)
		c.queue_free()
	for f in GameData.YAOCAI[p.yc_name].faces:
		yc_faces.add_child(_make_face_cell(f))
	_fit_yc_popup()
	var reason: String = battle.yaocai_reason(0, _phase)
	yc_uses.text = "本局还可使用%d次" % p.yc_uses
	if reason != "":
		yc_uses.text += "\n当前不可用：%s" % reason
	yc_use_btn.disabled = reason != ""
	_primary.apply_primary(yc_use_btn, not yc_use_btn.disabled)
	yc_dim.visible = true
	yc_popup.visible = true

# 曜彩六面表：每面一张卡片（点数 + 效果）。此前用 fit_content 的 RichTextLabel 直接塞进
# GridContainer，最小宽度为 0，被挤成一字一列的竖条，六面内容完全看不出来
func _make_face_cell(f: Dictionary) -> Control:
	var cell := PanelContainer.new()
	cell.custom_minimum_size = Vector2(170, 94)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.10, 0.15, 0.95)
	sb.border_color = Color(0.55, 0.45, 0.95) if f.fx.size() > 0 else Color(0.33, 0.34, 0.42)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	cell.add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	cell.add_child(box)
	var pts := Label.new()
	pts.text = "%d点" % f.points
	pts.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pts.add_theme_font_size_override("font_size", 32)
	pts.add_theme_color_override("font_color", Color(0.93, 0.94, 0.98))
	box.add_child(pts)
	var fx_text: String = _fx_list_text(f.fx) if f.fx.size() > 0 else "无效果"
	var fx := RichTextLabel.new()
	fx.bbcode_enabled = true
	fx.fit_content = true
	fx.scroll_active = false
	fx.text = ("[center]%s[/center]" % GlossaryPanel.kw_bbcode(fx_text))
	fx.add_theme_font_size_override("normal_font_size", 20)
	fx.add_theme_color_override("default_color",
		Color(1.0, 0.85, 0.4) if f.fx.size() > 0 else Color(0.62, 0.62, 0.62))
	fx.meta_clicked.connect(_on_kw_meta)
	box.add_child(fx)
	return cell

func _on_yc_use() -> void:
	if not _human_active:
		return
	_close_glossary()
	_hide_yc_popup()
	if _lan != null and not _lan_host:
		if _lan_action_pending or not battle.yaocai_usable(0, _phase):
			return
		var seq := _lan.send_action({"type": LanProtocol.ACTION_YAOCAI, "phase": _phase,
			"round": battle.round})
		if seq <= 0:
			info_label.text = "[center]联机动作发送失败，请重试[/center]"
			return
		_lan_pending_seq = seq
		_lan_pending_kind = LanProtocol.ACTION_YAOCAI
		_lan_action_pending = true
		# 等主机用同一批骰子广播动画；ACK/动画结束前不恢复输入。
		_human_active = false
		_set_sum_anim_hidden(true)
		refresh()
		return
	if battle.yaocai_usable(0, _phase):
		var before: int = battle.players[0].dice.size()
		if not battle.roll_yaocai(0, _phase):
			return
		var new_dice: Array = battle.players[0].dice.slice(before)
		# 使用曜彩属于有效动作：先重置超时，再播放演出（演出时间不能吃掉余量）。
		_lan_local_action_done()
		# 保留已选骰：追加曜彩骰不会改变 _need，旧选择仍是合法选择；
		# 演出结束后的 refresh 会自动补入命定骰（若掷出命定面）。
		_human_active = false   # 演出期间锁定输入，避免动画中点选/确认
		_set_sum_anim_hidden(true)
		# 先广播快照再演出，客机才能与主机同时播放同一个曜彩骰动画。
		if _lan_host:
			_lan_publish_anim("yaocai", 0, _phase, new_dice)
		refresh()
		if not await _animate_roll(new_dice, 0, false, _lan != null):
			return
		if not is_inside_tree():
			return
		_human_active = battle.winner < 0
		_lan_send_preview()   # 曜彩可能追加命定骰，实时合计要跟着更新
		refresh()

func _hide_yc_popup() -> void:
	yc_popup.visible = false
	yc_dim.visible = false

func _on_yc_close() -> void:
	_hide_yc_popup()

func _on_reroll() -> void:
	if not _human_active or battle.winner >= 0:
		return
	if _phase != "attack" or battle.rerolls_left(0) <= 0 or _sel.size() < 1:
		return
	_close_glossary()
	if _lan != null and not _lan_host:
		if _lan_action_pending:
			return
		var ids: Array = []
		for d in _sel:
			ids.append(int(d.id))
		var seq := _lan.send_action({"type": LanProtocol.ACTION_REROLL, "phase": _phase,
			"round": battle.round, "die_ids": ids})
		if seq <= 0:
			info_label.text = "[center]联机动作发送失败，请重试[/center]"
			return
		_lan_pending_seq = seq
		_lan_pending_kind = LanProtocol.ACTION_REROLL
		_lan_action_pending = true
		# 等主机广播同一批骰子重投动画；动画/ACK 前不恢复输入。
		_human_active = false
		_set_sum_anim_hidden(true)
		refresh()
		return
	var picks: Array = battle.do_reroll(0, _sel.duplicate())
	if picks.is_empty():
		return
	# 重投是有效动作：先重置超时，再播放重投动画。
	_lan_local_action_done()
	_human_active = false   # 演出期间锁输入，避免动画中点选/确认
	_set_sum_anim_hidden(true)   # 投骰期间隐藏中心合计，停稳后再按新点数显示
	# 不立即 refresh：先保持旧骰面，等翻滚停稳后再一次性显示新点数（少一次重建、也不剧透）
	info_label.text = ""
	dice_tip.text = ""
	_set_dice_input(false)
	btn_confirm.disabled = true
	btn_reroll.disabled = true
	btn_yc.disabled = true
	_hide_yc_popup()
	# 快照要先于动画发出：主机与客机用同一批 die.id、同一 quick=true 播放重投。
	if _lan_host:
		_lan_publish_anim("reroll", 0, _phase, picks, true)
	if not await _animate_roll(picks, 0, true, _lan != null):
		return
	if not is_inside_tree():
		return
	_human_active = battle.winner < 0
	_lan_send_preview()   # 重投后若补入命定骰，对手的实时合计同步更新
	refresh()

func _on_confirm() -> void:
	if not _human_active:
		return
	_close_glossary()
	if not _selection_ready():
		info_label.text = "[center]%s[/center]" % (
			("必须恰好选 %d 颗！" % _need) if _need > 0 else "至少选 1 颗！")
		return
	if _lan != null and not _lan_host:
		if _lan_action_pending:
			return
		var ids: Array = []
		for d in _sel:
			ids.append(int(d.id))
		var seq := _lan.send_action({"type": LanProtocol.ACTION_COMMIT, "phase": _phase,
			"round": battle.round, "die_ids": ids})
		if seq <= 0:
			info_label.text = "[center]联机动作发送失败，请重试[/center]"
			return
		_lan_pending_seq = seq
		_lan_pending_kind = LanProtocol.ACTION_COMMIT
		_lan_action_pending = true
		_human_active = false
		# 等主机 ACK 后再 _phase_done；被拒绝时恢复输入，避免客机软锁。
		_phase_done = false
		_lan_send_preview()
		refresh()
		return
	if not battle.commit_selection(0, _phase, _sel.duplicate()):
		info_label.text = "[center]提交失败，请重新选择[/center]"
		return
	_human_active = false   # 立即锁输入：commit 可能有瞬伤，避免同一帧双击二次提交
	_phase_done = true
	_active_idx = -1       # 我方已提交：中心合计收起，所选骰块出现在右下
	_lan_send_preview()     # 对手界面从“实时预览”切到提交合计
	refresh()
	if _lan_host:
		_lan_publish("commit", {"active": -1, "phase": _phase, "committer": 0})

# 血量反馈：Battle.damage()/heal() 每次扣血/回血都记一笔事件，refresh 时消费新增部分。
# 消费一条 HP 事件流（hits 或 heals）中尚未处理的部分，返回新的游标。
# 不复制数组，避免每次 refresh 都为剩余事件分配 slice；stack 由两条流共用，
# 保证同一角色同时掉血/回血时数字不会叠在同一位置。
func _flush_hp_stream(events: Array, seen: int, stack: Array, is_heal: bool) -> int:
	var total: int = events.size()
	if seen >= total:
		return total
	for i in range(seen, total):
		var raw: Variant = events[i]
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var ev: Dictionary = raw
		var idx: int = int(ev.get("target", -1))
		var amount: int = int(ev.get("amount", 0))
		if idx < 0 or idx >= stack.size() or amount <= 0:
			continue
		if is_heal:
			_heal_feedback(idx, amount, stack[idx])
		else:
			_damage_feedback(idx, amount, str(ev.get("kind", "")), stack[idx])
		stack[idx] += 1
	return total

# 伤害涵盖主伤害/连击/反击/瞬伤/荆棘/中毒（hits），回血涵盖治愈/吸血等（heals）；
# 两种数字都飘在角色血条上方：伤害红字 -N，回血蓝字 +N，来源用后缀标注。
func _flush_hp_events() -> void:
	if battle == null:
		return
	var stack := [0, 0]
	_hit_seen = _flush_hp_stream(battle.hits, _hit_seen, stack, false)
	_heal_seen = _flush_hp_stream(battle.heals, _heal_seen, stack, true)

func _flash_hp_label(idx: int, color: Color) -> void:
	var lbl: Label = enemy_hp if idx == 1 else player_hp
	var tw := create_tween()
	tw.tween_property(lbl, "modulate", color, HP_FLASH_IN)
	tw.tween_property(lbl, "modulate", Color.WHITE, HP_FLASH_OUT)

func _damage_feedback(idx: int, amount: int, kind: String, stack: int) -> void:
	if amount <= 0:
		return
	var kind_txt: String = HIT_KIND_TEXT.get(kind, "")
	var txt: String = ("-%d" % amount) + ("" if kind_txt == "" else " %s" % kind_txt)
	_flash_hp_label(idx, HP_DAMAGE_FLASH)
	_spawn_hp_float(idx, txt, HP_DAMAGE_COLOR,
		HP_FLOAT_FONT_SIZE if kind_txt == "" else HP_FLOAT_FONT_SIZE_KIND, stack)

func _heal_feedback(idx: int, amount: int, stack: int) -> void:
	if amount <= 0:
		return
	_flash_hp_label(idx, HP_HEAL_COLOR)
	_spawn_hp_float(idx, "+%d" % amount, HP_HEAL_COLOR, HP_FLOAT_FONT_SIZE, stack)

# 在角色血条上方生成飘字：敌方血条在屏幕顶部，同批多笔向下错开避免出屏；
# 我方在底部则向上错开。数字先居中在血条正上方，再向上飘并淡出。
func _spawn_hp_float(idx: int, text: String, color: Color, font_size: int, stack: int) -> void:
	var bar: ProgressBar = enemy_hp_bar if idx == 1 else player_hp_bar
	var f := Label.new()
	f.text = text
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fs: int = mini(font_size, HP_FLOAT_FONT_SIZE_ENEMY) if idx == 1 else font_size
	f.add_theme_font_size_override("font_size", fs)
	f.add_theme_color_override("font_color", color)
	f.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	f.add_theme_constant_override("outline_size", HP_FLOAT_OUTLINE)
	add_child(f)
	f.size = f.get_combined_minimum_size()
	var x: float = bar.global_position.x + (bar.size.x - f.size.x) * 0.5
	var y: float = bar.global_position.y - f.size.y - 10.0
	if idx == 1:
		# 敌方条贴着屏幕上沿：缩一号字、贴着顶边排开，避免数字被裁或盖住血条。
		y = maxf(HP_FLOAT_TOP_MARGIN, y)
		if stack > 0:
			var side: float = -1.0 if stack % 2 == 1 else 1.0
			x += side * float((stack + 1) / 2) * HP_FLOAT_STACK_X
			var vp_w: float = get_viewport().get_visible_rect().size.x
			x = clampf(x, 8.0, vp_w - f.size.x - 8.0)
	else:
		y -= HP_FLOAT_STACK_Y * float(stack)
	f.global_position = Vector2(x, y)
	var tf := create_tween()
	tf.set_parallel(true)
	var target_y: float = f.global_position.y - HP_FLOAT_RISE
	if idx == 1:
		target_y = maxf(HP_FLOAT_TOP_MARGIN, target_y)   # 顶部敌方条没有足够上边距，至少留在屏幕内
	tf.tween_property(f, "global_position:y", target_y, HP_FLOAT_LIFE)
	tf.tween_property(f, "modulate:a", 0.0, HP_FLOAT_LIFE)
	tf.chain().tween_callback(f.queue_free)
