# D:\warrior party — 文件夹说明

> 科大战力党（骰子对战游戏）项目根目录。接手先读 `AGENTS.md`（硬规则速查），再读 `CONTEXT.md`（背景与架构），规则读 `DESIGN.md`，Godot 操作读 `GODOT_GUIDE.md`。本文件是**项目概览与文件夹用途登记表**，新添文件必须在此登记一行。
> 最后校订：2026-12-06（第三轮代码稳定性/联机加固 + 小性能优化：结算屏障/快照语义校验/暂停与终局收口/客机坏快照断线/骰子悬停与 HP 文本缓存；PVE / 单挑中科大 / 联机 1v1 流程与视觉一致性复查：LAN 对手预览补金边；快照顶层容器加固 + AI 点亮轻量刷新 + DiceRoll 按需随机源；PVE AI 选骰演出：逐颗点亮 → 重投/确认；快照深层类型加固 + 联机意图校验 + 投骰视口空闲停更；P3 AI 强化：7 院参考 + 后补五院/防御 + 期望值重投 + `tests/ai.gd` 55 项；联机开局鲁棒性/网络 meta 加固 + 可维护性收口；联机画面与 PVE 对齐；先手硬币 3D 演出 + 贴图/抛掷动画/结果展示/资源缓存 + 抛掷提速/动画精修/文案「先手/后手」+ 开局骰子出现粒子；战报伤害句式收口；选骰提示缓存 + 逐骰求值复用；按钮手型光标随可用性同步；战报增强 + 完整战报面板；双方曜彩名点击查看只读介绍；refresh 文本缓存 + Esc 层级修复；全屏 HUD 等比缩放 + 角色卡加高；单挑中科大提示入按钮；联机准备门槛复核 + 选卡名字去粗；第二轮收口：联机终局迟到 RPC 守卫 + 提示复用；验收复查：DiceRoll 生命周期 + 投骰看门狗真实时间 + 快照嵌套校验 + ui_smoke 竞态修复；样式/主题覆盖提效 + 快照标量校验 + 联机收尾 + 选卡右栏「已选」单列/纯白名字 + 长院系名/角标修复 + 美术可读性精修；单挑战斗流程断言 + shot 投骰瞬间截图；提交选骰后中心合计停留 0.5s；AI 所有动作等待 ×2+0.5s（初版）；AI 展示等待二次略降 + PvP 结算停顿与 PvE 对齐；单挑战绩击败数 + 通关彩蛋「AI自动对战」+ `tests/exhibition.gd`；左侧轨道牌去 01/02 + 战斗暂停（单机冻结/联机双方同步）+ `tests/pause.gd`；无规则/数值改动）
>
> **最近更新**
> - 2026-12-05 第三轮代码稳定性/联机加固 + 小性能优化（无规则/数值改动）：核心补 `_settled/_closed` 结算屏障（迟到 commit/roll/yaocai/reroll 一律拒绝）、镜像快照同时换边 `atk_value/def_value/_ctx_a/_ctx_d`、快照补未知 sel id/非骰池普通骰/未投掷曜彩 value/HP/seq 等语义校验，运行期 `hits/heals` 也封顶 200 并深拷贝事件；核科学防御按 phase 读被动，Driver 重投拒绝即跳出，`GameRng` 拒绝采样。联机 `send_result` 发送端补 winner/reason 校验、重复 HELLO/ACK 忽略、客机连续坏快照 `abort_local_sync()` 按断线收局、`anim_ids` 类型守卫。战斗页修客机提交合计被新阶段快照清掉/终局补放暂停快照/暂停继续 ready 失败回滚/ACK 计时恢复/`coin_flip.skip()` 协程恢复，选卡背景 pivot 动态，骰子悬停与 HP/回合文本缓存（HP 子步骤约 4.4–5.6→2.1µs）。验证：keywords 1207、AI 55、sim 12 行、ui_play winner=1 round=6、ui_smoke、ui_start rolls=2、GAUNTLET OK、EXHIBITION OK、PAUSE OK、COIN OK、lan_state 188、ui_lan_anim frames=2、soak 2000 局 0 失败（67930 项）、fuzz 20007/3008、ui_stress 142 项 0 泄漏、shot 九图；双进程真实 ENet 探针通过（已删）。详见 DESIGN §10 同日条。
> - 2026-12-05 代码验收修复轮（无规则/数值改动）：三路只读审查报的问题按用户批准「全部修」。AI `_yaocai_bonus()` 补面号守卫（未投出的曜彩骰 `face=-1` 会静默取到最后一面）、物理/核科学/数学/地球的规则数值改从 `gamedata` 被动读；`restore_snapshot()` 的 ctx 校验前置并补齐（归属不能用当前 attacker 判定，`round_close` 会翻转它）、掉血/回血事件加 `seq` 并按 `HP_EVENT_MAX=200` 封顶、界面改用 seq 判断新事件；联机暂停期间拒绝动作包与预览、终局/断线清暂停状态、暂停 RPC 补 `handshake_done`；战斗页暂停期快照暂存并在恢复后补应用、ACK 提示暂停期不触发、「返回选卡」成功先收口暂停状态、客机点暂停给提示并临时禁用暂停键、进入暂停关弹窗且 Esc 不关下层、联机恢复只认主机广播；`coin_flip.skip()` 未 busy 也收层、`die_view._exit_tree()` 复位悬停缩放、`kw_bbcode` 缓存改 `has()` 判定、选卡状态行文本缓存、起始页几何静态缓存、`play_row()` 返回实际颗数。`lan_state` 174→188；全链 + soak 2000 局 0 失败 + fuzz valid 20004 / invalid 3000 步 0 失败 + ui_stress 142 项 0 泄漏 + shot 九图全绿。
> - 2026-12-05 美术第二轮（纯视觉，无规则/数值改动）：ImageGen 生成胜/负徽记 `summary_emblem_win/lose.png`、暂停图标 `icon_pause.png`、通用弹窗边框 `panel_frame.png`（当 9-patch 贴图，四角与边框按原样绘制、中间拉伸，任意宽高比不变形）。战绩页换边框样式 + 右上角胜/负徽记（对局中断不显示）、面板基准 1040×520→1120×600，删除 `_show_summary()` 里写死的中性灰样式；曜彩弹窗（580×500→640×520）、完整战报、效果显示统一套同一张边框；暂停键加图标并加宽到 108px；血条填充上沿高光 + 整条柔和渐变、按钮软阴影与圆角 8→10、信息条顶部描边加粗。全链与九图目检通过，临时探针已删。
> - 2026-12-05 暂停弹窗美术（面板背景 + 顶部徽记；纯视觉，无规则/数值改动）：按用户要求用 `ImageGen` 设计暂停面板画面——背景是青钢边框 + 琥珀底光 + 中央留空的暗色玻璃面板，顶部徽记是两枚凝滞半空的发光骰子与全息暂停符。Python(PIL/scipy) 处理后存 `game/assets/ui/pause_panel_bg.png`（裁到外框、去水印、按外框 45° 切角生成八边形 alpha）与 `pause_emblem.png`（裁到内容、亮度转 alpha 保留光晕）；`battle.tscn` 的 `PausePanel` 面板样式改 `StyleBoxEmpty`，新增首个子节点 `PauseArt`（铺满面板，`KEEP_ASPECT_COVERED`）与标题上方的 `PauseEmblem`（210×139）。标题/状态行/两个按钮与联机等待文案不变。`tests/pause.gd` 增背景与徽记断言；验证：PAUSE OK、ui_smoke、ui_play、GAUNTLET OK、EXHIBITION OK、ui_lan_anim；开窗探针截「单机暂停态 / 联机等待态」两图目检后已删。无规则/数值/xlsx/服务端/git 改动。
> - 2026-12-05 左侧轨道牌去编号 + 战斗暂停（单机冻结 / 联机双方同步；无规则/数值改动）：删除 `RailENum/RailPNum` 的「01/02」，只保留「敌方/我方」。战斗页右上角新增小「暂停」键：单机点击用 `Engine.time_scale=0` 冻结协程/Tween/60 秒超时/投骰看门狗，弹出 1/4 屏中央「游戏暂停」面板（返回选卡/继续游戏）；联机协议 v5 新增 `PAUSE/PAUSE_READY/PAUSE_STATE`，任意一方点击双方同步暂停，双方都点「继续游戏」才恢复，先点方显示等待文案、继续按钮禁用；「返回选卡」结束本次联机。`tests/pause.gd` 覆盖编号移除/面板/单机冻结/联机等待按钮；`lan_state` 167→174；临时双进程 ENet 探针验证请求→双方继续→恢复（已删）；顺手修复无头模式 `_play_coin_intro` 未置 `_coin_done` 导致联机主机测试环境骰行一直隐藏。无规则/数值/xlsx/服务端/git 改动。
> - 2026-12-05 确认选骰后中心合计收起停顿统一 0.1s（纯 UI 时序，无规则/数值改动）：新增 `COMMIT_SUM_HIDE_PAUSE=0.1`；AI 提交改为中心合计 1.20s + 收起后 0.10s（总 1.30s，原 2.00s），玩家/LAN 主机本地与远端提交为 0.5s + 0.10s。PVE、单挑、联机主机/客机与 AI 自动对战共用。验证：ui_smoke、ui_play winner=1 round=4、GAUNTLET OK、EXHIBITION OK、ui_lan_anim frames=2。无规则/数值/xlsx/服务端/git 改动。
> - 2026-12-05 单挑战绩击败数 + 通关彩蛋「AI自动对战」（无规则/数值改动）：单挑每场战绩页在统计表前显示「当前已击败 N 个敌人（共 M 个学院）」，通关显示「已击败全部 M 个学院敌人」。通关后出现「AI自动对战」主按钮（仅 cleared 可见）：随机抽两个不同学院、各带推荐曜彩，双方均由 `_ai_phase()` 操作，复用硬币/骰子出现/3D 投骰/逐颗选骰/结算/战报/战绩页；信息条/左侧轨道牌/所选块/中心标题/横幅/战报统一「蓝方/红方」，硬币结果改「蓝方先手/红方先手」、副标题改「由蓝方/红方先发起攻击」；结束「再来一场」重抽、「返回选卡」退出。红方先提交、蓝方后提交时不会清掉红方「已选」块。新增 `tests/exhibition.gd`，gauntlet 增加击败数/按钮断言；顺带修复单机战绩页「返回选卡」只处理联机分支、不切场景的问题，并支持切场景失败后提示错误码、可继续点同一按钮重试。验证：keywords 1207、AI 55、sim 12 行、ui_play winner=1 round=6、ui_smoke、ui_start rolls=2、GAUNTLET OK、EXHIBITION OK、COIN OK、lan_state 167、ui_lan_anim frames=2、soak 68098 项（972/1028）、fuzz 483129/3008、ui_stress 142 项 0 泄漏、shot 九图。无规则/数值/xlsx/服务端/git 改动。
> - 2026-12-05 AI 展示等待二次略降 + PvP 结算停顿与 PvE 对齐（纯 UI 时序，无规则/数值改动）：AI 逐颗选骰 0.70→0.60s、重投前 0.90→0.75s、确认前 1.20→1.00s、曜彩后 0.80→0.65s；AI 提交总停顿 2.30→2.00s（中心合计 1.50→1.20s + 收起后 0.80s）。PvP 主机本地/远端提交删掉额外 0.4s，只保留与 PvE 人类相同的 0.5s 中心合计停留；伤害结算 `_wait(2.0)` PvE/PvP 一致；3D 投骰/重投/曜彩动画时长未改。全链/soak/fuzz/ui_stress/shot 全绿。无规则/数值/xlsx/服务端/git 改动。
> - 2026-12-05 AI 所有动作后展示等待 ×2+0.5s（初版，后按同日二次反馈略降）：AI 逐颗选骰 0.70s、重投前 0.90s、确认前 1.20s、曜彩后 0.80s；AI 提交总停顿 2.30s（中心合计 1.50s + 收起后 0.80s）。玩家/LAN 的提交中心合计仍为 0.5s。该轮数值已由上方二次略降条取代（0.60/0.75/1.00/0.65/2.00）。无规则/数值/xlsx/服务端/git 改动。
> - 2026-12-05 提交选骰后中心合计额外停留 0.5s（纯 UI 时序改动，无规则/数值改动）：每次玩家或对手选好骰子后，中心 `SelSum` 保留其选骰点数和 0.5s 再收起。新增 `SUM_COMMIT_HOLD=0.5` 与 `_hold_committed_sum(view_idx)`；PVE/单挑人类由 `_human_phase()` 退出时停留，PVE AI 当时拆为 0.5+0.4（后按同日二次反馈改为 1.20+0.80）；LAN 客机对手提交快照用带令牌的 `_client_sum_hold()`，下一份快照/终局作废旧计时；PvP 额外 0.4s 已于同日二次反馈删除，与 PvE 人类同为 0.5s。`ui_smoke`/`ui_lan_anim` 新增断言，真实战斗探针确认人类提交后合计可见并按时收起。全链/soak/fuzz/ui_stress/shot 全绿。无规则/数值/xlsx/服务端/git 改动。
> - 2026-12-05 自动回归补强（无规则/数值改动）：`tests/gauntlet.gd` 增加单挑战斗流程断言——首回合 `battle.round==1`、`_appear_fx_done` 置位、`_coin_active==false`，推进到第二场后新战斗场景重新开回合并重新置位出现特效标记；`tests/shot.gd` 新增第九张 `shot_roll.png`，在真实 `_animate_roll` 演出中抓翻滚中间帧。验证：GAUNTLET OK、COIN OK、LAN_STATE 167、UI LAN ANIM、keywords 1207、AI 55、sim 12 行、ui_play winner=1 round=4、ui_smoke、ui_start rolls=2、soak 68148 项（970/1030）、fuzz 483015/3008、ui_stress 142 项 0 泄漏、shot 九图。无规则/数值/xlsx/服务端/git 改动。
> - 2026-12-05 PVE / 单挑中科大 / 联机 1v1 流程与视觉一致性复查（无规则/数值改动）：PVE 与单挑共用 `_run()→_play_coin_intro()→_round_ui()→_show_summary()`，单挑只在 `_setup_gauntlet_battle()`、模式标签、战绩页分支；硬币/骰子出现/3D 投骰/重投/曜彩/AI 金边/飘字/结算大字/战报/背景/BGM/Stage 全部同源。联机主机复用 `_open_round_ui/_settle_round_ui/_phase_banner`，客机按快照播放同一套动画。**修复唯一新差异**：LAN 对手 `SELECTION` 预览此前只更新合计、不点亮金边；现 `_sync_enemy_row()` 选中态走 `_enemy_preview_selected()`（AI 预览或 `_enemy_live_ids`），`_on_lan_selection_preview()` 走共享 `_refresh_enemy_preview()`，LAN 双方都能看到对手正在选的骰子金边，提交后清空。保留差异：真人对手无 AI 节奏、60 秒超时、准备/倒计时、会话比分/昵称、再来一局回选卡；PVP 提交后中心合计停留 0.5s 与 PVE 一致（原 0.9s 已按同日二次反馈取消）。验证：keywords 1207、AI OK 55、sim 12 行、ui_play winner=1 round=5、ui_smoke、ui_lan_anim（新增 LAN 预览金边/清空熄灭断言）、ui_start rolls=2、GAUNTLET OK、COIN OK、lan_state checks=167、soak 68146 项（1036/964）、fuzz 482660/3008、ui_stress 142 项 0 泄漏、shot 八图。无规则/数值/xlsx/服务端/git 改动。
> - 2026-12-05 快照顶层容器加固 + AI 点亮轻量刷新 + DiceRoll 按需随机源（无规则/数值改动）：①逐字段污染探针（已删）复现 `Battle.restore_snapshot()` 顶层 `players/dice/stats` 的 typed 赋值在 Dictionary/字符串/整数上抛 `Trying to assign value...`，绕过原子拒绝（battle.gd:238）；现先用 `Variant` 接收并校验 `TYPE_ARRAY` 再赋 typed 变量，修复后探针 `restore_bad=false players=2`、0 脚本错误。②`_restore_ctx()` 自查 flags/sel_ids/values 容器类型与 sel id/atk_value/bonus/face_points 整数类型；`battle_ui._prepare_lan_battle()` 读 START 的 char_ids/yc_names 前先验 Array。③AI 逐颗点亮与 LAN 对手 SELECTION 预览共用 `_refresh_enemy_preview()`（只 `_sync_enemy_row()` + `_update_sel_sum()`），不再每颗整页 refresh（探针实测 143→39µs，约 -73%）；空选择先清 `_ai_preview_dice`。④`DiceRoll.roll()` 的 `GameRng` 按需创建，带 `anim_params` 的联机演出不再分配 Crypto。`lan_state` 164→167（新增非数组玩家表/骰表/战绩表 3 项）；污染探针 49 用例 accepted=0/polluted=0。验证：keywords 1207、AI OK 55、sim 12 行、ui_play winner=1 round=3、ui_smoke、ui_start rolls=2、GAUNTLET OK、COIN OK、lan_state checks=167、ui_lan_anim frames=2、soak 68072 项（993/1007）、fuzz 482826/3008、ui_stress 142 项 0 泄漏、shot 八图。无规则/数值/xlsx/服务端/git 改动。
> - 2026-12-05 PVE AI 选骰演出：逐颗点亮 → 重投/确认（纯表现层，无规则/数值改动）：`battle_ui._ai_phase()` 在每次 `ai.choose_reroll()` 后先按敌方骰行顺序（点数升序）逐颗点亮金边（`AI_PICK_STEP=0.10s`/颗），停留 `AI_REROLL_HOLD=0.20s` 再 `do_reroll()` 并播重投动画；最终 `ai.choose_selection()` 同样逐颗点亮、停留 `AI_CONFIRM_HOLD=0.35s` 后提交；曜彩骰落定后停 `AI_AFTER_YAOCAI_PAUSE=0.15s`。新增纯 UI 预览 `_ai_preview_dice`（Die 引用，不写入 `sel`/不入快照），`_sync_enemy_row()` 套与人类相同的金边，`_enemy_sum_now()` 让中心红色「敌方骰子点数」随点亮实时累加，提交前 `_clear_ai_preview()` 保证「敌方所选」块不残留金边；`_ai_reveal_order()` 按骰行显示顺序揭示，场景释放/终局/`_lan_force_end` 立即清预览并退出；全部走 `_wait()`（受 `time_scale` 影响）。只影响 PVE 显示，AI 决策/结算/快照/LAN 均未改。**2026-12-05 用户两次反馈间隔太短，节奏已调慢为「每颗 0.10s、选骰→重投 0.20s、选骰→确认 0.35s、曜彩后 0.15s」并复跑全链**。验证：keywords 1207、AI OK 55、sim 12 行、ui_play winner=1 round=5、ui_smoke（新增预览金边/中心合计/清空断言）、ui_start rolls=2、GAUNTLET OK、COIN OK、lan_state checks=164、ui_lan_anim frames=2、soak 67838 项（1000/1000）、fuzz 482915/3008、ui_stress 142 项 0 泄漏、shot 八图；开窗探针（已删）确认金边逐颗出现、中心红色合计同步、敌方所选块可读。无规则/数值/xlsx/服务端/git 改动。
> - 2026-12-05 快照深层类型加固 + 联机意图校验 + 投骰视口空闲停更（无规则/数值改动）：①随机污染探针（已删）复现 `Battle.restore_snapshot()` 多处 `int()/bool()` 遇到字典/数组抛 `Invalid call`，坏包不是原子拒绝而是让校验函数中途中断；现对骰行 id/sides/face/value、双方 dice_ids/sel_ids 元素、ctx 的 sel_ids 元素与 atk_value/bonus/face_points、ctx.values 元素逐个要求 `TYPE_INT`，新增 `SNAPSHOT_TOP_BOOL_FIELDS` 并逐键校验 ctx flags（`combo_count/leech` 非负整数、`pierce` 布尔、未知键拒绝）。②新增 `LanProtocol.valid_action()/action_seq()`，`LanSession._rpc_action()` 先校验 seq/type/phase/round/die_ids，结构错误回 ACK；`_rpc_result/_rpc_lobby_state/_rpc_start` 的 version/winner/reason/布尔字段先验类型，战斗页 `_on_lan_result` 同步安全取值。③`DiceRoll` 所在 SubViewport 空闲/停稳 `UPDATE_ONCE`（渲染一帧后自动转 DISABLED，保留最后一帧纹理）、`roll()` 期间 `UPDATE_ALWAYS`，隐藏的 RollView 不再每帧渲染 760×360 3D 场景；开窗探针（已删）实测隐藏 RollView 每帧绘制调用 159.0→128.7（约 -19%），翻滚中 mode=4 且骰子正常显示。`lan_state` 138→164 项；`ui_start` 增加空闲/投骰/停稳三态断言。验证：keywords 1207、AI OK 55、sim 12 行、ui_play winner=1 round=4、ui_smoke、ui_start rolls=2、GAUNTLET OK、COIN OK、lan_state checks=164、ui_lan_anim frames=2、soak 68054 项（991/1009）、fuzz 483192/3008、ui_stress 142 项 0 泄漏、shot 八图（shot_dice_selected 目检正常）。无规则/数值/xlsx/服务端/git 改动。
> - 2026-12-05 P3 AI 强化：在 7 院参考策略 + 后补五院/防御基础上完成第三轮强度优化——**期望值重投**（信息/核科学低于期望、物理/工程/生命/网安/AI/管理更激进、化学未满级只重投奇数、数学保留 6+ 保底、地球全非6、少年班 7/8 阈值）、物理按两段伤害减预计防御 12 精确估值、少年班单颗最高骰（洞穿+连击）、核科学防御对子瞬伤、其余防御最大有效防御。`game/tests/ai.gd` 55 项回归；对上一版 AI 同角色镜像 14400 局胜率 **70.9%**（12 院均 ≥50%；少年班 69.9%、AI 79.4%、数学 55.8%、物理 82.2%、化学 60.8%、管理 87.1%、核科学 76.2%、网安 91.3%、信息 55.2%、工程 56.8%、生命 85.8%、地球 50.7%）。sim 12 行随 AI 改动变化（少年班 81.1%、AI 29.5%、数学 34.1%、物理 32.6%、化学 62.9%、管理 40.2%、核科学 49.2%、网安 33.3%、信息 81.8%、工程 43.9%、生命 50.0%、地球 61.4%，AI-vs-AI，非数值平衡调整）。验证：keywords 1207、AI OK 55、ui_play winner=1 round=6、ui_smoke、ui_start rolls=2、GAUNTLET OK、COIN OK、lan_state 138、ui_lan_anim frames=2、soak 2000 局 0 失败（68316 项）、fuzz 482933/3008、ui_stress 142 项 0 泄漏、shot 八图。无规则/数值/xlsx/服务端/git 改动，参考素材未修改。
> - 2026-12-05 页面入场再提速：效果显示延迟构建（无规则/数值改动）：探针实测 `GlossaryPanel` 构建 18 行关键词约 36.2ms，而选卡页/战斗页每次进入都会各建一个。改为 `_ready()` 只做面板样式/锚点/窄窗适配，关键词列表由 `_build_content()` 在首次 `open()` 时构建（`_built` 守卫）；`ui_smoke` 增加「入场未构建、首次打开后 18 行齐全」断言。脚本预热后页面 `_ready`：选卡 83.6→60.7ms、战斗 48.1→30.7ms；效果显示首次打开多约 36ms 构建、之后约 0.4ms。`opening.gd` 预热补 `_WARM_START_UI`，`start.tscn` 同步 load 50.9→37.5ms（opening 394ms，仍在启动黑屏内）。稳定性加测：`ui_stress 30 局/100 往返` 290 项 0 失败、orphans=0；`fuzz invalid 20000 步` 0 失败。验证：keywords 1207、sim 12 行、ui_play winner=1 round=7、ui_smoke、ui_start rolls=2、GAUNTLET OK、COIN OK、lan_state 138、ui_lan_anim frames=2、soak 68836 项、fuzz 482930/3008、ui_stress 142 项 0 泄漏、shot 八图（shot_glossary 目检正常）。无规则/数值/xlsx/服务端/git 改动。
> - 2026-12-05 页面切换预热：启动期预编译 GDScript（无规则/数值改动）：探针实测切页卡顿主因是脚本首次编译——`battle_ui.gd` 约 295ms、`select_ui.gd` 约 62ms；编译完成后 `select.tscn` 同步 load 约 43ms、`battle.tscn` 约 12ms（完整 load 原为 144.7/248.3ms）。线程预取 PackedScene/Script 能把加载降到约 0.03/5ms，但 Godot 4.7.2 对非纹理资源 `load_threaded_get` 退出时报 1 个 RefCounted 的 ObjectDB 泄漏（纹理线程预取对照不泄漏），因此放弃线程预取。最终在 `game/scripts/ui/opening.gd` 加 `_WARM_BATTLE_UI`/`_WARM_SELECT_UI` 两个 `preload` 常量，把编译移到启动黑屏期；实测 opening 含预热 347.5ms，之后 start 50.9ms、select 5.5ms、battle 10.9ms；不新增线程、不常驻场景实例。验证：keywords 1207、sim 12 行、ui_play winner=1 round=5、ui_smoke、ui_start rolls=2（日志无泄漏/警告）、GAUNTLET OK、COIN OK、lan_state 138、ui_lan_anim frames=2、soak 68742 项、fuzz 482690/3008、ui_stress 142 项 0 泄漏、shot 八图。无规则/数值/xlsx/服务端/git 改动。
> - 2026-12-05 联机开局鲁棒性/网络 meta 加固 + 可维护性收口（无规则/数值改动）：①`battle_ui._lan_opening` 把「因硬币/骰子出现特效未到而压住骰行」限制在客机开局，收到第一份阶段快照（或回合>1）即解除，迟到客机不再整局看不到敌方骰块；硬币播完仍压骰，骰子统一随 `appear_fx` 登场（`_lan_play_appear_fx()` 先恢复再播）。②删除 `battle_ui` 自带 12 秒 BATTLE_READY 上限，统一由 `LanSession` 20 秒看门狗按断线判负收局。③主机 `_ready` 首帧 `refresh()` 完整 HUD（等客机期间可见 HP/回合/按钮），骰行按 `_coin_hides_dice()` 压住。④断线/超时/结果已到时 `_animate_roll()` 提前退出，不在战绩遮罩下恢复骰行/合计。⑤`_meta_int()/_meta_bool()` 安全读取快照 meta（`int(Dictionary)` 运行时会中断函数）；`LAN_ANIM_KINDS` 白名单防止 coin/appear_fx 借 `anim` 重复播放。⑥可维护性：`_play_appear_fx_once()` 统一三种模式特效与等待、`_dice_ids()` 统一意图/动画 id 列表、`_hide_rematch_button()` 统一 4 处收口，删除 `DiceAppearFx.play_row()` 未用 `dice` 参数。性能探针（已删）：refresh 约 147µs、snapshot 约 34µs、restore 约 81–90µs、客机 apply 约 300µs；布局缓存不做。验证：keywords 1207、sim 12 行、ui_play winner=1 round=7、ui_smoke、ui_start rolls=2、GAUNTLET OK、COIN OK、lan_state 138、ui_lan_anim frames=2（新增硬币后仍压骰/迟到客机回归断言）、soak 68900 项、fuzz 482433/3008、ui_stress 142 项 0 泄漏、shot 八图；双进程真实 ENet（探针已删）：无头 round=9、开窗 round=6，胜负镜像，客机时间线「硬币期间压骰→appear_fx 恢复」正确。无规则/数值/xlsx/服务端/git 改动。
> - 2026-12-05 联机画面与 PVE 对齐（纯演出/同步改动，无规则/数值改动）：①开局先手硬币接入联机——主机收到 `BATTLE_READY` 后发 `coin` 快照并开播，客机 `game/scripts/ui/battle_ui.gd` 的 `_lan_play_coin()` 排队播同一套演出，主机等硬币收层才开第一轮；两端各按本地视角显示先手/后手（同一局硬币面不同是视角使然，要两端同面需用户裁决）；`_prepare_coin_stage()/_finish_coin_stage()/_reveal_candidate_row()/_coin_hides_dice()` 让单机、联机主机、联机客机在硬币前后是同一幅画面（硬币期间不露出骰行，骰子统一随「骰子出现」特效登场）。②阶段横幅统一 `_phase_banner()`，主机在客机阶段改显示「敌方进攻/防御」。③`game/scripts/ui/dice_roll.gd` 加 `class_name DiceRoll`，`roll(dice_a, dice_b, quick, spread, params)` 取代 `sync=true` 哈希轨迹：主机用专用 Crypto 生成 `anim_params` 随快照下发并自己播放同一份，客机 `valid_params()` 校验后照参数播放——两端逐段一致且与单机同为每次随机。玩法核对无差异（同一套 `Battle` 入口）；有意保留的联机差异与提交后 0.5s 中心合计停留（2026-12-05 二次反馈已与 PvE 对齐、不再额外 0.9s）见 DESIGN §10 同日条。`game/tests/ui_lan_anim.gd` 增加对应断言。验证：全链、soak/fuzz、ui_stress、shot 八图全绿；开窗探针单机 + 双进程真实 ENet 3 局（22 段演出两端逐段一致），探针与截图已删。无规则/数值/xlsx/服务端/git 改动。
> - 2026-12-04 硬币文字对齐原作 + 骰子出现粒子特效（复查修复，纯视觉，无规则/数值改动）：①按 `参考素材/原作截图/硬币显示.png` 补齐文字层——顶部常驻小标题「投掷硬币」、硬币下方大字「先手/后手」（54→62px）、再下方深色胶囊副标题「由您先发起攻击 / 由对手先发起攻击」（落定后与大字一起淡入，静态展示不剧透）；`coin.gd` 增加标题/副标题断言。②按 `参考素材/原作截图/骰子出现0-7.png` 新增 `scripts/ui/dice_appear_fx.gd`（`DiceAppearFx`）：金色光雾从骰子后方亮起 → 34 颗金色粒子向四周迸散 → 光雾淡出、骰子本体淡入；单颗 0.62s、同行按 0.04s 依次触发（整行约 0.78s）。**只在开局骰子首次出现时播一次**（`_open_round_ui()` 一次性开关，双方骰行各播一行）；首回合按 `row_duration()` 动态等待特效播完，再让攻击方掷骰（PVE、LAN 主机与客机共用 `_await_appear_fx()`）。③**联机同步（用户 2026-12-05 明确）**：主机 `round_open` 快照 meta 带 `appear_fx=true`；客机 `_apply_net_snapshot()` 视图刷新后调用 `_lan_queue_appear_fx()` 排入 `appear_fx` 队列项，`_lan_play_anim()` → `_lan_play_appear_fx()` 用同一套 `DiceAppearFx` 对本地/远端双方骰行各播一行；主机等特效播完才发投骰阶段，客机按队列先特效后投骰动画，两端看到相同的「骰子出现 → 攻击方掷骰」画面。复查修复：原 `or` 短路导致敌方行不播、隐藏视图占 stagger、光雾盖在骰子上洗白、特效中断后 alpha 残留；现两行分别调用、按 `get_index()` 左→右排序、跳过隐藏视图、光雾/粒子移到 3D 渲染区之后、`tree_exiting` 复位 alpha。验证：`COIN OK fails=0`、keywords 1207、sim 12 行、ui_play（winner=1 round=10）、ui_smoke、ui_start（rolls=2）、GAUNTLET OK、lan_state 138、ui_lan_anim（frames=2，新增客机 appear_fx 排队断言）、soak 68716 项、fuzz 483087/3008、ui_stress 142 项 0 泄漏、shot 八图；开窗主机双行 5+5、客机本地/远端 5+5 与时序探针（特效结束 4480ms、掷骰 4519ms、ordered=true）后已删。
> - 2026-12-04 硬币抛掷提速 + 动画精修 + 结果文案（纯视觉，无规则/数值改动）：按用户反馈把 `SPIN_TURNS 4→2`、抛掷段 1.53→1.16s（整段可见约 4.31→3.85s），旋转改 SINE IN_OUT 让硬币转慢而柔；下沉压扁、落地双回弹、抛起底光略亮、落定金/蓝闪光，结果文字 0.92→1.0 弹出并移到展示台下方；「我方先手/后手」改为「先手/后手」。`coin.gd` 断言同步，`_accent_tween` 由 `_hide/show_face` kill。验证：COIN OK、keywords 1207、sim 12 行、ui_play winner=1 round=6、ui_smoke、ui_start rolls=2、GAUNTLET OK、lan_state 138、ui_lan_anim frames=4、soak 68948 项、fuzz 482993/3008、ui_stress 142 项 0 泄漏、shot 八图；开窗四图目检后探针已删。
> - 2026-12-04 硬币资源缓存 + 跳过/重入收口（无规则/数值改动）：`CoinVisuals` 4 个基础网格与 `CoinFlip` glow 贴图改静态缓存；`CoinFlip.play()` 的 tween 全部记录、新增 `_gen` 令牌，`skip()` 立即收层并只发一次 `closed`，`_result_tween` 收层时 kill，`show_face` 复位 glow/缩放/文字；`coin.gd` 补 skip 断言；COIN OK、全链、ui_stress、shot 八图通过。
> - 2026-12-04 先手硬币抛掷动画 + 落定结果文字（纯视觉，无规则/数值改动）：淡入 → 下沉蓄力 → 4 圈抛起/下落/回弹 → 落定缩放/光晕反馈 → 「我方先手/我方后手」停留 2 秒后淡出；`coin_flip.gd` 新增 `result_label` 与结果展示，`coin.gd` 补断言；COIN OK、ui_stress 142 项 0 失败 0 泄漏、shot 八图通过。
> - 2026-12-04 战报伤害句式收口（纯 UI/日志，无规则/数值改动）：伤害事件不再写「我方造成 X 点伤害，敌方受到 X 点伤害」两条同义句；`battle_ui._log_dmg_text()` 改为单句我方视角——我方出手「我方造成 X 点伤害/连击伤害/反击伤害/瞬伤/荆棘伤害/中毒伤害」，敌方出手「我方受到 X 点…」；无出手方（荆棘/中毒）按目标单句「我方/敌方受到…」；瞬伤不再叠成「瞬伤伤害」。`ui_smoke`/`ui_lan_anim` 断言同步，`shot_log.png` 目检通过。
> - 2026-12-04 先手硬币 3D 演出（新功能；无规则/数值改动）：新增 `game/scripts/ui/coin_visuals.gd`（红面金剑=先手、蓝面金盾=后手；金币/面盘/面环/展示台+青钢环，几何/材质/贴图静态缓存）、`game/scripts/ui/coin_flip.gd` + `game/scenes/coin_flip.tscn`（全屏压暗 + SubViewport 3D + 抛掷/回弹/淡出；`show_face/play/play_and_wait`、`landed/closed`、auto_hide/speed）。`battle_ui._play_coin_intro()` 在 PVE/单挑开局前播放，落面取 `Battle.setup` 已用 Crypto 抽出的 attacker（仅视觉揭示，不改先手规则与随机通道）；LAN 暂不接入（**2026-12-05 已接入联机**，见顶部同日条）。新增 `game/tests/coin.gd`（COIN OK）；全链、soak/fuzz、ui_stress、shot 八图通过；临时探针已删。
> - 2026-12-04 第二轮改动验收（AI 复查；无规则/数值改动）：复核用户第二轮全部改动（素材清理、快照守卫、LAN 开局看门狗、静态缓存、`refresh()` 拆分、AI 口径统一），确认无回归；发现并修复状态栏力量「下回合」缓存 bug——`_status_text_cached()` 签名缺临时/永久标记，1 层 5 点从 `expire=round+1` 改永久时 size/total/round 不变，旧文本不消失。新增 `_strength_has_next_turn(p)` 供 `_status_text()` 与签名共用，`ui_smoke` 补回归断言；`_stage_fit` 在 `canvas_items`+`expand` 下确实恒为 1（只居中），与文档一致；`opening.gd` 的 `intro_real/` 注释已同步清理。验证：keywords 1207、sim 12 行、ui_play winner=1 round=8、ui_smoke、ui_start rolls=2、GAUNTLET OK、lan_state 138、ui_lan_anim frames=4、soak 68988 项、fuzz 483644/3008、ui_stress 142 项 0 失败 0 泄漏、shot 八图。
> - 2026-12-04 第二轮：素材清理 + 修 bug/效率/可维护性 + AI 口径统一（用户批准；无规则/数值改动）：删除未引用的 `game/assets/intro_real/`（110 帧 + `.import`，22MB；`vibe_images/`、`vibe_videos/` 早已不在仓库）；修 7 条稳定性问题（选卡页 `_on_lan_session_ended` 切场景排队期间不再复位 `_starting`；`_animate_roll` 尾段与 `_on_yc_use`/`_on_reroll` 恢复输入都认 `_lan_force_end`；`Battle.restore_snapshot()` 补三处守卫——同一颗骰进双方 `sel` 拒绝、顶层标量与 hits·heals 的 `target`·`amount` 必须 `TYPE_INT`、恢复侧 `log` 按 `LOG_MAX` 封顶且 `log_seq` 不小于保留条数；`LanSession` 新增开局 `BATTLE_READY_TIMEOUT_SEC=20` 看门狗；`DieView._arm_render` 离树改 `tree_entered` 补一帧；`opening.gd`/`ambient_bg.gd` `_exit_tree` 只取非 FAILED/INVALID 的在途请求；客机等 ACK 超 8 秒给「正在等待主机确认」提示且只提示不解锁）；效率（`_refresh_preview()` 签名早退、状态栏/徽章签名缓存、`kw_bbcode` 按（颜色,原文）缓存、Shader 与 `StyleBoxEmpty`/描边材质静态缓存、`snapshot()` 的 `hits/heals` 浅拷贝）；可维护性（`refresh()` 拆 5 个子函数、客机发意图收敛 `_lan_client_send()`、`MAX_ROUNDS`）；AI 口径统一为静态 `Battle.atk_level()`。评估后回退：战报面板增量追加（`append_text` 不同步 `text` 属性）。`lan_state` 133→138；验证：keywords 1207、sim 12 行（信息 77.3%/核科学 73.5%/工程 73.5%/管理 71.2%/数学 15.2%，不调参）、ui_play winner=1 round=16、ui_smoke、ui_start rolls=2、GAUNTLET OK、lan_state 138、ui_lan_anim frames=3、soak 68882 项、fuzz 483200/3008、ui_stress 142 项 0 失败 0 泄漏、shot 八图、双进程真实 ENet 一局镜像（host winner=1 round=10 score=0/1 / client winner=0 round=10 score=0/1）；临时探针已删。
> - 2026-12-04 选骰提示缓存 + 逐骰求值复用（无规则/数值改动）：`_fx_hint_item()` 按效果词缓存浅色/金色 BBCode；`_fx_hints_cached_for()` 以 need/phase/char_id/unyielding/hp/strength/die 状态签名跨 refresh 复用浅色提示（拖拽选骰不再每步穷举组合）；`_lit_ctx()` 一次求值被动条件，`_die_lit_fx()` 逐骰只做归属判断，无提示普通骰跳过 lit/字符串拼接；`ButtonStyles.apply()/apply_primary()` 光标改看实际 disabled（样式参数 false 不再误设箭头）。同一探针人类选骰 refresh 419.9→226.3µs（约 -46%），空闲约 121µs；`ui_smoke` 补缓存失效断言。验证：keywords 1207、sim 12 行、ui_play winner=1 round=7、ui_smoke、ui_start rolls=2、GAUNTLET OK、lan_state 133、ui_lan_anim frames=3、soak 69002 项、fuzz 482881/3008、ui_stress 142 项 0 失败 0 泄漏、shot 八图重跑；临时性能探针已删。
> - 2026-12-04 按钮手型光标随可用性同步（纯 UI，无规则/数值改动）：新增 `ButtonStyles.update_cursor(control, usable)`，可用=手型、禁用/不可交互=箭头；`apply()/apply_primary()` 先同步光标再走样式缓存。战斗页 `refresh()` 按 disabled 同步重投/确认/曜彩按钮（防守、非人类、未选够、无重投次数→箭头；攻击阶段有次数且有选骰、确认就绪→手型）；`YcUseBtn`/`SumBtn`/`再来一局` 按启用态同步；`PlayerYc`/`EnemyYc` 仅在有曜彩时手型并显示 tooltip；关闭按钮/战报行等可点控件保持手型；`DieView` 原有条件光标保留。选卡页角色卡/曜彩随锁定切换，开始/单挑随 disabled，返回/联机按钮恒手型；起始页骰盘与模式卡手型。`ui_smoke`/`ui_start` 补断言。验证：keywords 1207、sim 12 行、ui_play winner=1 round=8、ui_smoke、ui_start rolls=2、GAUNTLET OK、lan_state 133、ui_lan_anim frames=2、soak 68800 项、fuzz 483276/3008、ui_stress 142 项 0 失败 0 泄漏、shot 八图。
> - 2026-12-04 性能/稳定性收口（无规则/数值改动）：`refresh()` 新增曜彩名/状态栏/单行战报文本缓存——文本未变不重设 Label、不重跑 `kw_bbcode`、不重复解析日志；缓存同时比对 Label 当前文本，外部写入不会扣住旧值。无头 3000 次实测空闲 169.8→107.9µs、人类选骰 435.9→282.4µs（约 -36%/-35%）。修复 Esc 顺序为「效果显示 → 完整战报 → 曜彩弹窗」（原先会先关被效果显示盖住的曜彩页）。ui_smoke 补状态缓存失效与 Esc 顺序断言；全链、soak/fuzz、ui_stress、shot 八图通过。临时性能探针已删。
> - 2026-12-04 双方曜彩名点击查看只读介绍（纯 UI，无规则/数值改动）：`_open_yc_info(idx, allow_use)` 统一曜彩弹窗；自己的「投曜彩骰」仍带「使用」按钮，点击己方/敌方 `PlayerYc`/`EnemyYc` 均打开只读版（标题「我方曜彩「名」」/「敌方曜彩「名」」、介绍/六面表复用、隐藏使用按钮、只显示「本局剩余 N 次」，按用户要求删掉「仅供查看」四字）。`_yc_popup_view_only` 保证非人类阶段 `refresh()` 不自动关闭；LAN 客机视图置换后 0=本地、1=远端主机，单机/主机/客机同一路径。`ui_smoke`/`ui_lan_anim` 补双方断言；临时窗口探针真实点击双方曜彩名并截图目检后已删；复查战报/HP 飘字/Stage/拖拽/预览均为两模式共用。验证：keywords 1207、sim 12 行、ui_play winner=1 round=8、ui_smoke、ui_start rolls=2、GAUNTLET OK、lan_state 133、ui_lan_anim、soak 68916 项、fuzz 482887/3008、ui_stress 142 项 0 失败 0 泄漏。
> - 2026-12-04 战报增强 + 完整战报面板（纯 UI/日志，无规则/数值改动）：`Battle.damage()/heal()/apply_fx()` 逐条记录实际伤害（主伤害/连击/反击/瞬伤/荆棘/中毒）、实际回血（治愈/虹吸）与效果（骰子升级、攻击/防御等级提升、力量、跃升、骇入等）；`log` 保留最近 `LOG_MAX=200` 条并新增只增不减的 `log_seq`（随快照同步，客机视图置换日志 token）。战斗页单行战报输出「我方造成 X 点瞬伤」「我方：骰子升级」等中文句（2026-12-04 收口为单句我方视角，不再重复「敌方受到」），最多合并最近两条且 ≤48 字；点击战报行打开完整战报 `LogView`（全屏遮罩 + 1200×760 居中滚动面板，伤害红/治疗绿/效果金/击倒红/曜彩蓝），关闭按钮/点遮罩/Esc 可关；`ui_smoke` 增战报/面板断言、`lan_state` 129→133（战报条目/LOG_MAX 上限/保留最新）、`shot.gd` 增第八张 `shot_log.png`。验证：keywords 1207；sim 12 行；ui_play winner=1 round=21；ui_smoke；ui_start rolls=2；GAUNTLET OK；lan_state 133；ui_lan_anim frames=4；soak 2000 局 0 失败（68872 项）；fuzz 483074/3008；ui_stress 142 项 0 失败 0 泄漏；shot 八图目检；真实 ENet 双进程日志快照探针通过（log_seq 与客机 token 置换一致），探针已删。
> - 2026-12-04 全屏 HUD 等比缩放 + 角色卡加高（纯 UI，无规则/数值改动）：战斗 HUD 全部放进 1920×1080 `Stage`，按 `min(vw/1920, vh/1080)` 等比缩放并居中；背景/暗角/曜彩弹窗/战绩遮罩保留全屏。开窗实测 1080/1200/1440/2560×1080 舞台位置 (0,0)/(0,60)/(0,180)/(320,0)，文字框/骰子实体相对位置随之缩放，标题与 DiceTip 不重叠；无头跳过方形占位视口。角色卡 296×226→296×234，属性区固定 122，「已选」下方留 8px；`CharScroll` 底边 905，12 张卡完整。ui_smoke 补 Stage/卡片断言；全链、ui_stress、shot 七图通过。
> - 2026-12-04 单挑中科大提示入按钮（纯 UI，无规则/数值改动）：独立 `GauntletHint` 行改挂到 `GauntletBtn` 内，标题 24px「单挑中科大」+ 说明 15px 高难挑战两行，按钮 58→70；按钮与「开始对局」间加 6px `GauntletGap`（实际间距 26px），按钮底部上移 16px、顶部上移 28px；子 Label 点击穿透、禁用态标题降透明度。ui_smoke/gauntlet 补布局断言；全链、ui_stress、shot 七图通过。
> - 2026-12-02 联机准备门槛复核 + 选卡名字去粗（无规则/数值改动）：确认倒计时与 `host_start()` 原本就要求双方准备；补客机重新进大厅清空残留 `client_click_ready`，开始条件收敛 `_can_begin_countdown()`，lan_state 126→129。双进程 ENet：仅客机准备、仅主机准备各 4 秒均不开局，双方准备后 3 秒倒计时正常 START。选卡右栏当前角色名去掉 `[b]`、纯白 18px 常规字重，`ui_smoke` 断言无粗体。验证：keywords 1207、sim 12 行、ui_play、ui_smoke、ui_start、GAUNTLET OK、lan_state 129、ui_lan_anim、soak 68882 项、fuzz 483344/3008、ui_stress 142 项 0 泄漏 0 tween、shot 七图；探针已删。
> - 2026-12-02 第二轮收口（无规则/数值改动）：`LanSession` 终局迟到 RPC（HELLO_ACK/大厅/倒计时/START/ACTION_ACK）统一补 `finished` 门槛，迟到包不再把已结束会话拉回大厅或重置 `start_payload`；`lan_state` 122→126（4 项迟到包断言）。`battle_ui._die_fx_hints()` 复用 `refresh()` 已算的 `_hint_passives()`，避免每次点选重复过滤被动；`ui_smoke` 真实 PVE 等待 `time_scale` 10→60，连续 8 次全绿。验证：keywords 1207、sim 12 行、ui_play、ui_smoke、ui_start、GAUNTLET OK、lan_state 126、ui_lan_anim、soak 69026 项、fuzz 483260/3008、ui_stress 142 项 0 泄漏 0 tween、shot 七图；双进程真实 ENet 一局 host winner=1 / client winner=0（round 18、比分 0/1 镜像），探针已删。
> - 2026-12-02 验收复查（稳定性修复，无规则/数值改动）：按用户要求复核近期改动，修 3 处真实问题 + 1 处测试竞态。`dice_roll` 等待改本节点 `_process` 计时，起始页投骰中切场景不再报 `Resumed function 'roll()' after await...`；`battle_ui._animate_roll` 看门狗改真实 8 秒，`time_scale=60` 不再误判超时；`restore_snapshot` 整型严格 `TYPE_INT` 并补 strength/face_counts/stats 嵌套校验（lan_state 122）；ui_smoke 曜彩保留选骰回归先等真实 PVE 协程停在人类阶段（连续 8 次全绿）。验证：keywords 1207、sim 12 行、ui_play、ui_smoke、ui_start、GAUNTLET OK、lan_state 122、ui_lan_anim、soak 68948 项、fuzz 482345/3008、ui_stress 142 项 0 泄漏 0 tween、shot 七图；双进程真实 ENet 一局 host winner=0 / client winner=1（round 10、比分 1/0 镜像），探针已删。
> - 2026-12-02 开场回退原片 + 轻度调色（纯视觉）：用户否决 VideoGen 生成动画（「还是之前的动画比较好」），`INTRO_FMT` 回退 `assets/intro/`；原片挂轻度调色 shader（saturation 0.80/contrast 1.06/压最亮高光），不虚化不叠加；`intro_real/` 与源视频暂保留未引用待确认清理（**2026-12-04 已按用户批准清理**）。欢迎页 Night-Lab 统一保留。ui_start/ui_smoke 全绿 + 开窗目检；探针已删。
> - 2026-12-02 欢迎页 Night-Lab 统一 + 开场换生成动画（纯视觉、无规则/数值改动）：欢迎页删除自绘霓虹竞技场，改 Bg(bg_lab_night)+BgDim+Atmosphere 背景、钢质骰盘+青/钢环、玻璃面板、白色品牌标题+青副标题、琥珀主操作卡/青描边卡+小方片徽章、右下版本标签；开场经用户两次纠正（不要引擎真骰叠加→只要动画→生成新动画）改用 VideoGen 5s 真实骰子动画抽帧 110@24fps 存 `assets/intro_real/`，`INTRO_FMT` 指向新目录，旧全息原片保留不覆盖；白光转场/自动进入/音轨不变。验证：keywords 1207、sim 12 行、ui_play、ui_smoke、ui_start、GAUNTLET OK、lan_state 114、ui_lan_anim、soak 68974 项、fuzz 482699/3008、ui_stress 142 项 0 泄漏、shot 七图；开窗目检新开场与欢迎页后探针已删。**待用户开窗验收**。
> - 2026-12-02 视觉方向 A 落地（Night-Lab 氛围精修，纯视觉、无规则/数值改动）：用户经三张同布局概念图（精修/桌游/HUD）选定方向 A。新增 `battle_atmosphere.gd` 程序化氛围层（渐变天幕+漂移光斑+尘粒，blend_add，战斗/选卡共用，位于 BgDim 之上）；`ambient_bg` 循环加色彩分级+轻微景深 shader；BgDim 压暗 0.56/0.66→0.46/0.56 恢复背景细节；信息条/战绩面板改半透+亮边+软阴影玻璃感（gl_compatibility 无屏幕纹理，真模糊不可用）；骰子基础材质开菲涅尔边缘光；选卡静态底图 28s 呼吸推拉（投骰落地 2D 冲击环曾加入，按用户同日反馈删除）。`ui_smoke` 增氛围层/边缘光/冲击环断言。验证：keywords 1207、sim 12 行、ui_play、ui_smoke、ui_start、GAUNTLET OK、lan_state 114、ui_lan_anim、soak 68990 项、fuzz 482815/3008、ui_stress 142 项 0 泄漏 0 tween、shot 七图目检。概念图仅保留选定方向 A（`vibe_images/`），B/C 已删。**待用户开窗验收观感**。
> - 2026-12-02 第八轮复查（提效 + 稳定性，无规则/数值改动）：实测战斗页 refresh 1903µs/次、选卡 `_refresh_yc` 14.9ms/次、一次角色切换 37ms，根因是每次刷新新建 StyleBox 并重复套主题覆盖；`ButtonStyles` 与 `select_ui` 四个样式函数改为按「按钮+状态」缓存样式集与已套用状态，`battle_ui` 提示/预览颜色按状态缓存，`glossary` 只重套高亮变化的行 → refresh 203µs、`_refresh_yc` 91µs、角色切换 6ms、效果显示 152µs。`dice_roll` 翻滚 tween 改绑骰子节点（旧骰释放即 kill）；`Battle.restore_snapshot()` 补玩家行标量字段类型校验（`lan_state` 108→114）；`LanSession._rpc_hello` 补结束/开局门槛、开局与重赛的重复清空收敛为 `_reset_round_state()`；`opening`/`ambient_bg` 补 await 守卫与缺帧 exists 判据。核实不采纳：size_changed lambda 自动断开（非 bug）、快照增量协议（150 局实测最大 6436B@21 回合，余量充足）。`ui_smoke` 新增样式状态切换断言。验证：keywords 1207、sim 12 行、ui_play、ui_smoke、ui_start、GAUNTLET OK、lan_state 114、ui_lan_anim、soak 68796 项、fuzz 483349/3008、ui_stress 142 项 0 泄漏 0 tween、shot 七图；双进程两局含再来一局镜像（round 11/7、rev 84/52、比分 [2,0]），探针已删。
> - 2026-12-02 选卡右栏信息收口（纯 UI，无规则/数值改动）：删除 `InfoTitle`「出战确认」标题节点；`InfoLabel` 首行「已选」独立，下一行为纯白常规字重角色名（不加粗）；推荐曜彩与当前曜彩行只把曜彩名设为纯白，标签保持弱色；无曜彩角色不再重复「曜彩骰：无」。`ui_smoke` 断言无「出战确认」、前两行为「已选」「物理学院」、角色名与曜彩名带 `[color=#FFFFFF]`；`shot` 刷新。
> - 2026-12-02 选卡长院系名/角标修复 + 状态加固（纯 UI，无规则/数值改动）：`_make_char_card()` 对超过 8 字的院系名用 16px 单行显示（关闭自动换行并裁切，名称区 184×60），修长名称压住「已选」角标/越出卡片；角标移到卡片底部属性条下方（字号 13、底边对齐）。`_add_stat_row()` 统一夹取进度比例；`_on_char()`/`_on_yc()` 在切场景期间忽略输入；`_on_gauntlet()` 失败路径去掉重复刷新。`ui_smoke` 遍历 12 张卡断言名称文字宽 ≤184px、角标不与名称/最后一条属性重叠且不越出卡片，并断言生命科学「50%」原文保留与切场景输入锁定；`shot` 刷新目检。
> - 2026-12-02 选卡属性名与少年班攻击条（纯 UI，无规则/数值改动）：全部角色卡统一显示「生命值/攻击等级/防御等级」；少年班 atk=0（自由选骰）攻击条满格，数值保留 `?`。`ui_smoke` 遍历 12 张卡断言，`shot` 刷新。左上角单机/单挑去掉冗余「★=你」；联机保留星标并写「★ 是你」。
> - 2026-12-02 美术可读性精修（纯 UI，无规则/数值改动）：选卡右栏 578px；曜彩 3 列 4 行、滚动区 210px，11 枚全部可见；InfoLabel 加行距/分层着色；角色卡属性标签提亮；战斗按钮禁用态、模式标签、敌方骰标题、提示与战报提亮；战绩表格行距加大。
> - 2026-12-02 飘字/敌合计/挑战说明（纯 UI，无规则/数值改动）：伤害/回血飘字常规 52px、带来源 44px、敌方顶部 30px，寿命 1.4s；敌方信息条 y24 预留顶部空间；敌方已选合计 20→28px；选卡页「单挑中科大」上方增加「高难挑战 · 一命连战其余 N 个学院 AI（输一场即失败）」说明，单机显示、联机隐藏。
> - 2026-12-02 单挑中科大（单机挑战模式，无规则/数值改动）：单机选卡页「开始对局」上方新增「单挑中科大」；按选卡顺序依次挑战除自己外的全部学院 AI（当前 11 场），每场重置双方满血，输任意一场即失败，全部胜利通关；AI 使用各学院推荐曜彩。`GameStateData` 保存跨场景挑战进度并用 `gauntlet_is_valid` 校验；战斗页左上角三行显示场次/我方/敌方，战绩页胜利后「下一场」、失败/通关后「重新挑战」，状态失效时只可返回；「返回选卡」成功切场景后才清空进度。新增 `tests/gauntlet.gd`（非法输入/脏顺序/无曜彩/三行标签/下一场/失效降级）。进度只保存在本次运行中，退出游戏即结束本轮。验证：GAUNTLET OK、ui_smoke/ui_start 入口断言、全链见下。
> - 2026-12-02 血条伤害/回血飘字（无规则/数值改动）：`Battle.hits` 覆盖主伤害/连击/反击/瞬伤/荆棘/中毒；新增 `Battle.heals`，`heal(p,n,idx=-1)` 返回实际回血量并记录 `{target, amount}`（满血/阵亡/KO 后不记录），内部传明确索引；快照包含并做客机视图置换，`restore_snapshot()` 拒绝非法 target/amount。`battle_ui._flush_hp_stream()` 逐条消费 hits/heals（不复制数组）：伤害红字 `-N`（带来源）、回血蓝字 `+N`，居中在角色血条上方；敌方顶部空间不足时缩小字号并左右排开。`ui_smoke` 覆盖单机显示；`ui_lan_anim` 覆盖客机 target 置换后的本地红字/敌方蓝字。验证：keywords 1207、sim 12 行、ui_play winner=1 round=8、ui_smoke、ui_start、lan_state 108、ui_lan_anim、soak 69088 项、fuzz 482957/3008、ui_stress 142、shot 七图。
> - 2026-12-01 未投掷骰显示占位 1（无规则/数值改动）：按用户反馈，首回合防御方不再全部空白。`DieVisuals.UNROLLED_FACE_TEXT="1"`，未投掷普通骰（value=0）/曜彩骰（face<0）只显示朝向镜头的第 0 面并临时改成 1，其余面隐藏；`_label_for()` 用 `face_text` meta 保存原文字，投出后恢复全部真实刻字。核心 value/face 不变，不参与结算；tooltip 与曜彩效果仍「未投掷」。`shot.gd` 夹具给敌方已提交骰补真实点数；`ui_smoke` 断言防御方 value=0、第 0 面为 1、其余隐藏，并覆盖曜彩第 0 面非 1 的占位/恢复。验证：keywords 1207；sim 12 行；ui_play winner=1 round=3；ui_smoke；ui_start；lan_state 100；ui_lan_anim；soak 68978 项；fuzz 483162/3008；ui_stress 142 项；shot 七图刷新（占位 1 由 ui_smoke 断言）。
> - 2026-12-01 占位 1 后效率/信号稳定性收口（无规则/数值改动）：`DieView` 增 `_labels_rolled` 缓存，只在重建/骰面变化/未投掷↔已投出切换时写 Label3D，避免每次 `refresh()` 重复刷新刻字；`battle_ui._animate_roll()` 先挂 `DiceRoll.finished` one-shot 再启动 `roller.roll()`，避免错过同步信号白等 8 秒看门狗（正常结束/异常残留旧回调均断开）；`DieVisuals` 用 `FACE_TEXT_META`/`UNROLLED_FACE_INDEX` 常量；`ui_smoke` 增加同一视图“未投掷→投出→未投掷”的刻字缓存切换断言。验证：keywords 1207；sim 12 行；ui_play winner=1 round=8；ui_smoke；ui_start；lan_state 100；ui_lan_anim；soak 68968 项；fuzz 482962/3008；ui_stress 142 项；shot 七图。
> - 2026-12-01 中心点数标题用词修正（无规则/数值改动）：按用户反馈把中间标题统一为「我方骰子点数」/「敌方骰子点数」；`battle.tscn` 默认值、`battle_ui._set_sum_side()` 动态标题及 `ui_smoke`/`ui_lan_anim` 断言同步；UI 场景/代码/测试无旧文案。验证：keywords 1207、sim 12 行、ui_play winner=1 round=4、ui_smoke、ui_start、lan_state 100、ui_lan_anim、soak 69102 项、fuzz 482430/3008、ui_stress 142、shot 七图。
> - 2026-12-01 拖拽选骰（无规则/数值改动）：按住左键滑过多个骰子可一次选择/取消。按下只记起点，滑到另一颗才进入拖拽；起点未选→整段选择、已选→整段取消；命定骰跳过、每颗只处理一次，原地按下-松开仍为单颗 toggle；拖拽结束抑制 Button release 补发的 `pressed`（200ms）。玩家候选行 `Button.button_down/up` 接 `_on_die_button_down/_on_die_button_up`；`_input` 用 `InputEventMouseMotion.position` 命中 `_die_views.get_global_rect()`，`_process` 松手/阶段结束兜底；每滑到新骰子 `_lan_send_preview()` + `refresh()`。拖拽只在 `battle_ui` 实现一份，PVE/LAN 主机/客机共用；`ui_lan_anim` 也覆盖客机视图拖拽。验证：ui_smoke 拖拽选择/反向取消/原地点击；窗口探针真实鼠标 select/deselect/click 均 true（已删）；keywords 1207；sim 12 行；ui_play winner=1 round=9；ui_start；lan_state 100；ui_lan_anim；soak 2000 局 0 失败（68886 项）；fuzz valid 20003 步 0 失败（482622 项）；fuzz invalid 3000 步 0 失败（3008 项）；ui_stress 142 项 0 失败 0 泄漏；shot 七图；双进程完整 LAN 一局 host winner=0 / client winner=1（round=17，客机 drag_used=true，镜像），探针已删。
> - 2026-12-01 选骰展示复查与效率收口（无规则/数值改动）：复查确认左上敌方所选、右下我方所选、中心当前方骰子点数（我方蓝/对方红）、未选方已提交合计贴骰块上/下均已实现。`_view_active_idx()` 统一权威 idx→视图 idx（非法值 -1，客机置换仅一处）；`_enemy_sum_now()` 统一「预览→已提交→-1」；`_sum_side` 缓存阵营，只在蓝/红切换时重套样式；中心/贴块总计文本仅在变化时赋值；快照 `start/round_open` 恢复候选行。`ui_smoke` 增加 6 颗所选块换行/不压玩家条断言。验证：keywords 1207；sim 12 行；ui_play winner=1 round=7；ui_smoke；ui_start；lan_state 100；ui_lan_anim；soak 2000 局 0 失败（68804 项）；fuzz valid 20001 步 0 失败（482954 项）；fuzz invalid 3000 步 0 失败（3008 项）；ui_stress 142 项 0 失败 0 泄漏；shot 七图；双进程完整 LAN 一局 host winner=0 / client winner=1（round=8，镜像），探针已删。
> - 2026-12-01 选骰展示（无规则/数值改动）：中心改为唯一 `SelSum` 圆环，只显示当前选骰一方——我方蓝「我方骰子点数」/对方红「敌方骰子点数」，由 `_active_idx` 驱动；LAN 对手选骰优先用 `_enemy_live_ids` 实时预览，否则用已提交 `players[1].sel`，都没有显示 0；移除 `EnemySelSum` 并列粉圈。敌方 `EnemyDiceTotal` 移到骰行下方（仅提交后显示）；新增右下 `PlayerDiceBlock`（合计在上、5 列 96×132、标题「我方所选」在下），右缘 1540/底缘 906 与左上敌块镜像；我方提交后候选行隐藏、所选骰子移到右下块，新回合恢复候选行。`_own_selected()` 过滤已移除曜彩骰并按值排序；`_active_idx` 在 PVE 阶段/提交、LAN 主机本地/远程、客机快照 `active` 视图置换时同步，纯 UI 不参与权威结算。验证：keywords 1207；sim 12 行；ui_play；ui_smoke（单中心蓝/红/隐藏、贴块布局）；ui_start；lan_state 100；ui_lan_anim；soak 2000 局 0 失败（68876 项）；fuzz valid 20007 步 0 失败（482857 项）；fuzz invalid 3000 步 0 失败（3008 项）；ui_stress 142 项 0 失败 0 泄漏；shot 七图（新增 `shot_own_selected.png`）；双进程完整 LAN 一局 host winner=0 / client winner=1（round=10，镜像），探针已删。
> - 2026-12-01 第三轮复查（未投掷骰刻字 / 合计隐藏两态 / 预览收口；无规则/数值改动）：①新增 `DieVisuals.face_labels_visible()/apply_face_label_visibility()`，`DieView` 与 `DiceRoll` 共用，修复未投掷的曜彩骰在 3D 投骰演出中露出第 0 面刻字（可能恰好是 1 点）；静态行与演出中的空骰面都隐藏全部贴面数字。②中心合计隐藏拆成 `_sum_anim_hidden`（投骰/重投/曜彩演出）与 `_sum_phase_hidden`（结算/终局/超时/断线），动画结束只清动画标志，不再把结算/终局合计错误恢复；坏 anim meta 不会永久隐藏；ACK 拒绝/无动画时恢复。③LAN `SELECTION` 预览只更新合计标签而非整页 `refresh()`（避免提前消费掉血飘字）、重复预览去重、发送前检查连接/回合、接收端拒绝非法回合/阶段；`_on_reroll` 重投前真正隐藏合计。验证：keywords 1207；sim 12 行；ui_play；ui_smoke（两态隐藏断言）；ui_start；lan_state 100；ui_lan_anim（预览过滤）；soak 2000 局 0 失败（68900 项）；fuzz valid 20003 步 0 失败（482930 项）；fuzz invalid 3000 步 0 失败（3008 项）；ui_stress 142 项 0 失败 0 泄漏；shot 六图；双进程完整 LAN 一局 host winner=1 / client winner=0（round=10，预览 18/20）；预览 RPC 双向探针 OK（已删）。**未投掷骰显示口径已被上方占位 1 条取代；隐藏错误第 0 面的实现保留。**
> - 2026-12-01 首回合防御方空骰面 + 双方选骰合计 + LAN 实时预览：①`_open_round_ui()` 不再预投双方，各阶段 `roll_phase(idx)` 才投；未投掷骰子 value=0，`DieView` 隐藏贴面数字（空骰面），标题「敌方未投掷」；第 2 回合起未重投仍显示「敌方上回合」。②战斗页中心新增粉色 `EnemySelSum` 圆环，与蓝色 `SelSum` 并列：我方随 `_sel` 实时求和，敌方在提交或 LAN 实时预览时显示，投骰/重投/结算/终局隐藏；移除 0.9 秒短时 `_enemy_sum_shown`。③协议升 v4，新增 `SELECTION` 实时选骰预览 RPC（带 round/phase，`LanProtocol.valid_preview_ids` 过滤），只作 UI 提示，不参与权威结算。验证：keywords/sim/ui_play/ui_smoke/ui_start/lan_state 100/ui_lan_anim/soak/fuzz/ui_stress 142/shot 全绿；双进程完整 LAN 一局 host winner=1 / client winner=0（round=10，预览包 18/20，探针已删）。**该条“空骰面”显示已被上方占位 1 条取代；不预投逻辑保留。**
> - 2026-12-01 联机复查收口：`LanProtocol.valid_selection()` 要求有曜彩角色必须带曜彩（空曜彩只允许 yc=0 角色）；`LanSession` 大厅状态/倒计时取消增加 `game_active` 守卫，`_clear_ready_state()` 统一清准备；`LanUi` 兼容 `Array`/`PackedStringArray`；`lan_state` 97 项。
> - 2026-12-01 欢迎页骰子/返回/联机入口/准备倒计时：①起始页 `TRAY_SPREAD` 1.35→2.1，骰子约 120–150px，接近战斗候选骰。②选卡页 `QuitBtn`→`BackBtn`「返回」，结束联机会话后回 `start.tscn`。③单机选卡隐藏联机按钮/状态行、按钮为「开始对局」；好友对决进入联机模式才显示「联机设置」/准备状态。④主机地址按 `IP.get_local_interfaces()` 列各网卡 IPv4/公网 IPv6（2000::/3），VPN/ULA/链路本地单列，滚动区 320px。⑤局域网协议 v3：双方选角合法后各点「准备」，主机在双方准备后启动 3 秒真实时间倒计时，客机同步显示「3/2/1/开始！」；本地点准备即锁定选角（取消准备后可改选），倒计时期间不可取消；取消/断线/重赛/开局清空准备。验证：keywords/sim/ui_play/ui_smoke/ui_start/lan_state 97/ui_lan_anim/ui_stress/shot 全绿；双进程倒计时均约 3202ms 后进入 Battle，完整 LAN 一局 host winner=0 / client winner=1（round=9，探针已删）。
> - 2026-12-01 欢迎页/选卡/战斗统一（选卡联机按钮/开始按钮口径已被上条取代）：①选卡页角色卡徽章 46→54/字 22→30、角色名 17→20、属性标签 13→15/数值 18→22，曜彩按钮 17→20 且 44px 高/6px 行距（11 枚仍全可见），右侧/顶栏字号同步放大。②开场保留 110 帧原片 + 白光，播完自动切 `start.tscn`，不再有开始按钮/透明点击层/开场 BGM/162 帧循环（loop 帧只供战斗 ambient）。③单机/联机统一：起始页两个入口都切同一个 `select.tscn`，好友对决只置 `GameStateData.lan_prompt` 让选卡页自动打开唯一联机浮层（当时选卡页始终显示联机按钮/状态行、按钮恒为「开始对局」；该口径已被上条“单机隐藏联机入口 + 准备/倒计时”取代）；战斗页左上角状态标签两种模式共用，结算页统一「返回选卡 / 再来一局」，PVE 也支持再来一局；`_open_round_ui()/_settle_round_ui()` 共用回合开始/结算大字。验证：ui_start/ui_smoke/ui_play/lan_state/ui_lan_anim 全绿；双进程起始页→好友对决→选卡→开局并打到第 12 回合终局（host winner=0 / client winner=1，统一结算页「返回选卡/再来一局」），PVE 再来一局探针重开 Battle（探针已删）。
> - 2026-12-01 第二轮代码复查：开场 `Video` 改为 `KEEP_ASPECT_COVERED`，与 `_update_overlay()` 的 cover 点击层公式一致（修非 16:9 窗口下烤入按钮错位），并缓存视口尺寸；选卡曜彩按钮 48→42px、行距 10→8，11 个曜彩 6 行 292px 全部落在 300px `YcScroll` 内（`ui_smoke` 断言 + `shot` 目检）；`select_ui._on_lan_game_start()` 再做数组类型/本地角色曜彩校验并抽 `_lan_start_failed()`，联机浮层支持 Esc；`battle_skin` 已显示面板立即套皮肤。验证：`ui_start`/`ui_smoke`/`ui_play`/`lan_state`/`ui_lan_anim`/`ui_stress`/`shot` 全绿；双进程选卡页开局探针 host/client 均进入 Battle、players=2（探针已删）。
> - 2026-12-01 视觉合并后复查与稳定性收口：确认核心/结算/AI/`lan_*`/`battle_ui.gd`/`start.tscn`/`start_ui.gd` 未在合并中修改，战斗场景 44 个 `%` 节点与功能节点布局/文本/可见性/鼠标过滤与合并前一致，选卡状态机函数不变。修：选卡 LAN 状态行换行（最多 3 行、超出省略；`YcScroll` 330→300 预留 30px，1080p 实测 3 行刚好不溢出）；开场进入循环前 drain 原片线程预取，并确认乒乓 0/161 是两端不是相邻帧、缓存继续用 `absi`；开场切场景失败恢复而不是黑屏；`opening.gd`/`bgm.gd` 退出显式 stop 音频；`battle_skin` 缓存 StyleBox 并降级缺失节点；`ui_smoke` 加 autowrap 断言。`ui_smoke`/`ui_start`/`ui_play`/`lan_state`/`ui_lan_anim`/`shot`/`ui_stress` 全绿（142 项 0 失败 0 泄漏）。`gameplus/` 源目录已按用户要求删除（276 个源素材已全部复制到 `game/assets/`）。
> - 2026-12-01 gameplus 视觉合并：主场景改为 `opening.tscn`（后续已改为自动跳转、无开始按钮/循环）；选卡页 Night-Lab 重设计（4 列角色卡 + 右侧曜彩/出战确认面板 + 青光/琥珀按钮 + 退出），保留当前联机/单机逻辑；战斗页全套视觉（`bg_lab_night` 背景 + 162 帧动态环境 + 暗角 + 深色玻璃信息条/按钮/弹窗 + BGM），当前节点/布局/LAN 快照动画不变；起始页保持现有 3D 骰盘。素材 `game/assets/`（272 JPG + 3 WAV + 1 PNG），`--import` 276 步；`opening.gd`/`ambient_bg.gd`/`bgm.gd` 无头跳过视觉加载；验证链全绿、shot 六图目检、双进程 ENet 一局 host `winner=0 round=8` / client `winner=1 round=8`、score `[1,0]`；临时探针与额外截图已删除，`gameplus/` 源目录已删除（运行时只用 `game/assets/`）。
> - 2026-12-01 联机模块复查与稳定性收口：主机侧大厅/动作/`BATTLE_READY`/再来一局 RPC 统一要求 `handshake_done`（大厅类还要求未开局）；客机 RESULT 优先采用主机权威 `score`；客机开局快照同一 revision 只恢复一次、连续 3 份坏快照以“状态同步失败（快照无效）”收局；RESULT 到达结束当前人类阶段；新回合清残留敌方合计计时。`lan_state` 当时 85 项（现 100 项）。双进程真实 ENet 全场景两局含再来一局：逐快照 meta/data 哈希两轮 201/201、110/110 均无差异、revision 连续（163/145、63/103）、每局 3D 投骰 48/48、42/42 与 20/20、30/30 一致、视图置换状态签名逐快照一致；开窗双实例截图核对同回合骰面/镜像战绩。临时探针与截图已删除。主机侧投骰/曜彩/重投的动画快照已统一收敛为 `_lan_publish_anim()`（先隐藏对应骰行、带 anim meta 发布，消除 5 处重复构造）；重构后真实双进程战斗探针一局 `round=14`、动画 35/35、胜负镜像通过（探针已删）。
> - 2026-12-01 开局双方投骰（已被同日第三轮“各阶段投骰 + 空骰面”取代）：首回合防守方原来要等自己阶段才投骰，导致客机自己的骰面为空、主机敌方行没有客机骰子；当时改为 PVE/LAN 在 `round_open` 后预投双方骰子，各阶段仍播放一次投骰演出；但防御方会在演出前提前露出结果（曾显示 1 点），现改为各阶段投掷、未投骰按用户口径显示占位 1（核心 value=0）。
> - 2026-11-30 客机重投/曜彩显示修复：客机发出动作后 `_run_lan_view()` 正 await `_human_phase()`，主机下发的动画快照只排队、不播放，骰行一直隐藏；现 `_human_phase()` 等待循环直接消费 `_lan_anim_queue`，播完 3D 演出再恢复输入，动画 id 缺失时也恢复骰行/输入；`ui_lan_anim` 覆盖该场景。临时双进程真实对局强制客机重投验证 `saw=true ok=true row=true human=true dice=5`，探针已删除。
> - 2026-11-30 单机入口：（历史口径）起始页「单机游戏」曾隐藏「局域网联机」按钮；现单机入口隐藏联机按钮/状态行、好友对决才显示「联机设置」，`single_player` 已删除。
> - 2026-11-30 联机动画同步：主机随机后把新骰值与 `anim/anim_ids/anim_idx/anim_quick` 一并放进快照；主客两端按同一批 `die.id` 播放 3D 投骰/重投/曜彩动画（主机也播放客机阶段的投骰），联机动画当时用 `DiceRoll.roll(..., sync=true)` 按稳定 id/点数/顺序生成同一段翻滚轨迹（无随机种子通道，单机/起始页仍用 Crypto 随机翻滚；**2026-12-05 起改为**主机 Crypto 生成 `anim_params` 随快照下发，见顶部同日条）；客机由 `_run_lan_view()` 串行队列播放并在动画/ACK 前锁输入；提交快照带 `committer`，对手提交时两端都显示 0.9 秒敌方合计。另加客机 `BATTLE_READY` 就绪握手（主机收到才开第一轮）与 RESULT 延迟收面板（先播完排队动画）；临时双进程真实对局探针逐段核对一致（16/16、5/5 两局，含 reroll/yaocai），探针已删除。
> - 2026-11-30 代码优化与稳定性复查：`Battle._make_player_base()` 让快照恢复不再创建会被丢弃的 Die；`restore_snapshot()` 拒绝同玩家/跨玩家重复骰 id、重复选骰与选择对方骰（`lan_state` 81 项）；`LanSession` 集中连接/握手看门狗（客机 20 秒、主机侧 15 秒），起始页删除本地计时器、选卡页同样受保护；起始页修文字标签拦截骰盘点击并共用刻度网格/材质；`battle_ui` 修客机先手时敌方骰来源误标、残留排队阶段、重复 die_ids、动作队列上限、断线后仍关回合/等演出；`select_ui` START 切场景期间禁止断开联机。无规则/数值改动。
> - 2026-11-30 起始界面：新增 `game/scenes/start.tscn`、`game/scripts/ui/start_ui.gd`、`game/scripts/ui/lan_ui.gd`；左侧 3D 骰盘（2 顶刊论文 + 2 六面 + 1 八面，点击重投）复用 `DiceRoll`/`DieVisuals`，右侧单机/好友对决；好友对决建立 `LanSession`，连接成功后进选卡；主场景改为 `start.tscn`。新增 `tests/ui_start.gd`。
> - 2026-11-30 局域网复查修复：主机 commit 分胜负后仍 settle/round_close（战绩回合数不再少 1）、阶段前清结算大字、客机新回合清本地高亮、`restore_snapshot` 两阶段校验不污染 Die、去掉重复 commit 快照；客机按快照 meta 显示阶段横幅/结算大字；未投掷骰隐藏贴面数字；起始页加入 20 秒握手超时；`lan_state` 增至 66 项。无规则/数值改动。
> - 2026-11-30 局域网 1v1：新增 `game/scripts/net/lan_protocol.gd`、`lan_session.gd`（ENet 官方、手动 IPv4/IPv6、UDP 42420、`/root/LanSession` 非 autoload）；选卡 LAN 浮层、昵称/主机客机、双方选角同步；主机跑 Battle/Crypto、客机只发意图；`Die.id` + `Battle.snapshot()/restore_snapshot()` + 客机视图置换；断线判负、60 秒超时、会话比分、再来一局；`tests/lan_state.gd` 54 项。临时双进程探针已验证 IPv4/IPv6、断线/超时、10/20 局 loopback，验证后删除。自动发现/42421 暂缓。
> - 2026-11-30 联机复查：动作 ACK（拒绝恢复输入）、主机掉线判负方向修正、大厅断线清理/不记分、结果后断线禁用再来一局、选卡页“断开联机”与已完成 session 清理；`lan_state` 增至 54 项。
> - 2026-11-30 联机生命周期修复：同帧重建会话仍是 `/root/LanSession`（修节点被改名导致 RPC 路径失配）；连接失败先清角色再通知 UI 并恢复单机开始按钮；联机终局「返回选卡」结束会话、「再来一局」保持连接；战斗场景加载前到达的结果/断线补放，且 LAN 模式改由 `start_payload` 判定；左上角联机标签固定三行不压敌方条；选卡页断线后自动清理已结束会话；重赛清空旧选角、合法曜彩/重投重置超时、超时快照先发送；`lan_state` 54 项。无规则/数值改动。
> - 2026-11-30 IPv6 联机收口：支持 `[::1]` 方括号和全局 IPv6；Godot/ENet 无法用 `%zone` 字面量握手，因此明确拒绝并提示改用全局 IPv6；主机地址去重/过滤 loopback/APIPA、全局与链路本地分组，220px 滚动避免多网卡面板溢出；动作包发送前 64 KiB 预检；断线判负后关闭 ENet、不保留监听；客机对非法 `START` 清空半开会话，建房/加入失败、连接失败会摘除空会话并清空地址提示；IPv6 `::1` 双进程握手/START/断线判胜通过。
> - 2026-11-30 联机细节复查：协议升 v2，客机动作带 `round`，主机按当前 `round/phase` 拒绝迟到包；修复主机先广播阶段快照、再清动作队列导致快速回包被吞的 60 秒超时竞态；`reset/close` 先置 `_ended` 再关 peer，客户端各 RPC 增加结束态守卫，终局后断线保留正常战绩文案；选卡页 `_ready` 补查已结束/空 `role` 会话，START 场景加载失败会结束会话；移除未使用且未校验发送者的 BYE RPC；`%zone` 输入给出明确提示。双进程 v2 握手/大厅/START/动作 ACK/REMATCH_GO 通过；两端需使用同一版本，旧版会在握手时被拒绝。
> - 2026-11-28 测试代码瘦身：`ui_play`/`ui_stress`/`shot` 共用 `ui_driver.gd` 假人操作；`soak`/`fuzz_actions` 共用 `test_lcg.gd`；`ui_play` 加 `time_scale=10`（约 97s → 5–10s）；`ui_stress` 默认 10 局 + 50 次往返、`time_scale=60`（约 35s；深度压力可传 `--games=30 --cycles=100`）；删除临时 `debug1.gd`。默认链与深度 30/100 均验证通过。
> - 2026-11-28 第七轮复查：使用曜彩后不再清空已选骰；效果显示在确认/重投/使用曜彩/打开曜彩弹窗/进入战绩页时自动关闭（修终局面板盖住战绩页）；`KEYWORDS["力量"]` 补回 DESIGN §3 地球「攻击后」末句；`pool` 缺键/未知键、命定截断、`round_le` 阶段、`sum_ge` 后攻击值重算等数据健壮性兜底；`ui_smoke` 加对应回归断言。无规则/数值改动。
> - 2026-11-27 第六轮复查微优化：修状态栏力量「（下回合）」标记只看第一层的问题（永久力量 + 临时力量混合时漏标，改为遍历任意层，`ui_smoke` 加断言）；`battle_ui.refresh()` 每帧预计算 `_hint_passives()` 供逐骰金色判定复用；`DieView.set_selected()` 去掉重复 `arm_render()`（选中材质切换已补帧）。无规则/数值改动。
> - 2026-11-27 第五轮冗余合并 + 官方滚动替换：金色常量收敛到 `GlossaryPanel.GOLD`（`kw_bbcode()` 默认色与 `HINT_FX_LIT` 共用）；`ui_smoke._fake_player()` 合并假玩家构造、`shot._fast_forward()` 合并快进等待；经用户批准，效果显示滚动改用官方 `ScrollContainer.ensure_control_visible()`（末行贴底完整显示，`ui_smoke` 断言末行完全可见），`Geometry3D` 凸包仅点集、不适用。
> - 2026-11-27 第四轮复查收口：核心/UI/测试复查无新增可复现 bug；信息条布局判据常量化 `INFO_LAYOUT_MIN_W`、`_fx_ctx()` 注释更新、`ui_smoke` 假玩家断言块恢复真实 `_phase/_need/_sel`；验证链全绿。
> - 2026-11-27 开局黑块修复：第一回合投骰期间的中部黑块来自敌方信息条被 `RichTextLabel.fit_content` 首帧最小高度撑高；`_sync_enemy_row()` 现先判布局完成（`enemy_passive.size.x >= 100`）才按内容收紧，否则用空条高度，布局后的 refresh 再收紧。
> - 2026-11-27 提示逻辑去重（无行为变化）：`_sel_ready()`（就绪判断唯一）、`_hint_passives()`（提示被动三重过滤唯一）、`_yaocai_face_fx()`（曜彩面效果取表唯一）、`_fx_hint_ok()`（不屈一次性过滤）；浅色提示与金色加深共用，`_die_fx_hints()` 预计算提示被动并复用求值 ctx。
> - 2026-11-27 骰下提示两态：取消面数标注（六面/四面等只在悬停 tooltip 保留），普通骰只列可能效果——未选中浅灰蓝、确定会生效时金色（对子类选中对子即金且只金凑对骰；全偶数/全相同/全为某值须选满才金）；网安/工程不逐骰标注，地球只标全 6 的力量×100%+治愈，生命不屈用后不显示；`_die_lit_fx()` 逐骰判定归属，`_active_fx()` 供「预期效果」行；`GlossaryPanel.kw_bbcode()` 支持颜色参数。
> - 2026-11-27 选中骰高光：`DieVisuals.selected_material_for()` 为选中骰按骰型+基色单独缓存材质变体（粗糙度 0.50、镜面 0.40、自发光 +0.05），`DieView._apply_material()` 只切换 `material_override`；未选中骰与投骰演出不变，骰体保持不透明。
> - 2026-11-27 第三轮：修受伤被动瞬伤漏记战绩、骇入跨回合残留、投骰计时器生命周期；统一 `FX_NAMES`/`_damage_after_defense()`/`_selection_ready()`/`_enemy_selected()`，复用 `_face_basis()` 并删除死函数；keywords 增至 1207。同日收尾：曜彩可用性收敛为 `yaocai_reason()` 单一来源，面号上限改取曜彩面表长度。
> - 2026-11-27 第二轮：d8 静姿倾角压到 `-8°`（结果面正视玩家）、d6 略减到 `-14°`，d4/d12 保持；选骰阶段在页面中心用蓝圈实时显示我方/敌方当前选骰合计（敌方提交后显示 0.9s）。
> - 2026-11-27 骰面修复：静态 3D 骰按投影包围盒居中并按骰型自动放大正交 `size`（d8 约 2.5），修 d4/d8/d12 顶尖/边角被 SubViewport 裁切；八面骰主色改为 `#FDB26B`。
> - 2026-11-26 选骰 UI 第五轮：选中金边壳层 1.06→1.10 加粗；DiceTip 上提 16px（y664–692）；敌方骰块移出敌方信息条，放到框外名字正下方（96×132、`GridContainer` 5 列、第 6 颗换行、来源标题行右侧「总计 N」；与玩家骰共用同一 `display_rotation`/正交镜头/灯光/材质）。
> - 2026-11-26 代码整理：抽出 `ButtonStyles` 共用按钮样式、`DieVisuals.make_die_instance()` 共用骰体+刻字装配、`_obtain_view()/_prune_views()` 共用骰行池化、`_phase_passives()` 共用阶段被动过滤；`select_ui`/`battle_ui`/`die_view`/`dice_roll` 已接入。验证链见下。
> - 2026-11-26 3D 骰外观：数字贴面、骰体全不透明、d6/曜彩官方 `BoxMesh` + d4/d8/d12 精确正多面体、`CULL_FRONT` 不透明反壳描边；选骰静态视图改为「结果面正对玩家 + 绕屏幕水平轴 18° 上仰（d4/d8 三角面 28°）」（正交镜头 size 2.0，露出底面/侧面）；敌方骰块为玩家骰行的 96×132 缩小版（提示/总计/不可点击）。
> - 2026-11-25 方向调整：云服务/战绩存储暂停，`server/` 原样保留；优先级 **P1 稳定性 → P2 局域网 1v1 → P3 AI → P4 美术**；LAN v1 口径已确认；稳定性两轮已完成。2026-11-30 的最终实现改为仅手动 IPv4/IPv6，自动发现/42421 暂缓。
> - 2026-11-17 界面打磨三轮：选卡选中态/1280px 居中、战绩面板自适应+三列表格、曜彩弹窗遮罩、主操作按钮金色启用态、信息栏内边距/按钮列防重叠/长被动边界。
>
> **5 份文档分工**：`AGENTS.md` 硬规则/命令/菜谱 · `CONTEXT.md` 架构/代码索引/进度/踩坑 · `DESIGN.md` 规则权威/裁决/待办 · `README.md` 文件登记（本文件）· `GODOT_GUIDE.md` 引擎操作/验证。

