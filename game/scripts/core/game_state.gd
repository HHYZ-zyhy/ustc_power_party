class_name GameStateData
extends RefCounted

# 开局选择结果（选卡场景 → 战斗场景），静态变量跨场景保持
# 初始为空 = 首次启动未选；上一局结束后由 select_ui 据此恢复上次选择
static var char_id: String = ""
static var yc_name: String = ""
# 起始页「好友对决」进入选卡页时置 true，select_ui 消费一次后立刻清零，
# 用来打开同一套联机设置浮层；单机/联机不再维护两份不同的选卡界面。
static var lan_prompt: bool = false

# 全局声音开关（2026-12-04 用户要求关闭全部声音）：bgm.gd 与 opening.gd 的所有
# 播放点都读这一处；改回 true 即恢复开场音轨与选卡/战斗 BGM。
const SOUND_ENABLED := false

# 单机挑战模式「单挑中科大」：按选卡顺序依次挑战除自己外的所有学院 AI。
# 每场 Battle.setup 重置双方满血；输任意一场即整轮失败，全部胜利才通关。
static var gauntlet_active: bool = false
static var gauntlet_order: Array = []   # 对手 char_id，按选卡页角色顺序
static var gauntlet_index: int = 0      # 当前对手下标
static var gauntlet_wins: int = 0       # 本轮已完成胜场
static var gauntlet_char_id: String = "" # 玩家本轮固定角色
static var gauntlet_yc_name: String = "" # 玩家本轮固定曜彩
static var gauntlet_cleared: bool = false
static var gauntlet_failed: bool = false

# 通关「单挑中科大」后的彩蛋：AI 自动对战（双方都由 AI 操作，随机两个学院）。
# 只在战绩页点击「AI自动对战」时置 true；战斗页读取后消费，返回选卡/普通入口会清掉。
static var exhibition_active: bool = false

# 清空挑战状态；保留 char_id/yc_name，返回选卡页时仍恢复玩家上次选择。
static func clear_gauntlet() -> void:
	gauntlet_active = false
	gauntlet_order = []
	gauntlet_index = 0
	gauntlet_wins = 0
	gauntlet_char_id = ""
	gauntlet_yc_name = ""
	gauntlet_cleared = false
	gauntlet_failed = false

# 从选卡页启动一轮挑战：玩家角色/曜彩固定，order 由选卡页按 GameData.CHARACTERS
# 的展示顺序生成（已跳过玩家自己）。返回 false 时不修改已有状态。
static func start_gauntlet(player_char: String, player_yc: String, order: Array) -> bool:
	if not GameData.CHARACTERS.has(player_char):
		return false
	var cfg: Dictionary = GameData.CHARACTERS[player_char]
	var safe_yc := ""
	if int(cfg.yc) == 0:
		safe_yc = ""
	else:
		if player_yc == "" or not GameData.YAOCAI.has(player_yc):
			return false
		safe_yc = player_yc
	var clean: Array = []
	for raw_id in order:
		var id := str(raw_id)
		if id == player_char or not GameData.CHARACTERS.has(id) or clean.has(id):
			continue
		clean.append(id)
	if clean.is_empty():
		return false
	gauntlet_active = true
	gauntlet_order = clean
	gauntlet_index = 0
	gauntlet_wins = 0
	gauntlet_char_id = player_char
	gauntlet_yc_name = safe_yc
	gauntlet_cleared = false
	gauntlet_failed = false
	char_id = player_char
	yc_name = safe_yc
	return true

static func gauntlet_total() -> int:
	return gauntlet_order.size() if gauntlet_active else 0

static func gauntlet_current_opponent() -> String:
	if not gauntlet_active or gauntlet_index < 0 or gauntlet_index >= gauntlet_order.size():
		return ""
	return str(gauntlet_order[gauntlet_index])

static func gauntlet_opponent_name_at(idx: int) -> String:
	if idx < 0 or idx >= gauntlet_order.size():
		return ""
	var id := str(gauntlet_order[idx])
	return str(GameData.CHARACTERS.get(id, {}).get("name", id))

# 校验当前挑战状态能否进入下一场/结算：选角、曜彩、对手顺序与下标必须一致。
# 供战斗页初始化与战绩页降级使用，坏状态不能生成“第 1/0 场”或镜像对手。
static func gauntlet_is_valid() -> bool:
	if not gauntlet_active or gauntlet_order.is_empty():
		return false
	if gauntlet_index < 0 or gauntlet_index >= gauntlet_order.size():
		return false
	if gauntlet_wins < 0 or gauntlet_wins > gauntlet_order.size():
		return false
	if gauntlet_cleared and (gauntlet_failed or gauntlet_wins < gauntlet_order.size()):
		return false
	if not GameData.CHARACTERS.has(gauntlet_char_id):
		return false
	var cfg: Dictionary = GameData.CHARACTERS[gauntlet_char_id]
	if int(cfg.yc) == 0:
		if gauntlet_yc_name != "":
			return false
	elif gauntlet_yc_name == "" or not GameData.YAOCAI.has(gauntlet_yc_name):
		return false
	var seen: Dictionary = {}
	for raw_id in gauntlet_order:
		var id := str(raw_id)
		if id == gauntlet_char_id or not GameData.CHARACTERS.has(id) or seen.has(id):
			return false
		seen[id] = true
	return true

# 记录一场胜利；全部胜利时置 cleared。重复调用在已通关后返回 false。
static func gauntlet_record_win() -> bool:
	if not gauntlet_active or gauntlet_cleared or gauntlet_failed:
		return false
	gauntlet_wins += 1
	if gauntlet_wins >= gauntlet_total():
		gauntlet_cleared = true
	return true

static func gauntlet_record_loss() -> void:
	if gauntlet_active and not gauntlet_cleared:
		gauntlet_failed = true

# 进入下一个对手；失败/通关/越界时返回 false，调用方不得切场景。
static func gauntlet_advance() -> bool:
	if not gauntlet_active or gauntlet_cleared or gauntlet_failed:
		return false
	if gauntlet_index + 1 >= gauntlet_order.size():
		return false
	gauntlet_index += 1
	return true

# 从第一场重新挑战；保留玩家角色/曜彩与对手顺序。
static func gauntlet_restart() -> bool:
	if not gauntlet_active or gauntlet_order.is_empty():
		return false
	gauntlet_index = 0
	gauntlet_wins = 0
	gauntlet_cleared = false
	gauntlet_failed = false
	char_id = gauntlet_char_id
	yc_name = gauntlet_yc_name
	return true

# 进入战斗前统一校验：非法角色回退 physics；无曜彩角色清空；非法曜彩回推荐
# 注意：不把“有效角色 + 空曜彩”强行改成推荐，保持直接跑 battle.tscn 的调试路径
static func sanitize() -> void:
	if GameData.CHARACTERS.is_empty():
		return
	var changed := false
	if char_id == "" or not GameData.CHARACTERS.has(char_id):
		char_id = "physics"
		changed = true
	var cfg: Dictionary = GameData.CHARACTERS[char_id]
	if int(cfg.yc) == 0:
		yc_name = ""
	elif yc_name != "" and not GameData.YAOCAI.has(yc_name):
		yc_name = str(cfg.yc_reco)
	elif changed and yc_name == "":
		yc_name = str(cfg.yc_reco)