## 项目概览（给协作者）

- **是什么**：1v1 骰子对战游戏「科大战力党」；角色为科大院系，玩法借鉴《崩坏：星穹铁道》「上骰了！战力党！」。
- **技术**：Godot 4.7.2 + GDScript；2D 主界面 + 投骰、选骰与敌方骰子 3D；单机 PVE（贪心 AI，含「单挑中科大」连续挑战）+ **局域网 1v1**（ENet、手动 IPv4/IPv6、UDP 42420、主机权威、客机意图）。独立玩家数据存储服务端 `server/`（Python 3 标准库 + SQLite）**2026-11-25 起暂缓**，保持原样、不参与游戏运行。
- **规模**：12 角色、11 曜彩骰、18 个关键词；规则见 `DESIGN.md` §1/§3，数值见 `参考素材/角色，骰子参数.xlsx`。
- **运行**：`Godot_v4.7.2-stable_win64.exe --path "D:\warrior party\game"`（开窗游玩；开场播完自动到起始页，左侧骰盘可点击投骰，右侧选择单机或好友对决；好友对决进入选卡页后自动打开联机浮层，联机双方各点「准备」后 3 秒倒计时开局；单机选卡页不显示联机入口，左上角「返回」回起始页）。
- **验证**：`cd game` → `keywords.gd`（应 `KEYWORDS pass=1207 fail=0`）→ `ai.gd`（应 `AI OK pass=55 fail=0`）→ `sim.gd`（12 行胜率表）→ `ui_play.gd`（应 `UI PLAY DONE`）→ `ui_smoke.gd`（应 `UI SMOKE OK`，含首回合防御方占位 1/曜彩占位与投出恢复/中心蓝红切换/提交后中心合计停留 0.5s/左上右下贴块/拖拽多选与取消/战报伤害·治疗·效果中文句式与完整战报面板/双方曜彩名只读介绍页/按钮手型光标随可用性切换（防守时重投/未选够时确认为箭头，选够/攻击可重投为手型）/骰下提示缓存（签名未变复用、骰点/阶段变化失效）/伤害红字与回血蓝字在血条上方且字号 52/44/30px、寿命 1.4s/敌方合计 28px/12 张卡完整属性名与少年班攻击条满格断言/长院系名宽度≤184px 与角标不重叠且不越界/无「出战确认」标题、「已选」单列与角色/曜彩名纯白/生命科学「50%」原文/切场景输入锁定/样式状态切换（角标与曜彩描边随改选移动、确认金边与提示颜色随就绪态切换）断言）→ `ui_start.gd`（应 `UI START OK rolls=2`，含开场自动进起始页/好友对决自动浮层/单机同页/返回回起始页）→ `gauntlet.gd`（应 `GAUNTLET OK`，含单挑中科大非法输入/脏顺序/无曜彩/入口/高难挑战说明/顺序/跳过自己/三行标签/满血/推荐曜彩/首回合 round 与 appear_fx/击败数文案/通关 AI自动对战按钮/下一场重播/失效降级）→ `exhibition.gd`（应 `EXHIBITION OK`，含随机双学院/双方 AI/蓝红方预览与文案/红先蓝后提交/完整一局/再来一场）→ `pause.gd`（应 `PAUSE OK`，含左侧去 01/02/暂停面板/单机冻结/联机等待/客机暂停请求 5 秒兜底）→ `coin.gd`（应 `COIN OK fails=0`）→ `lan_state.gd`（应 `LAN_STATE OK checks=188 fails=0`，含 `hits`/`heals` 与客机 target 置换、顶层 players/dice/stats 容器类型、非法事件守卫、战报条目与 LOG_MAX 上限、玩家行标量类型与 strength/face_counts/stats 嵌套守卫、骰行/上下文深层类型与动作结构校验、终局迟到 RPC 守卫、暂停双方继续门槛、暂停期动作/预览拒绝与结果清暂停）→ `ui_lan_anim.gd`（应 `UI LAN ANIM OK`，含客机视图拖拽、客机 HP 飘字 target 置换与对手提交合计停留断言）→ `soak.gd`（应 `SOAK OK`）→ `fuzz_actions.gd`（应 `FUZZ OK`；invalid 用 `-- --mode=invalid`，默认 3000 步）→ `ui_stress.gd`（开窗，应 `UI STRESS OK`）；改布局/视觉再跑 `shot.gd` 九图（含投骰瞬间 `shot_roll.png`、选中态 `shot_dice_selected.png`、我方右下所选块 `shot_own_selected.png` 与完整战报 `shot_log.png`）。局域网另开两个窗口手测。详见 `GODOT_GUIDE.md` §3。
- **当前状态**：开场过场（自动跳转）→ 起始页 → 两种模式共用选卡页（单机隐藏联机入口；好友对决自动打开联机浮层）→ PVE / 局域网 1v1 可玩（选卡 → 战斗 → 统一战绩页，PVE 也支持再来一局；LAN 主机/客机、各网卡 IPv4/公网 IPv6、双方准备 + 3 秒同步倒计时、断线判负、60 秒超时、会话比分）；2026-11-26 完成代码整理轮与 3D 骰外观/对手骰行重做；2026-11-27 加入静姿倾角/中心选骰合计并完成多轮审查；2026-11-28 第七轮交互修正/数据健壮性 + 测试瘦身；2026-11-30 完成起始界面与局域网 M1–M4 + 复查修复（自动发现暂缓）；2026-12-01 完成联机复查与双进程/双窗口对称性验证，合入 gameplus Night-Lab 视觉，完成欢迎页骰子缩小/返回按钮/单机联机入口收口/主机地址与准备倒计时，完成首回合未投掷骰显示占位 1/中心双方选骰合计/LAN v4 实时预览与第三轮复查（未投掷骰刻字/合计隐藏两态/预览收口），并完成选骰展示改版（中心当前方骰子点数、左上/右下所选骰块、七图截图）与拖拽选骰（按住左键滑过多颗选择/取消）；2026-12-02 完成血条上方伤害/回血飘字（红字 `-N` / 蓝字 `+N`，含主伤害与全部效果伤害，`Battle.heals` 记录实际回血并随快照同步），并复核单机/LAN 主机/LAN 客机共用路径（客机 target 置换、非法 HP 事件快照守卫）；同日完成「单挑中科大」单机挑战模式（选卡页入口、跳过自己、每场满血、AI 推荐曜彩、战绩页下一场/重新挑战，含状态校验/三行标签/失效降级）；并按反馈放大血条伤害/回血飘字、放大敌方已选合计、在「单挑中科大」按钮内增加高难挑战说明；随后完成美术可读性精修（右栏/曜彩网格/InfoLabel 分层、按钮禁用态与战斗文字对比度、战绩表格间距），并把角色卡属性名统一为「生命值/攻击等级/防御等级」、少年班攻击等级条按满格显示。验证链全绿，待用户双窗/两台机与视觉实玩验收；2026-12-04 完成战报增强（逐条伤害/治疗/效果中文记录、点击查看完整战报面板）、双方曜彩名点击查看只读介绍页、refresh 文本缓存（空闲/人类选骰态约 -36%/-35%）与 Esc 层级修复、全屏 HUD 等比缩放、角色卡加高与单挑提示入按钮；可用按钮统一手型光标、禁用按钮（防守时重投、未选够的确认等）为箭头；骰下提示按效果词/选骰签名缓存，拖拽选骰刷新开销约 -46%；2026-12-05 单挑每场战绩页显示「当前已击败 N 个敌人」，通关后新增「AI自动对战」随机双学院表演赛（双方 AI、蓝/红方文案、硬币/骰子出现/投骰/结算/战报同源，「再来一场」重抽）；同日战斗页左侧轨道牌去掉 01/02 编号，右上角新增「暂停」键，单机冻结/恢复，联机任意一方暂停后双方同步暂停、双方都点「继续游戏」才恢复（协议 v5）；同日完成 P3 AI 强化（7 院参考 + 后补五院/防御 + 期望值重投，`tests/ai.gd` 55 项）、AI 选骰逐颗点亮、先手硬币与骰子出现粒子；2026-12-05 完成第三轮代码稳定性/联机加固与小性能优化（结算屏障/快照语义校验/坏快照断线/暂停与提交合计收口），全链 + soak/fuzz/ui_stress + shot 九图 + 双进程 ENet 探针通过，待用户实玩验收。
- **下一步**：P2 局域网实玩验收（同机双窗 + 同 Wi-Fi 两台机）→ P3 AI 强化（已完成，待实玩体验）→ P4 美术（Night-Lab 已合入，按反馈细修）；云服务/战绩存储暂停（`server/` 原样保留）。已知缺口见 `DESIGN.md` §11 与 `CONTEXT.md` §9。
- **约定**：数值归用户（xlsx 唯一权威）；随机只用 Crypto；不用 autoload；git 提交由用户负责。

## 我想知道…该看哪份文档

| 问题 | 去处 |
|---|---|
| 这个项目是什么、有哪些硬规则、常用命令 | `AGENTS.md` |
| 改某个功能要去哪个文件/函数 | `CONTEXT.md` §5.1 代码索引 |
| 某个状态字段是什么意思、什么时候清零 | `CONTEXT.md` §5.2 玩家字段词典 |
| 想审查 2026-11-12 / 2026-11-26 代码整理轮、哪些不用重复报 | `CONTEXT.md` §5.3 代码审查入口 |
| 某条规则为什么这么定、谁拍的板 | `DESIGN.md` §9 已定约定 / §10 决策日志 |
| 写被动时能用哪些条件/效果字符串 | `DESIGN.md` §5.1（§5.2 是已知实现缺口） |
| 现在做到哪了、下一步做什么 | `DESIGN.md` §11（P1~P4 分级待办）+ `CONTEXT.md` §7 |
| 角色/曜彩的具体数值 | `参考素材/角色，骰子参数.xlsx`（唯一数值权威）→ 镜像在 `game/scripts/core/gamedata.gd` |
| Godot 怎么跑、测试期望输出是什么、报错了怎么办 | `GODOT_GUIDE.md` |
| 服务端怎么部署、接口字段是什么、排错 | `server/README.md`（中文使用与部署入口）+ `server/API.md`（冻结契约） |
| 某个文件是干什么的 | 本文件 |

## 根目录文件

| 名称 | 类型 | 说明 |
|---|---|---|
| `AGENTS.md` | 文档 | **任何 AI 编程工具/智能体打开本项目的第一入口**：项目一句话、阅读顺序、硬规则、命令速查、常见任务菜谱、架构速览、当前状态 |
| `CONTEXT.md` | 文档 | 交接主文档：背景、协作约定、环境事实、权威资料清单、代码架构 + 代码索引 + 字段词典、Battle 分步 API、验证命令与期望输出、进度、踩坑记录、未决事项、跨设备交接指引 |
| `DESIGN.md` | 文档 | **规则权威**：冻结规则全文、18 关键词定义、12 角色/11 曜彩骰表、§5 被动框架与合法取值、§9 已定约定、§10 决策日志（关键节点与全部裁决）、§11 进度与分级待办（改规则先改它） |
| `GODOT_GUIDE.md` | 文档 | 本机 Godot 4.7.2 使用手册：三种启动方式、无头验证流程与期望输出、临时探针规范、截图自检、工程约定、API 踩坑、故障排查表 |
| `README.md` | 文档 | 本文件：文件夹每个文件/目录的用途登记 |
| `LICENSE` | 元 | GNU GPL v3 开源许可证（仓库已纳入 git 版本控制，分支以仓库为准） |
| `.gitignore` | 元 | git 忽略规则（Godot 4 标准模板：`.godot/`、`*.exe`、导出产物、`*.tmp` 等）；**未忽略 Excel 锁文件 `~$*.xlsx`**，提交前留意 |
| `参考素材/` | **只读素材** | 全部参考素材的统一存放处：数值权威 xlsx 与原始构思 txt 在其根下，截图按 `原作截图/`、`效果/`、`曜彩骰定义/` 三个子目录分类（明细见下） |

**已不在仓库的文件（旧文档可能还提到）**：
- `示例1.mp4` / `示例2.mp4`（原作参考录屏，曾各 66MB / 156MB）——已移除，抽帧保留在 `_frames/ex1_*.jpg`(8 张)、`ex2_*.jpg`(14 张)；需要再看动态演出请用户重新提供。
- `银河战力党-官方资料汇编.md`（网络抓取的官方资料）——用户明示可能有误、**非权威**（xlsx 优先），且已不在磁盘。
- `参考素材/~$角色，骰子参数.xlsx` 若出现，是 Excel 打开该表时的锁文件（未跟踪）：此时替换 xlsx 会报 WinError 5，也别把它提交进 git。

### 参考素材/（只读，全部参考素材的统一存放处）

| 名称 | 类型 | 说明 |
|---|---|---|
| `参考素材/角色，骰子参数.xlsx` | **数值权威** | sheet1 角色属性（12 角色）、sheet2 骰子属性（11 曜彩骰，B 列面表已录入）。改数值需用户批准后同步 `gamedata.gd` |
| `参考素材/科大战力党-构思.txt` | 规格 | 用户原始构思：Godot 引擎、Crypto 随机、2D+投骰3D、贪心 PVE、中期局域网、后期天气 |
| `参考素材/原作截图/进攻方选骰子.png` | 参考 | 原作战斗界面截图（进攻方选骰态）——整体布局与逐骰效果标注的对照依据 |
| `参考素材/原作截图/进攻方使用曜彩骰时.png` | 参考 | 原作战斗界面截图（曜彩弹窗态）——曜彩六面表弹窗布局的对照依据 |
| `参考素材/原作截图/防御时显示界面.png` | 参考 | 原作战斗界面截图（我方防御时）——第八轮反馈「显示敌方所选骰+总计」的对照依据 |
| `参考素材/原作截图/未选中时显示可能的效果.png` | 参考 | 原作战斗界面截图（未选中骰子时）——第十一轮反馈「逐骰效果标注」的对照依据 |
| `参考素材/原作截图/选中时高亮显示获得效果.png` | 参考 | 原作战斗界面截图（选中骰子高亮）——第十一轮反馈「已选触发效果高亮」的对照依据 |
| `参考素材/效果/` | 参考 | 官方关键词解释截图 page1~4.jpg（官方 15 条）；游戏内关键词共 18 条（另 3 条用户补充，全文见 DESIGN §3） |
| `参考素材/曜彩骰定义/` | 参考 | 11 张曜彩骰面表与使用条件截图，gamedata.gd 面表录入依据。文件名仍用旧曜彩名（只读参考素材，未改），对应新名：理实积淀(蓄力.jpg)、命运签约(命运.jpg)、军训急救(医嘱.jpg)、重复试验(复读.jpg)、网络渗透(奇术师.jpg)、通宵鏖战(战狂.jpg)、东风导弹(魔弹.jpg)、选课盲赌(赌徒.jpg)、顶刊论文(奇迹.jpg)、实验防护(星盾.jpg)、铜砖誓言(誓言.jpg) |

## 子目录

| 名称 | 说明 |
|---|---|
| `参考素材/` | 只读素材统一存放处（根下 xlsx 与构思 txt；子目录：原作截图 5 张 / 效果 4 张 / 曜彩骰定义 11 张），明细见上 |
| `game/` | **Godot 4.7.2 工程**（可执行内容全在这里），结构见下 |
| `server/` | **Ubuntu 玩家数据存储服务**（2026-11-12，独立于游戏客户端；**2026-11-25 起暂缓，保持原样、不删除、不继续投入**）：Python 3 标准库 + SQLite、零第三方依赖；HTTP JSON `/api/v1`，默认只监听 `127.0.0.1:8080`，入口 `python3 -m app`；使用/部署见 `server/README.md`，契约见 `server/API.md`；本机单测/冒烟通过，Ubuntu 部署暂停，结构见下 |
| `_frames/` | 工作scratch：原作录屏的 ffmpeg 抽帧（`ex1_*.jpg` 8 张、`ex2_*.jpg` 14 张——**mp4 本体已移除，这些抽帧是唯一的动态参考**，勿删）；`tests/shot.gd` 每次覆盖生成的布局自检图（shot_selectscene / shot_select / shot_dice_selected / shot_roll / shot_own_selected / shot_yc / shot_glossary / shot_log / shot_summary.png 九张）；另有暂停面板与战绩页目检图 `shot_pause.png`（单机暂停态）/ `shot_pause_wait.png`（联机等待态）/ `shot_summary_win.png`（胜利徽记，2026-12-05）。历史探针截图已清理（2026-10-24） |
| `_xlsx/` | 工作scratch：**仅存 `original-backup.xlsx`（写入 B 列前的原表备份，永久保留，勿删）**；解包产物与解析记录已清理（2026-10-24，日后写 xlsx 需要时再重新解包） |
| `vibe_images/` | 设计参考scratch（ImageGen 原图）：**仅保留 2026-12-05 生成的五张原图**——暂停面板背景/徽记、通用弹窗边框、战绩胜/负徽记、暂停图标（游戏内用的是处理后的 `game/assets/ui/*.png`）；其余概念图与 `vibe_videos/` 已于 2026-12-04 清理 |

## game/ 工程结构

```
game/
  project.godot        工程配置：主场景 scenes/opening.tscn（开场）、全局主题 theme.tres、gl_compatibility 渲染、
                       基准分辨率 1920×1080（canvas_items 拉伸 + aspect=expand，适配不同窗口）
  theme.tres           全局 GUI 主题（默认字号 32；调字号改这里，不要逐控件改）
  .godot/              引擎缓存（import 产物），可删，下次 import/运行自动重建
  assets/              Night-Lab 视觉素材（2026-12-01 合入；运行时路径均为 res://assets/...）
    intro/             110 张 intro_*.jpg（开场原片 24fps，**保留不删**）+ 162 张 loop_*.jpg（骰子循环 24fps）
                       + intro_audio.wav；约 32MB，勿删
    audio/             bgm_select.wav / bgm_battle.wav（选卡/战斗 BGM；当前由 GameStateData.SOUND_ENABLED=false 静音）
    ui/                bg_lab_night.png（选卡/战斗静态背景）+ coin_face_first.png（红底金剑=先手）/
                       coin_face_second.png（蓝底金盾=后手，先手硬币两面贴图，ImageGen 绘制）+
                       pause_panel_bg.png（暂停面板背景，1776×981，八边形切角 alpha）/
                       pause_emblem.png（暂停徽记：两枚凝滞骰子 + 全息暂停符，1128×746，亮度转 alpha）+
                       panel_frame.png（通用弹窗边框 9-patch 贴图，780×446；战绩页/曜彩弹窗/完整战报/效果显示共用）+
                       summary_emblem_win.png / summary_emblem_lose.png（战绩页胜/负徽记，320×320）+
                       icon_pause.png（右上角暂停键图标，128×128）
  scenes/
    opening.tscn       开场（主场景）：110 帧原片 → 白光，4.54s 自动淡黑切 start.tscn；
                       没有开始按钮/透明点击层/开场 BGM，也不加载 162 帧循环；无头保留时间轴
    start.tscn         起始页：霓虹背景 + 左侧 3D 骰盘 + 右侧「单机游戏/好友对决」；
                       骰盘固定 2 顶刊论文 + 2 六面 + 1 八面，进入自动投一次、点击重投
    select.tscn        选卡界面（Night-Lab 重设计）：4 列角色卡 296×234 + 右侧 578px 曜彩/已选信息面板（无「出战确认」标题）；
                       信息栏显示骰池构成与 Excel 原文介绍；少年班显示「攻?」；主按钮琥珀启用态；
                       右侧「联机设置」按钮打开唯一模态浮层（单机隐藏；好友对决进入自动打开，Esc 关闭）
    battle.tscn        战斗界面布局（Night-Lab 皮肤；功能节点/坐标与旧版一致）：敌方信息条顶部 x360 起（名字/HP/曜彩行 → 被动 → 状态，只按内容收紧，不包骰块）/
                       敌方骰块在框外、名字正下方（GridContainer 5 列、第 6 颗换行；96×132 缩小版，带骰下提示、不可点击、
                       骰行下方「总计 N」28px、仅提交后显示，块宽上限 680 不压居中横幅）/
                       横幅+预期效果中上（预期效果居中）/
                       投骰 3D 子视口 RollView 居中透明 / 页面中心选骰合计 SelSum（单圆环，只显示当前选骰方骰子点数：我方蓝/对方红）/
                       选骰提示 DiceTip y664–692 + 骰子候选 DiceRow x±700、y720–870
                       （DieView 3D 骰，选中金边加粗 + 骰下 16px 提示）/ 玩家信息条底部（名字/HP/曜彩行 + 被动 + 状态独立成行）/
                       操作按钮右列（曜彩/重投/确认；确认按已选/需选数启用）/
                       曜彩六面表弹窗 YcPopup（全屏遮罩 + 点外部关闭）/ 终局战绩汇总页 SummaryView（65% 黑色遮罩 + 按内容高度 + 三列表格 + 返回按钮金色）；
                       Night-Lab 视觉层另加 Bg/Ambient/BgDim/Vignette/Skin/Bgm 与左侧 RailEChip/RoundChip/RailPChip、
                       EnemyTag/PlayerTag/Version；RoundLabel 在 RoundChip 内但仍是唯一名 %RoundLabel
    coin_flip.tscn     先手硬币演出层：全屏压暗 + 居中 SubViewport 3D（红面金剑/蓝面金盾 + 展示台/青钢环）；
                       由 battle_ui 在 PVE/单挑开局前实例化，播完自动释放
  scripts/
    core/              纯逻辑层（不依赖 UI，可无头运行）
      die.gd           Die：sides/value/yaocai/face；升级链 d4→d6→d8→d12（升级只改骰型、保留当前点数，用户 2026-11-12 裁决）
      gamedata.gd      12 角色 + 11 曜彩骰面表/使用条件 + 关键词定义 + 骰型显示名 SIDES_TEXT
                       （照 xlsx 录入，勿手改数值；intro 字段为 Excel 介绍原文）
      game_rng.gd      GameRng：仅 Crypto.generate_random_bytes，无种子通道
      battle.gd        Battle：分步回合 API 与结算时序（跃升/骇入先改点再求和、并列随机取；
                       多来源连击按 combo_count 逐段结算；地球「攻击后」在 settle 内攻击结算后生效，不参与本次伤害）；
                       eval_cond/pairs_count/dice_sum/pool_count 为静态纯函数
                       （结算、AI 估值、界面预期效果与逐骰提示共用同一口径）；
                       yaocai_usable/yaocai_reason（可用性与中文原因）；do_reroll 返回实际重投集合
                       （命定曜彩骰强制加入，is_mingding 统一判定）；damage() 钳制 HP≥0 并写 hits 逐笔掉血事件；heal(p,n,idx) 返回实际回血并写 heals。
                       stats 伤害按实际扣血累计（与 hits/飘字/战绩统计同口径）；
                       力场只挡非洞穿主伤害/连击，洞穿破力场且不触发反击；
                       KO 后所有效果停止（逐迭代/逐效果的 winner 守卫；damage/heal 对 HP≤0 目标返回）；
                       restore_snapshot 两阶段校验含玩家行标量字段类型（SNAPSHOT_INT_FIELDS/SNAPSHOT_BOOL_FIELDS，写入复用同表）
      ai.gd            AIController：贪心枚举选骰/重投/曜彩启发式；_trigger_bonus 条件判定直接复用
                       Battle.eval_cond（唯一实现）；精确 k 组合 combinations() 同时供界面逐骰提示穷举
                       （待改进清单见 DESIGN §11）
      driver.gd        Driver：同步编排（无头模拟用）run_round/run_game；攻方 commit 致死后跳过阵亡方防御阶段
      game_state.gd    GameStateData：静态变量 char_id/yc_name（选卡→战斗跨场景，不用 autoload）、lan_prompt、gauntlet_*（单挑中科大进度）
    net/
      lan_protocol.gd  局域网协议常量/校验：VERSION=4（动作含 round；大厅 READY/倒计时；战斗内 SELECTION 实时选骰预览；旧客机握手拒绝）、UDP 42420、昵称 1–16、IPv4/IPv6（去 []，拒绝 %zone）、
                       选角合法性、动作类型、单包 64 KiB 上限
      lan_session.gd   ENetMultiplayerPeer 会话（Node，挂 /root/LanSession，非 autoload；静态 current）：
                       主机/客机握手（客机 20 秒未完成 HELLO_ACK、主机侧 15 秒未收到 HELLO 即断开）、昵称、选角大厅、START、客机战斗场景就绪 BATTLE_READY、动作意图、快照 revision、RESULT、
                       断线判负、会话比分、再来一局；主机 set_bind_ip("*") 双栈；client_lobby_ready
                       防 START 抢在客机选卡页就绪前到达；协议 v5：大厅 READY + 3 秒倒计时，双方准备后主机发 START；战斗内 SELECTION 实时选骰预览、PAUSE 系列双方同步暂停；
                       动作 ACK（带 round）、结束态 RPC 守卫、peer_lost 与大厅断线清理；
                       _rpc_hello 补 _ended/game_active/finished 门槛；_reset_round_state() 收敛开局/重赛的重复状态清空
    ui/
      opening.gd       开场逻辑：INTRO_FMT=assets/intro/ 110 帧原片 24fps + 4.54s 白光；白光峰值自动淡黑切 start.tscn；
                       原片挂轻度调色 shader（降霓虹饱和/提对比/压高光，2026-12-02 用户裁决回退原片）；
                       无 StartBtn/循环/BGM；qa_time 仅 QA；headless 跳过纹理/音轨但保留自动转场
      start_ui.gd       起始页逻辑（Night-Lab 统一）：背景 Bg(bg_lab_night)+BgDim+Atmosphere（不再自绘霓虹竞技场）；
                        左侧 3D 骰盘（2 顶刊论文 6面99 + 2 普通六面 + 1 普通八面；复用 DiceRoll/DieVisuals，
                        TRAY_SPREAD=2.1 放大起始页镜头/摆位（骰子约战斗页大小），进入自动投一次、点击重投）；
                        钢质圆台+青/钢环+玻璃面板；右侧单机（琥珀主操作）/好友对决（青描边）卡片+小方片徽章；
                        两个入口都切同一个 select.tscn；好友对决只置 GameStateData.lan_prompt，由选卡页自动打开唯一联机浮层；
                        起始页不建 LanSession、不维护 LAN UI
      lan_ui.gd         LanUi：选卡页联机浮层的主机地址文案（按 IP.get_local_interfaces() 逐网卡列 IPv4/公网 IPv6，
                         VPN/ULA/链路本地单列；去重/过滤 loopback/APIPA），纯展示无 RPC
      select_ui.gd     选卡逻辑（Night-Lab 重设计）：初始空选、选中角色自动带推荐、上局返回恢复；
                       4 列角色卡（_make_char_card/_add_stat_row）+ 3 列曜彩按钮 + 右侧 578px 面板；
                       四个样式函数按状态键缓存样式集与已套用状态（_style_sets/_style_applied/_style_skip），
                       状态未变不重套主题覆盖（角色切换实测 37ms→6ms）；
                       _start_bg_drift() 让静态底图 28s 呼吸推拉 5%（只缩放 Bg，headless 跳过）；
                       推荐曜彩星标与信息栏（yc_reco）、化学禁曜彩、主按钮 _style_primary、联机按钮 _style_outline；
                       单机入口隐藏联机按钮/状态行，「开始对局」上方「单挑中科大」（按选卡顺序跳过自己，每场满血）；
                       好友对决进入联机模式才显示「联机设置」/准备状态；
                       局域网联机浮层（昵称/IP/作为主机/加入/关闭/断开联机/状态/各网卡地址）与双方选角同步；
                       双方准备后中央 3 秒同步倒计时；左上角「返回」结束会话回 start.tscn；
                       `_ready` 会接管起始页已建立的会话并 enter_lobby；保留当前会话清理/320px 地址滚动
      ambient_bg.gd     战斗动态背景：loop_*.jpg 顶部 515/659 区域，24fps 乒乓，线程预取 ±12 帧；
                       循环纹理挂色彩分级+轻微景深 shader（提对比/降饱和/冷调+5-tap 模糊）让背景退后；headless 跳过
      battle_atmosphere.gd 程序化氛围层（战斗/选卡共用，2026-12-02 视觉方向 A）：blend_add shader 的
                       渐变天幕+漂移光斑+稀疏尘粒，整屏缓慢运动；暗角呼吸作用于同场景 Vignette（无则跳过）；
                       位于 BgDim 之上、Vignette 之下（放在压暗层下加光会被吃掉）；mouse_filter=IGNORE；headless 跳过
      bgm.gd            选卡/战斗 BGM：WAV 全曲 LOOP_FORWARD + play()；headless 跳过播放
      battle_skin.gd    战绩面板显示时覆盖 Night-Lab 深色玻璃 StyleBox（2026-12-02 提亮描边+软阴影的玻璃感）
      button_styles.gd ButtonStyles：战斗页按钮样式与 TEXT_DIS；update_cursor(control, usable)
                       统一可点击控件光标（可用手型/禁用箭头），apply/apply_primary 自动调用；选卡页 Night-Lab 样式已改为 select_ui 内的
                       _style_primary/_style_outline/_apply_card_style/_apply_dice_style；
                       两页都按「按钮+状态」缓存样式集与已套用状态（_applied/_style_sets/_style_applied），
                       状态未变不重套 add_theme_*_override（重复主题覆盖是刷新主要开销）
      battle_ui.gd     战斗界面逻辑（人类=玩家0 异步编排）：中文效果文案映射（FX_NAMES 唯一映射）、命定锁定（不可取消选中、重投必带）、升序排骰、
                       使用曜彩后保留已选骰（命定面由 refresh 补入）、
                       选中即重投（带 1.3s 3D 翻滚短动画）、攻方 commit 致死后跳过阵亡方防御阶段、双方 HP 进度条（#E9517D）、伤害/回血飘字（红字 -N + 蓝字 +N；主伤害/连击/反击/瞬伤/荆棘/中毒/治愈/吸血；单机/LAN 共用，LAN 客机按快照置换 target）、
                       曜彩六面表卡片（3×2）+ 曜彩/战绩面板窄窗自适应 + 开关式 + 不可用原因、攻/防等级角标（随 refresh 更新）、
                       状态栏独立成行（荆棘待结算/力场/不屈/中毒/力量/跃升，长文本不挤 HP 条）、信息栏 20/8px 内边距（_pad_info_bar，防文字贴边/越界；2026-12-02 改半透+亮边+软阴影玻璃感）、
                       逐骰效果标注（少年班不显示；精确组合判定并计入命定强制入选）、
                       选骰提示行（点击选择/取消 + 已选/需选）、预期效果汇总行（居中）、
                       确认按钮按已选/需选数启用并在选满时金色就绪（选骰提示同步变金）、按钮列固定 260px（重投/曜彩长文案双行，防压信息栏）、敌方骰来源标题（敌方所选/敌方上回合）+ 总计、守方上回合骰展示、
                       结算横幅（主伤害/连击段数/共掉血，名义与实际分列）、骰型配色（3D 材质由 DieVisuals 生成）、效果显示接入、
                       候选骰/敌骰 DieView 对象池（_die_views/_enemy_views；_obtain_view/_prune_views 统一创建与清理，
                       _sync_dice_row/_sync_enemy_row 增量刷新）、
                       曜彩骰 3D 演出、终局战绩汇总页（伤害与触发统计，伤害按实际扣血；三列表格对齐、返回按钮金色）、
                       日志「战报｜」前缀、Esc 关闭曜彩/效果显示弹窗；
                       效果显示在确认/重投/使用曜彩/打开曜彩弹窗/进入战绩页时自动关闭（_close_glossary）；
                       LAN 分支：主机 _run_lan_host() 跑权威回合，客机 _run_lan_view() 只恢复快照；
                       快照 meta 的 anim/anim_ids/anim_idx/anim_quick 让两端按同一批 die.id 播放投骰/重投/曜彩，
                       客机 _lan_anim_queue 串行播放并在动画/ACK 前锁输入；
                       主机 commit 分胜负后仍 settle/round_close（与 PVE 一致，战绩回合数正确）；每阶段清结算大字；
                       客机动作只发 use_yaocai/reroll/commit；60 秒真实时间超时；终局会话比分 + 再来一局；
                       客机新回合（meta.kind=start/round_open）清本地选骰高亮
      glossary.gd      效果显示弹窗 GlossaryPanel（原「关键词图鉴」；18 条定义照录 DESIGN §3，
                       可滚动查看全部；打开时高亮并用官方 ScrollContainer.ensure_control_visible()
                       定位到所点效果（底部行贴底完整显示），行可点击；_select 用 _row_lit 只重套高亮变化的行；定义内效果词均为可点击 meta 链接；
                       窄窗口按边距收窄；Esc 关闭；动作按钮与战绩页会主动关闭，避免非模态面板遮挡）
      coin_visuals.gd   先手硬币几何/材质（CoinVisuals 静态类）：红面金剑=先手、蓝面金盾=后手；
                       两面贴图 assets/ui/coin_face_first/second.png（ImageGen 绘制，UV 取内切圆）+ 金色边圈/立体外圈 Bezel +
                       展示台/青钢环；几何/材质/贴图静态缓存；gl_compatibility 下低金属度+贴图自发光保金色
      coin_flip.gd      先手硬币演出（Control + SubViewport 3D）：全屏压暗、淡入/下沉蓄力/2 圈（SINE 缓动）/双回弹/落定缩放与光晕，
                       文字层参照原作「硬币显示」：顶部常驻小标题「投掷硬币」，落定后弹出大字「先手」（金）/「后手」（冰蓝）
                       `result_label` 与深色胶囊副标题「由您先发起攻击 / 由对手先发起攻击」，停留 2s 再淡出；
                       show_face(face)/play(face,auto_hide,speed)/await play_and_wait(...)、landed/closed 信号；
                       battle_ui._play_coin_intro() 在单机/联机主机/联机客机开局前按已抽出的 attacker 播放，仅视觉揭示；
                       联机：主机等客机 BATTLE_READY 后发 coin 快照再开播，客机 _lan_play_coin() 排队播放，
                       两端各按本地视角显示先手/后手（客机视图置换后 attacker 同样换位）
      dice_appear_fx.gd 骰子出现特效（DiceAppearFx 静态类，参照原作「骰子出现」0–7 帧）：金色光雾从骰子后方亮起 →
                       粒子向四周迸散 → 光雾淡出、骰子本体淡入；单颗 0.62s、同行按 0.04s 依次触发（整行约 0.78s）；
                       **只在开局骰子首次出现时播一次**（battle_ui._open_round_ui() 一次性开关，双方骰行各一行；
                       首回合按 row_duration() 动态等待特效播完再掷骰），之后掷骰/重投/曜彩不再播；
                       联机：主机 round_open 快照带 appear_fx，客机经 _lan_queue_appear_fx()/_lan_play_appear_fx()
                       排队播同一套特效（两端画面顺序一致）；play_row() 返回是否真的排了特效（无头不播也不等）；
                       贴图/材质静态缓存；
                       隐藏视图跳过、按 get_index() 左→右排序、tree_exiting 复位 SubViewportContainer.modulate.a
      dice_roll.gd     投骰 3D 演出（SubViewport 透明背景，普通投骰约 2.3s、重投 quick 约 1.3s；真骰型 d4 正四面体/
                       d6 立方/d8 正八面体/d12 正十二面体，d6/曜彩用官方 BoxMesh、其余精确正多面体；每个面挂贴面 Label3D，
                       翻滚后停在所掷点数面；骰体明显放大，镜头按骰数推近；roll(dice_a, dice_b, quick, spread, params)，
                       spread 可选放大镜头/摆位，起始页 TRAY_SPREAD=2.1（骰子约战斗页大小），战斗默认 1.0；
                       params=每颗骰 6 个整数的翻滚参数，留空则本机 Crypto 随机（单机/起始页）；联机由主机
                       DiceRoll.random_params()（专用 Crypto）生成并随快照 anim_params 下发，客机 DiceRoll.valid_params()
                       校验后照参数播放——两端轨迹一致且与单机同为每次随机；类名 DiceRoll；
                       演出计时用本节点 `_process` 累计 elapsed（不用 SceneTreeTimer/await，节点释放即停、无协程恢复错误）；
                       重入令牌 `_wait_token` 防旧协程重复 finished；
                       翻滚 tween 绑骰子节点（mi.create_tween()），下一次 roll 释放旧骰时随之 kill；
                       面数据/网格/材质/刻字/灯光复用 DieVisuals 静态缓存，本文件只做演出编排；
                       曜彩骰为蓝紫立方并刻实际面点数，普通骰与曜彩共用同一 roll() 接口）
      die_visuals.gd    3D 骰几何/材质/刻字/停骰姿态 + 共用灯光/环境光（DieVisuals 静态类，按骰型静态缓存；
                        骰体全不透明、数字贴面、d4 逐面预旋转刻字；make_die_instance() 统一装配网格+逐面刻字，
                        dice_roll 演出与静态选骰共用同一套骰体与照明；d8 主色 #FDB26B，display_bounds() 供静态视图适配相机；
                        基础材质开菲涅尔边缘光（rim 0.35/tint 0.5，2026-12-02）让骰子轮廓从深色背景里立出来，不改变不透明；
                        _display_tilt_for() 按骰型选静姿倾角：d4 -28°、d6 -14°、d8 -8°、d12 -18°）
      die_view.gd       DieView：单个骰子的静态 3D 视图（上部无边框 Button 内嵌 SubViewportContainer + 小 SubViewport：
                       own_world_3d / transparent_bg / UPDATE_ONCE；下部效果提示 RichTextLabel；
                       只在骰面/选中/锁定变化时重渲染（选中经材质切换补帧，set_selected 不再额外 arm_render）；
                       选中金（壳层 1.10，略加粗）/命定粉（1.06）不透明反壳描边（CULL_FRONT，无 additive 发光），
                       静态视图结果面正对镜头、按骰型绕屏幕水平轴上仰（d4 -28°/d6 -14°/d8 -8°/d12 -18°，正交镜头基础 size 2.0，露出底面/侧面），
                       按投影包围盒（含 1.10 选中壳）居中并按骰型自动放大 size（d8 约 2.5），悬停轻微放大；普通 cell 128×150、敌方 cell 96×132）
  tests/
    sim.gd             792 局 AI vs AI 回归监控模拟（12 角色有序两两 ×6 局，每角色 132 局；随机曜彩；
                       数值对齐官方版，仅监控不调参）
    keywords.gd        关键词级断言测试：无 RNG 摆定骰面直接断言结算数值，36 组场景 1207 项断言；
                       **改核心结算逻辑必跑**，期望 KEYWORDS pass=1207 fail=0
    ai.gd              AI 角色策略回归（55 项）：物理精确两段/满血+5、化学偶数/满级、地球双 6、
                       数学全4/6+保底、少年班单颗洞穿+连击、核科学防御对子、其余通用评分；
                       期望值重投（信息/核科学低于期望，物理/工程/生命/网安/AI/管理更激进，
                       化学只重投奇数、数学保留6+）、12 院防御与曜彩使用；
                       **改 AI/参考策略必跑**，期望 AI OK pass=55 fail=0
    ui_play.gd         无头假人全流程（含重投、曜彩使用路径），期望 UI PLAY DONE（约 5–10s；测试内
                       time_scale=10 加速演出；超时退出码 1）
    ui_driver.gd       ui_play/ui_stress/shot 共用的假人操作：曜彩 → 进攻期重投 → 选满/选一颗确认
    lan_state.gd       LAN 快照/协议/会话单测（188 项）：snapshot/restore 往返、Die 引用、客机视图置换、顶层 players/dice/stats 容器类型、hits/heals 事件 seq·封顶·置换与非法目标/数值守卫、
                       玩家行标量字段类型守卫（hp/布尔标记/重投次数非法不污染）与 strength/face_counts/stats 嵌套字段守卫、顶层 _settled/_closed 布尔守卫、
                       骰行 id/sides/face/value、dice_ids/sel_ids 元素、ctx flags（combo_count/leech/pierce/未知键）/values/sel_ids/atk_value 深层类型守卫、终局迟到 RPC 守卫、
                       动作结构校验（seq/type/phase/round/die_ids）、结果/大厅/START 版本与布尔字段类型错误安全降级、
                       非法版本/同玩家与跨玩家重复骰 id/重复选骰/选择对方骰/非法角色/骰面合法但玩家/ctx/attacker/winner 非法时不污染现有 Die、昵称/IP/选角/64 KiB 校验、断线计分、
                       同帧重建固定节点名、连接失败前清角色、终局后断开不计分、大厅主机掉线不判胜负、无客机不可开始、重赛清空旧选角并保留比分、客机连接/主机握手看门狗状态机
    gauntlet.gd        单挑中科大回归：状态机/入口/对手顺序/每场满血/推荐曜彩/首回合 round 与 appear_fx/下一场重播/失效降级
    exhibition.gd      通关彩蛋回归：随机双学院合法且不重复、双方 AI（无人类阶段）、蓝/红方预览与文案、
                       红方先提交/蓝方后提交边角、完整一局、战绩页「AI 自动对战」标题与「再来一场」
    pause.gd           战斗暂停回归：左侧无 01/02、右上暂停键、1/4 屏暂停面板、单机冻结/恢复、
                       联机等待对方继续的按钮状态、暂停期间对局不推进
    coin.gd            先手硬币组件回归（无头）：红/蓝面姿态相差 180°、play_and_wait 落面、自动隐藏、busy 复位、
                       抛掷中 skip 立即收层/只发一次 closed
    ui_start.gd        开场+起始页冒烟：opening 播完自动切 Start（无 StartBtn）；骰盘 2 顶刊+2 六面+1 八面、
                       顶刊六面均 99、进入自动投/点击重投；好友对决切选卡并自动打开联机浮层，单机入口进同一页；
                       期望 UI START OK
    gauntlet.gd        单挑中科大回归：非法角色/曜彩/空对手、脏顺序过滤、无曜彩化学、状态机推进/重开/通关/失败；
                       选卡页入口可见/未选角禁用；高难挑战说明随单机/联机显隐；对手顺序等于选卡顺序且跳过自己；左上标签三行不换行；
                       首场双方满血、AI 推荐曜彩；首场胜利战绩页「下一场」并真实推进到第二个对手（首回合 `battle.round==1`、`_appear_fx_done` 置位，第二场新场景重新开回合/重新置位）；
                       每场战绩页显示当前已击败 N 个敌人；通关后出现「AI自动对战」按钮（未通关/失败隐藏）；
                       状态失效时战绩页降级为只可返回；期望 GAUNTLET OK
    ui_lan_anim.gd     客机快照动画回归：假客机会话 + 主机 Battle 快照，验证 anim 队列、骰行隐藏、
                       人类阶段等待 ACK 时播放重投、缺失 id 恢复、终局先播完排队动画、
                       客机伤害/回血飘字的 target 置换（本地红字在玩家血条上、敌方蓝字在敌方血条上）；期望 UI LAN ANIM OK
    ui_smoke.gd        场景实例化冒烟（30 帧）+ 首回合防御方占位 1（普通/曜彩占位与投出恢复）+ 伤害红字 `-N`/回血蓝字 `+N`（颜色、文字、居中在对应血条上方）+ 效果显示/推荐曜彩/HP 条/窄窗弹窗/效果名中文映射/预期效果连击×N/命定锁定/
                       DiceRow 结构（点选切换/池化 id/逐骰提示精确性/敌方 96×132/敌方标题（含上回合）与总计/选骰提示/
                       确认按钮启用条件/状态栏独立行/战绩遮罩/布局 offset）/各骰型面数与刻字、BoxMesh/精确多面体网格、骰体与描边不透明、
                       数字贴面/停姿/d4 刻字竖直/静态正视姿态（结果面朝镜头 + 按骰型上仰 d4 -28°/d6 -14°/d8 -8°/d12 -18°）/
                       中心选骰合计（蓝/红切换、数值/标题/显隐、两态隐藏）/压暗 alpha 断言/使用曜彩后保留选骰/进入战绩页关闭效果显示，
                       期望 UI SMOKE OK
    soak.gd            无头浸泡：2000 局随机角色/曜彩 + AI/随机策略，检查 HP/winner/回合/骰数/sel/rerolls/stats/log 不变量；
                       区分击倒与 80 回合 HP 判定；期望 SOAK OK games=2000 fails=0（约 3-5s）
    fuzz_actions.gd    随机动作 fuzz：valid 模式按合法状态机推进（2 万步，期望 FUZZ OK）；invalid 模式专测越界/错阶段/对方骰/
                       重复提交/重复投掷/提交后重投与曜彩（自包含确定性用例），最后一行 FUZZ INVALID step/case 即定位
    test_lcg.gd        soak/fuzz 共用的确定性动作选择 LCG（只决定测试动作；游戏掷骰仍走 GameRng/Crypto）
    ui_stress.gd       UI 压力：完整 UI 对局 + select↔battle 往返 + 孤儿节点/Timer/Tween 泄漏检查；
                       full 模式需开窗（默认 10 局 + 50 次往返，time_scale=60，约 30–40s；深度压力可传
                       --games=30 --cycles=100），lifecycle 模式可无头只跑往返
    shot.gd            布局截图自检（开窗运行，输出 _frames/shot_*.png 九张：选卡/战斗/选中态/投骰瞬间/我方所选块/曜彩弹窗/效果显示/完整战报/战绩页；
                       会等到人类首个可操作阶段（进攻或防御）直接截选中态；若人类首次操作前已分胜负则换一局；
                       投骰瞬间由真实 _animate_roll 演出中抓帧；战绩页由脚本自动打完真实对局后截图）
  *.gd.uid             Godot 自动生成的脚本 UID 文件，勿手改、勿删（新建脚本会自动生成，删脚本要连 .uid 一起删）
```

## server/ 服务结构

```
server/                Ubuntu 玩家数据存储服务（2026-11-12 交付，2026-11-14 复核；**2026-11-25 起暂缓，保持原样**；独立于游戏客户端，零第三方依赖）
  README.md            中文使用与部署入口：本机测试、Ubuntu 24.04 安装/systemd、配置、备份恢复、排错、验收清单
  API.md               冻结 HTTP 契约：/api/v1 字段、错误码、限流、数据口径（改接口先改它）
  app/                 服务代码：配置（命令行 > 环境变量 > 默认）、鉴权（token 哈希）、SQLite 存储层、输入校验、HTTP 路由/限流、错误与日志
  tests/               unittest 单元测试：存储/幂等/级联删除/并发 + 输入校验 + HTTP API/配置 + 部署脚本（131 项，2 项 POSIX-only 跳过）
  deploy/              Ubuntu 部署：systemd unit/timer、环境变量样例、backup.py/restore.py、install-ubuntu.sh
  tools/smoke.py       跨平台 HTTP 冒烟：自起临时服务与临时库，走注册/查询/上报/去重/批量/改名/删除
```

- 入口 `python3 -m app`（HTTP 层 `app/main.py`）；本机复核（2026-11-14）：`python -m unittest discover -s tests -v` 131 项 OK（2 项 POSIX-only 跳过）、`python tools/smoke.py` 输出 `SMOKE OK`、`python -m compileall app tests tools` 退出码 0。文档 `server/README.md` 含审查者路径/设计取舍/数据模型/术语/FAQ，契约见 `server/API.md`。
- 运行时生成的 `data/`、`*.sqlite3` 与 `__pycache__/` 为本地产物，不要提交版本库。
- 默认只监听 `127.0.0.1:8080`；公网入口/排行榜/数据保留期待用户裁决，Godot 客户端尚未接入；Ubuntu 24.04 的 systemd/备份/恢复待 VM 验收（见 `server/README.md` §11）。

## 提交前检查（代码提交用）

- [ ] 无头链全绿：`keywords.gd`（`pass=1207 fail=0`）、`sim.gd`（12 行）、`ui_play.gd`（`DONE`）、`ui_smoke.gd`（`OK`）、`ui_start.gd`（`OK`）、`gauntlet.gd`（`GAUNTLET OK`）、`exhibition.gd`（`EXHIBITION OK`）、`pause.gd`（`PAUSE OK`）、`lan_state.gd`（`checks=188 fails=0`）、`ui_lan_anim.gd`（`OK`）、`soak.gd`（`SOAK OK`）、`fuzz_actions.gd`（`FUZZ OK`）；开窗 `ui_stress.gd`（`UI STRESS OK`）；新增 `class_name` 先跑 `--import`。
- [ ] 改布局/字号/演出：跑 `shot.gd` 八图并 Read 核对；视觉最终由用户开窗确认。
- [ ] 规则/时序改动：`DESIGN.md` §9/§10/§11 同步；数值改动已获用户批准，并同步 xlsx 与 `gamedata.gd`。
- [ ] 文档计数同步：`CONTEXT.md` §7、`DESIGN.md` §11、`AGENTS.md`、本文件、`GODOT_GUIDE.md`。
- [ ] 无临时文件：`game/tests/probe_*.gd`（含 `.gd.uid`）、`_frames/probe_*.png`、xlsx 解包产物；`_xlsx/original-backup.xlsx` 与 `_frames/ex*_*.jpg` 保留。
- [ ] 服务端：`cd server` → `python -m unittest discover -s tests -v`（131 项 OK、2 项跳过）→ `python tools/smoke.py`（`SMOKE OK`）→ `python -m compileall app tests tools`；改接口先改 `server/API.md`；不提交 `server/data/`、`*.sqlite3`、`__pycache__/`。
- [ ] 不带 `~$*.xlsx`（Excel 锁文件）；未改只读 `参考素材/`；未提交 `.godot/`、导出产物。
- [ ] git commit/push 由用户执行；AI 不执行 git 操作、不跟踪仓库状态。

## 维护约定

- 参考素材（截图/xlsx/构思.txt，以及曾在的 mp4）只读；AI 产物进 `game/` 与文档。
- scratch 目录 `_frames/`、`_xlsx/` 已清理至最小（2026-10-24）：`_xlsx/original-backup.xlsx` 永久保留勿删、`_frames/ex*_*.jpg` 是唯一动态参考勿删；日后产生的临时产物（探针截图、解包文件等）用完即删，删除前跟用户说一声。
- 参考素材新增/改名时，在「参考素材/」明细表登记或更新一行；根目录新增文档/目录时，在本表登记一行；`game/` 新增脚本/场景/测试时，在上面的工程结构里补一行；临时探针脚本（`game/tests/probe_*.gd`）用完即删，不登记。
- **改完东西要同步哪些文档**：数值 → `DESIGN.md` §4/§6 + `gamedata.gd`；规则/时序 → `DESIGN.md` §1/§3/§9 + §10 记一条决策；断言数或 sim 胜率变化 → `CONTEXT.md` §7 + `DESIGN.md` §11 + `AGENTS.md` + 本文件 + `GODOT_GUIDE.md`（五处都写了数字）；新增文件 → 本表登记。
- 文档冲突时以 `DESIGN.md` 为规则权威、`参考素材/角色，骰子参数.xlsx` 为数值权威；其余以更新时间新者为准。
- 本仓库已用 git 跟踪（分支以仓库当前状态为准）：`.gitignore` 忽略 `.godot/`、`*.exe` 等引擎/导出产物；git 提交与仓库状态由用户全权负责，AI 不擅自提交、不跟踪 git 状态。
