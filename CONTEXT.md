# 科大战力党 — 上下文交接文档（CONTEXT.md）

> 用途：切换模型 / 软件 / 设备时的唯一接手入口。读完本文件 + `DESIGN.md` 即可继续工作。
> **最后更新：2026-12-06（第三轮代码稳定性/联机加固 + 小性能优化：结算屏障/快照语义校验/暂停与终局收口/客机坏快照断线/骰子悬停与 HP 文本缓存；PVE / 单挑中科大 / 联机 1v1 流程与视觉一致性复查：LAN 对手预览补金边；快照顶层容器加固 + AI 点亮轻量刷新 + DiceRoll 按需随机源；PVE AI 选骰演出：逐颗点亮 → 重投/确认；快照深层类型加固 + 联机意图校验 + 投骰视口空闲停更；联机开局鲁棒性/网络 meta 加固 + 可维护性收口；联机画面与 PVE 对齐：硬币接入联机、横幅统一、翻滚参数随快照下发；先手硬币 3D 演出 + 贴图/抛掷动画/结果展示/资源缓存；战报伤害句式收口；选骰提示缓存 + 逐骰求值复用；按钮手型光标随可用性同步；性能/稳定性收口：refresh 文本缓存 + Esc 层级修复；双方曜彩名点击查看只读介绍页；战报增强：伤害/治疗/效果逐条中文记录 + 完整战报面板；全屏 HUD 等比缩放 + 角色卡加高；单挑中科大提示入按钮；联机准备门槛复核 + 选卡名字去粗；第二轮收口：联机终局迟到 RPC 守卫 + 提示复用；验收复查：DiceRoll 节点释放协程修复 + 投骰看门狗真实时间 + 快照嵌套字段校验 + ui_smoke 竞态修复；样式/主题覆盖提效 + 快照标量校验 + 联机收尾 + 选卡右栏「已选」单列/纯白名字 + 长院系名/角标修复 + 状态加固 + 属性名/少年班攻击条 + 美术可读性精修；九图截图（含投骰瞬间 shot_roll）；提交选骰后中心合计停留 0.5s；AI 所有动作等待 ×2+0.5s（初版）；AI 展示等待二次略降 + PvP 结算停顿与 PvE 对齐；单挑战绩击败数 + 通关彩蛋「AI自动对战」+ tests/exhibition.gd；确认选骰后中心合计收起停顿统一 0.1s；左侧轨道牌去 01/02 + 战斗暂停（单机冻结/联机双方同步）+ tests/pause.gd；无规则/数值改动）**
>
> 2026-11-27 复查轮（无规则/数值改动）：修复受伤被动瞬伤漏记战绩、骇入跨回合残留、投骰计时器生命周期三处问题；统一效果名映射 `FX_NAMES`、主伤害/连击公式 `_damage_after_defense()`、选骰确认 `_selection_ready()`、敌方已选过滤 `_enemy_selected()`，复用 `_face_basis()` 并删除死函数 `display_label_basis()`；keywords 增至 1207。同日收尾把曜彩可用性判定收敛为 `yaocai_reason()` 单一来源、面号上限改取曜彩面表长度；选中骰高光用 `DieVisuals.selected_material_for()` 材质变体（未选中骰不受影响）；骰下提示取消面数标注、只列可能效果（浅色=可能，金色=确定会生效：对子选中即金、全偶数/全相同/全为某值须选满才金；网安/工程不标注，地球只标全 6 的力量×100%+治愈），`_active_fx()` 供预期效果行、`_die_lit_fx()` 逐骰判定归属。提示逻辑去重：`_sel_ready()`（就绪判断唯一实现）、`_hint_passives()`（提示被动三重过滤唯一）、`_yaocai_face_fx()`（曜彩面效果取表唯一）、`_fx_hint_ok()`（不屈一次性过滤）；开局黑块修复：敌方信息条首帧先判布局（`enemy_passive.size.x >= INFO_LAYOUT_MIN_W`）才按内容收紧，否则用 `ENEMY_BAR_EMPTY_MIN`（同 `_show_summary` 的 `fit_content` 首帧坑）。第四轮复查：判据常量化、`_fx_ctx()` 注释更新、`ui_smoke` 假玩家断言块恢复真实状态，验证链全绿、无新增 bug；第五轮冗余合并：金色常量收敛到 `GlossaryPanel.GOLD`（`kw_bbcode` 默认色与 `HINT_FX_LIT` 共用）、`ui_smoke._fake_player()`、`shot._fast_forward()`；同日经用户批准，效果显示滚动改用官方 `ScrollContainer.ensure_control_visible()`（去掉手写 `scroll_vertical`，末行贴底完整显示，`ui_smoke` 断言末行完全可见）；第六轮复查：修状态栏力量标注只看第一层（永久力量+临时力量混合漏标），`_sync_dice_row` 预计算 `_hint_passives` 复用、`set_selected` 去掉重复 `arm_render`，无规则/数值改动；第七轮独立审计：修使用曜彩清空已选骰、效果显示盖住战绩页两个交互问题，补回「力量」定义末句，并对 pool 缺键/命定截断/round_le 阶段/sum_ge 加成做数据健壮性处理（当前数据无行为变化）。此前同日的骰顶裁切修复/八面骰配色、静姿倾角与中心选骰合计见 §5.3/§7。
>
> **最近节点**
> - 2026-12-05 第三轮代码稳定性/联机加固 + 小性能优化（无规则/数值改动）：①**核心**：`Battle` 新增 `_settled/_closed` 结算屏障，迟到 `commit/roll/yaocai/reroll` 一律拒绝；镜像快照同时换边 `atk_value/def_value/_ctx_a/_ctx_d`；`restore_snapshot()` 补未知 sel id、非骰池普通骰、未投掷曜彩 value、HP/`yc_uses`/seq 等语义校验；运行期 `hits/heals` 也按 200 条封顶，snapshot 事件深拷贝。核科学防御按 phase 读被动，Driver 重投被拒即跳出，`GameRng` 用拒绝采样消除取模偏差。②**联机**：`send_result` 发送端补 winner/reason 校验并先置终局标记再清暂停；重复 HELLO/ACK 忽略；客机连续坏快照 `abort_local_sync()` 按断线收局；`anim_ids` 元素类型守卫。③**战斗页**：客机提交合计不再被新阶段快照清掉；终局不补放暂停快照；暂停继续 ready 失败回滚；ACK 计时恢复重启；`coin_flip.skip()` 协程可恢复；选卡背景 pivot 改为按尺寸动态；骰子悬停文本缓存与 HP/回合文本缓存（HP 子步骤约 4.4–5.6→2.1µs）。全链 + soak 2000 局 0 失败（67930 项）+ fuzz 20007/3008 + ui_stress 142 项 0 泄漏 + shot 九图；双进程真实 ENet 探针通过握手/开局/暂停/动作拒绝/双方继续/暂停与 RESULT 顺序（已删）。详见 DESIGN §10 同日条。
> - 2026-12-05 左侧轨道牌去编号 + 战斗暂停（单机冻结 / 联机双方同步；无规则/数值改动）：删除 `RailENum/RailPNum` 的「01/02」，只保留「敌方/我方」。战斗页右上角新增小「暂停」键；单机点击用 `Engine.time_scale=0` 冻结协程/Tween/60 秒超时/投骰看门狗，弹出 1/4 屏中央「游戏暂停」面板（返回选卡/继续游戏）。联机协议 v5 新增 `PAUSE/PAUSE_READY/PAUSE_STATE`：任意一方点击双方同步暂停，双方都点继续才恢复；先点方显示等待文案、继续按钮禁用；返回选卡结束本次联机。`tests/pause.gd` 覆盖面板/冻结/等待状态，`lan_state` 174 项含暂停门槛；临时双进程 ENet 探针验证请求→双方继续→恢复（已删）。顺手修复无头 `_play_coin_intro` 未置 `_coin_done` 导致联机主机测试环境骰行一直隐藏，并给暂停期间的确认/重投/曜彩/选骰/拖拽/战报/关键词弹窗/对手预览加早退。详见 DESIGN §10 同日条。
> - 2026-12-05 确认选骰后中心合计收起停顿统一 0.1s（纯 UI 时序，无规则/数值改动）：新增 `COMMIT_SUM_HIDE_PAUSE=0.1`，AI 提交改为中心合计 1.20s + 收起后 0.10s（总 1.30s，原 2.00s），玩家/LAN 主机本地与远端提交为 0.5s + 0.10s；PVE/单挑/联机/AI 自动对战共用同一常量，客机对手提交由下一份主机阶段快照衔接。验证：ui_smoke、ui_play winner=1 round=4、GAUNTLET OK、EXHIBITION OK、ui_lan_anim frames=2。详见 DESIGN §10 同日条。
> - 2026-12-05 单挑战绩击败数 + 通关彩蛋「AI自动对战」（无规则/数值改动）：单挑每场战绩页在统计表前显示「当前已击败 N 个敌人（共 M 个学院）」，通关显示「已击败全部 M 个学院敌人」。通关后出现「AI自动对战」主按钮：`GameStateData.exhibition_active` 置位后切战斗页，`_setup_exhibition_battle()` 用 Crypto 随机抽两个不同学院（各带 `yc_reco`），`_phase_ui()` 对 idx=0/1 都走 `_ai_phase()`；AI 预览 `_ai_preview_idx` 支持蓝/红两方逐颗金边与中心合计，`_en_committed` 以 `players[1].sel` 为准避免蓝方后手清掉红方已选。模式标签/信息条/左侧轨道牌/所选块/中心标题/横幅/战报/战绩表统一「蓝方/红方」，硬币结果改「蓝方先手/红方先手」、副标题改「由蓝方/红方先发起攻击」；结束后「再来一场」重抽、「返回选卡」退出。顺带补齐单机战绩页「返回选卡」切场景并支持失败重试（失败提示错误码、可再点）。新增 `tests/exhibition.gd`，gauntlet 增击败数/按钮断言。验证：keywords 1207、AI 55、sim 12 行、ui_play winner=1 round=6、ui_smoke、ui_start rolls=2、GAUNTLET OK、EXHIBITION OK（红先蓝后边角 true）、COIN OK、lan_state 167、ui_lan_anim frames=2、soak 68098 项（972/1028）、fuzz 483129/3008、ui_stress 142 项 0 泄漏、shot 九图。详见 DESIGN §10 同日条。
> - 2026-12-05 AI 展示等待二次略降 + PvP 结算停顿与 PvE 对齐（纯 UI 时序，无规则/数值改动）：AI 逐颗选骰 0.70→0.60s、重投前 0.90→0.75s、确认前 1.20→1.00s、曜彩后 0.80→0.65s；AI 提交总停顿 2.30→2.00s（中心合计 1.50→1.20s + 收起后 0.80s）。PvP 主机本地/远端提交删掉额外 0.4s，只保留与 PvE 人类相同的 0.5s 中心合计停留；伤害结算 `_wait(2.0)` PvE/PvP 一致；3D 投骰/重投/曜彩动画时长未改。全链/soak/fuzz/ui_stress/shot 全绿。详见 DESIGN §10 同日条。
> - 2026-12-05 AI 所有动作后展示等待 ×2+0.5s（初版，后按同日二次反馈略降）：AI 逐颗选骰 0.70s、重投前 0.90s、确认前 1.20s、曜彩后 0.80s；AI 提交总停顿 2.30s（中心合计 1.50s + 收起后 0.80s）。玩家/LAN 的提交中心合计仍为 0.5s。该轮数值已由上方二次略降条取代（0.60/0.75/1.00/0.65/2.00）。详见 DESIGN §10 同日条。
> - 2026-12-05 提交选骰后中心合计额外停留 0.5s（纯 UI 时序改动，无规则/数值改动）：新增 `SUM_COMMIT_HOLD=0.5` 与 `_hold_committed_sum(view_idx)`。PVE/单挑人类由 `_human_phase()` 退出时停留；PVE AI 当时拆为 0.5+0.4（后按同日二次反馈改为 1.20+0.80）；LAN 主机看到客机提交在 `_lan_apply_remote_action()` 内停留，客机对手提交由 `_apply_net_snapshot()` 的 `kind=commit` 启动带令牌 `_client_sum_hold()`（下一份快照/终局作废旧计时）；PvP 额外 0.4s 已删除，与 PvE 人类同为 0.5s。`ui_smoke`/`ui_lan_anim` 新增断言，真实战斗探针确认人类提交后合计立即可见并按时收起。全链/soak/fuzz/ui_stress/shot 全绿。详见 DESIGN §10 同日条。
> - 2026-12-05 自动回归补强（无规则/数值改动）：`tests/gauntlet.gd` 在真实单挑战斗中新增「首回合 `battle.round==1`、`_appear_fx_done` 置位、`_coin_active==false`」与第二场新场景重新开回合/重新置位出现特效的断言，把此前仅由临时探针确认的流程固化；`tests/shot.gd` 新增第九张 `shot_roll.png`，在真实 `_animate_roll(pick, 0)` 演出中不 await、等 24 帧抓翻滚中间帧，再等 RollView 收层继续后续截图。全链验证：gauntlet/coin/lan_state 167/ui_lan_anim/keywords 1207/AI 55/sim 12 行/ui_play winner=1 round=4/ui_smoke/ui_start rolls=2/soak 68148 项（970/1030）/fuzz 483015+3008/ui_stress 142 项 0 泄漏/shot 九图。详见 DESIGN §10 同日条。
> - 2026-12-05 PVE / 单挑中科大 / 联机 1v1 流程与视觉一致性复查（无规则/数值改动）：PVE 与单挑共用 `_run()→_play_coin_intro()→_round_ui()→_show_summary()`，单挑只在 `_setup_gauntlet_battle()`、模式标签、战绩页分支；硬币/骰子出现/3D 投骰/重投/曜彩/AI 金边/飘字/结算大字/战报/背景/BGM/Stage 全部同源。联机主机复用 `_open_round_ui/_settle_round_ui/_phase_banner`，客机按快照播放同一套动画。**修复唯一新差异**：LAN 对手 `SELECTION` 预览此前只更新合计、不点亮金边；现 `_sync_enemy_row()` 选中态走 `_enemy_preview_selected()`（AI 预览或 `_enemy_live_ids`），`_on_lan_selection_preview()` 走共享 `_refresh_enemy_preview()`，LAN 双方都能看到对手正在选的骰子金边，提交后清空。保留差异：真人对手无 AI 节奏、60 秒超时、准备/倒计时、会话比分/昵称、再来一局回选卡；PVP 提交后中心合计停留 0.5s 与 PVE 一致（原 0.9s 已按同日二次反馈取消）。验证：keywords 1207、AI OK 55、sim 12 行、ui_play winner=1 round=5、ui_smoke、ui_lan_anim（新增 LAN 预览金边/清空熄灭断言）、ui_start rolls=2、GAUNTLET OK、COIN OK、lan_state checks=167、soak 68146 项（1036/964）、fuzz 482660/3008、ui_stress 142 项 0 泄漏、shot 八图。详见 DESIGN §10 同日条。
> - 2026-12-05 快照顶层容器加固 + AI 点亮轻量刷新 + DiceRoll 按需随机源（无规则/数值改动）：①逐字段污染探针（已删）复现 `Battle.restore_snapshot()` 顶层 `players/dice/stats` 的 typed 赋值在 Dictionary/字符串/整数上抛 `Trying to assign value...`，绕过原子拒绝（battle.gd:238）；现先用 `Variant` 接收并校验 `TYPE_ARRAY` 再赋 typed 变量，探针修复后 `restore_bad=false players=2`、0 脚本错误。②`_restore_ctx()` 自查 flags/sel_ids/values 容器类型与 sel id/atk_value/bonus/face_points 整数类型；`battle_ui._prepare_lan_battle()` 读 START 的 char_ids/yc_names 前先验 Array。③AI 逐颗点亮与 LAN 对手 SELECTION 预览共用 `_refresh_enemy_preview()`（只 `_sync_enemy_row()` + `_update_sel_sum()`），不再每颗整页 refresh（探针实测 143→39µs，约 -73%）；空选择先清 `_ai_preview_dice`。④`DiceRoll.roll()` 的 `GameRng` 按需创建，带 `anim_params` 的联机演出不再分配 Crypto。`lan_state` 164→167（新增非数组玩家表/骰表/战绩表 3 项）；污染探针 49 用例 accepted=0/polluted=0。验证：keywords 1207、AI OK 55、sim 12 行、ui_play winner=1 round=3、ui_smoke、ui_start rolls=2、GAUNTLET OK、COIN OK、lan_state checks=167、ui_lan_anim frames=2、soak 68072 项（993/1007）、fuzz 482826/3008、ui_stress 142 项 0 泄漏、shot 八图。详见 DESIGN §10 同日条。
> - 2026-12-05 PVE AI 选骰演出：逐颗点亮 → 重投/确认（纯表现层，无规则/数值改动）：`battle_ui._ai_phase()` 在每次 `ai.choose_reroll()` 后先按敌方骰行顺序（点数升序）逐颗点亮金边（`AI_PICK_STEP=0.10s`/颗），停留 `AI_REROLL_HOLD=0.20s` 再 `do_reroll()` 并播重投动画；最终 `ai.choose_selection()` 同样逐颗点亮、停留 `AI_CONFIRM_HOLD=0.35s` 后提交；曜彩骰落定后停 `AI_AFTER_YAOCAI_PAUSE=0.15s`。新增纯 UI 预览 `_ai_preview_dice`（Die 引用，不写入 `sel`/不入快照），`_sync_enemy_row()` 套与人类相同的金边，`_enemy_sum_now()` 让中心红色「敌方骰子点数」随点亮实时累加，提交前 `_clear_ai_preview()` 保证「敌方所选」块不残留金边；`_ai_reveal_order()` 按骰行显示顺序揭示，场景释放/终局/`_lan_force_end` 立即清预览并退出；全部走 `_wait()`（受 `time_scale` 影响）。只影响 PVE 显示，AI 决策/结算/快照/LAN 均未改。**2026-12-05 用户两次反馈间隔太短，节奏已调慢为「每颗 0.10s、选骰→重投 0.20s、选骰→确认 0.35s、曜彩后 0.15s」**。验证：keywords 1207、AI OK 55、sim 12 行、ui_play winner=1 round=5、ui_smoke（新增预览金边/中心合计/清空断言）、ui_start rolls=2、GAUNTLET OK、COIN OK、lan_state checks=164、ui_lan_anim frames=2、soak 67838 项（1000/1000）、fuzz 482915/3008、ui_stress 142 项 0 泄漏、shot 八图；开窗探针（已删）确认金边逐颗出现、中心红色合计同步、敌方所选块可读。详见 DESIGN §10 同日条。
> - 2026-12-05 快照深层类型加固 + 联机意图校验 + 投骰视口空闲停更（无规则/数值改动）：①随机污染探针（已删）复现 `Battle.restore_snapshot()` 多处 `int()/bool()` 遇到字典/数组抛 `Invalid call`，坏包不是原子拒绝而是让校验函数中途中断。现对骰行 id/sides/face/value、双方 dice_ids/sel_ids 元素、ctx 的 sel_ids 元素与 atk_value/bonus/face_points、ctx.values 元素逐个要求 `TYPE_INT`；新增 `SNAPSHOT_TOP_BOOL_FIELDS`（`_settled/_closed`）并逐键校验 ctx flags（`combo_count/leech` 非负整数、`pierce` 布尔、未知键拒绝）；4000 次随机污染探针 0 脚本错误。②新增 `LanProtocol.valid_action()/action_seq()`；`LanSession._rpc_action()` 先校验 seq/type/phase/round/die_ids 再入队，结构错误回 ACK 拒绝；`_rpc_result/_rpc_lobby_state/_rpc_start` 的 version/winner/reason/布尔字段全部先验类型，战斗页 `_on_lan_result` 同步安全取值。③`DiceRoll` 所在 SubViewport 默认 `UPDATE_ALWAYS`，RollView 隐藏时仍每帧渲染 760×360 3D 场景；改为空闲/停稳 `UPDATE_ONCE`（渲染一帧后自动转 DISABLED，保留最后一帧纹理）、`roll()` 期间 `UPDATE_ALWAYS`；开窗探针（已删）实测隐藏 RollView 每帧绘制调用 159.0→128.7（约 -19%），翻滚中 mode=4 且骰子正常显示。`lan_state` 138→164 项；`ui_start` 增加空闲/投骰/停稳三态断言。验证：keywords 1207、AI OK 55、sim 12 行、ui_play winner=1 round=4、ui_smoke、ui_start rolls=2、GAUNTLET OK、COIN OK、lan_state checks=164、ui_lan_anim frames=2、soak 68054 项（991/1009）、fuzz 483192/3008、ui_stress 142 项 0 泄漏、shot 八图（shot_dice_selected 目检正常）。详见 DESIGN §10 同日条。
> - 2026-12-05 页面入场再提速：效果显示延迟构建（无规则/数值改动）：探针实测 `GlossaryPanel._ready()` 构建 18 行关键词约 36.2ms，而选卡页/战斗页每次进入都会各建一个。改为 `_ready()` 只做面板样式/锚点/窄窗适配，关键词列表由 `_build_content()` 在首次 `open()` 时构建（`_built` 守卫）；`ui_smoke` 增加「入场未构建、首次打开后 18 行齐全」断言。脚本预热后页面 `_ready`：选卡 83.6→60.7ms、战斗 48.1→30.7ms；效果显示首次打开多约 36ms 构建、之后约 0.4ms。`opening.gd` 预热补 `_WARM_START_UI`，`start.tscn` 同步 load 50.9→37.5ms（opening 394ms，仍在启动黑屏内）。稳定性加测：`ui_stress 30 局/100 往返` 290 项 0 失败、orphans=0；`fuzz invalid 20000 步` 0 失败。验证：keywords 1207、sim 12 行、ui_play winner=1 round=7、ui_smoke、ui_start rolls=2、GAUNTLET OK、COIN OK、lan_state 138、ui_lan_anim frames=2、soak 68836 项、fuzz 482930/3008、ui_stress 142 项 0 泄漏、shot 八图（shot_glossary 目检正常）。详见 DESIGN §10 同日条。
> - 2026-12-05 页面切换预热：启动期预编译 GDScript（无规则/数值改动）：探针实测切页卡顿主因是脚本首次编译——`battle_ui.gd` 约 295ms、`select_ui.gd` 约 62ms；编译完成后 `select.tscn` 同步加载约 43ms、`battle.tscn` 约 12ms（完整 load 原为 144.7/248.3ms）。线程预取 PackedScene/Script 虽能降到 ~0.03/5ms，但 Godot 4.7.2 对非纹理资源 `load_threaded_get` 退出时报 1 个 RefCounted 的 ObjectDB 泄漏（纹理线程预取对照不泄漏，`use_sub_threads` 开关均如此），故放弃。最终在 `opening.gd` 加 `_WARM_BATTLE_UI`/`_WARM_SELECT_UI` 两个 `preload` 常量，把编译移到启动黑屏期；实测 opening 含预热 347.5ms，之后 start 50.9ms、select 5.5ms、battle 10.9ms；不新增线程、不常驻场景实例。验证：keywords 1207、sim 12 行、ui_play winner=1 round=5、ui_smoke、ui_start rolls=2（无泄漏/警告）、GAUNTLET OK、COIN OK、lan_state 138、ui_lan_anim frames=2、soak 68742 项、fuzz 482690/3008、ui_stress 142 项 0 泄漏、shot 八图。详见 DESIGN §10 同日条。
> - 2026-12-05 联机开局鲁棒性/网络 meta 加固 + 可维护性收口（无规则/数值改动）：①`_lan_opening` 客机开局标记——只在收到第一份阶段快照（或回合>1）时清除，客机因硬币/骰子出现特效未到而压住骰行的窗口被限制在开局，迟到客机不再整局看不到敌方骰块；硬币播完仍压骰（`_coin_hides_dice()`），骰子统一随 `appear_fx` 登场，`_lan_play_appear_fx()` 先恢复骰行再播（`play_row` 跳过隐藏视图）。②删除 `battle_ui` 自带 12 秒 BATTLE_READY 上限，统一由 `LanSession` 20 秒看门狗按断线判负收局，消除 12～20 秒“幽灵对局”窗口。③主机 `_ready` 首帧 `refresh()` 完整 HUD（等客机期间可见 HP/回合/按钮），骰行仍按 `_coin_hides_dice()` 压住。④断线/超时/结果已到时 `_animate_roll()` 提前 break，不再在战绩遮罩下恢复骰行/中心合计。⑤`_meta_int()/_meta_bool()` 安全读取快照 meta（`int(Dictionary)` 运行时会中断函数）；`LAN_ANIM_KINDS` 白名单只认 roll/yaocai/reroll，coin/appear_fx 不能借 `anim` 重复播放。⑥可维护性：`_play_appear_fx_once()` 统一三种模式的双方骰行特效与等待；`_dice_ids()` 统一意图/动画 meta 的 id 列表；`_hide_rematch_button()` 统一 4 处收口；删除 `DiceAppearFx.play_row()` 未用 `dice` 参数。性能探针（已删）：refresh 约 147µs、snapshot 约 34µs、restore 约 81–90µs、客机 apply 约 300µs；布局缓存评估后不做。验证：keywords 1207、sim 12 行、ui_play winner=1 round=7、ui_smoke、ui_start rolls=2、GAUNTLET OK、COIN OK、lan_state 138、ui_lan_anim frames=2、soak 68900 项、fuzz 482433/3008、ui_stress 142 项 0 泄漏、shot 八图；双进程真实 ENet（探针已删）：无头 round=9、开窗 round=6，胜负镜像，客机时间线「硬币期间压骰→appear_fx 恢复骰行/敌块」正确。详见 DESIGN §10 同日条。
> - 2026-12-05 联机画面与 PVE 对齐（纯演出/同步改动，无规则/数值改动）：按用户「所有画面和特效联机双方均与 PVE 相同、玩法也要一样」逐项对照单机 `_round_ui()`、联机主机 `_run_lan_host()`、联机客机 `_run_lan_view()`/`_apply_net_snapshot()`，修了三处不一致。①**开局硬币接入联机**：主机收到 `BATTLE_READY` 后发 `coin` 快照并立刻开播，客机把 `coin` 排进 `_lan_anim_queue` 由 `_lan_play_coin()` 播同一套演出，主机等自己的硬币收层才开第一轮；落面只由主机 `Battle.setup` 的 Crypto `attacker` 决定，客机视图置换后同样换位，两端各按本地视角显示先手/后手（同一局里硬币面不同是视角使然，要两端同面需用户裁决）。`_play_coin_intro()` 播前 `_prepare_coin_stage()`（`refresh()` + 收起骰行）、播后 `_finish_coin_stage()`/`_reveal_candidate_row()` 恢复候选行并补一帧渲染；新增 `_coin_hides_dice()`（硬币演出中，或客机硬币未播完且骰子出现特效未排队），`_apply_net_snapshot()`/`_sync_enemy_row()` 据此压住骰行，三种模式在压暗层后是同一幅画面，骰子统一随「骰子出现」特效登场；`_lan_abort_pending_visuals()` 会 `skip()` 硬币。②**阶段横幅统一** `_phase_banner(view_idx, phase)`，四处共用；主机在客机阶段由「客机进攻/防御」改为「敌方进攻/防御」。③**投骰翻滚改为主机随机、随快照下发**：`DiceRoll.roll(dice_a, dice_b, quick, spread, params)` 取代 `sync=true` 哈希轨迹；主机 `_lan_publish_anim()` 用专用 Crypto `_roll_rng` 调 `DiceRoll.random_params()` 生成每颗骰 6 个整数（初始角 0..628、圈数 1..2），写入快照 meta `anim_params` 并在返回值里交给自己的 `_animate_roll(..., params)`；客机 `DiceRoll.valid_params()` 校验（数量=anim_ids、逐项整数且在范围）后原样采用，不合法传空回退随机；`dice_roll.gd` 加 `class_name DiceRoll`，删 `_sync_roll_int/_sync_angle`。**玩法核对无差异**：联机与单机走同一套 `Battle` 入口（含命定补齐）；有意保留的联机差异为真人对手、60 秒超时、准备/倒计时、会话比分、昵称标签、再来一局回选卡、实时预览；一处曾无法两端同时与 PVE 对齐的节奏差异——单机自己提交后立即进入下一阶段、AI 提交后停 0.9 秒，联机共用一条时间线所以任一方提交后都停 0.9 秒（当时保持对称，**用户 2026-12-05 确认保留**；同日二次反馈后已改为与 PvE 人类相同的 0.5s 中心合计停留，见顶部最新节点）。`ui_lan_anim` 新增硬币排队/骰行不得露出/横幅文案/`valid_params` 边界/`anim_params` 采用断言。验证：keywords 1207、sim 12 行、ui_play winner=1 round=6、ui_smoke、ui_start rolls=2、GAUNTLET OK、COIN OK、lan_state 138、ui_lan_anim frames=2、soak 68826 项、fuzz 482880/3008、ui_stress 142 项 0 泄漏、shot 八图；开窗探针（已删）：单机开局时间线（硬币→骰子出现→掷骰，硬币期间不露骰），双进程真实 ENet 3 局胜负镜像，第 3 局两端各 22 段演出的骰数/顺序/初始翻滚角 22/22 一致，截图三方对照。详见 DESIGN §10 同日条。
> - 2026-12-04 硬币文字对齐原作 + 骰子出现粒子特效（复查修复，纯视觉，无规则/数值改动）：硬币补「投掷硬币」标题、「先手/后手」大字与胶囊副标题；新增 `DiceAppearFx` 金色光雾+34 粒子+骰子淡入，只在开局骰子首次出现时对双方骰行各播一行，首回合按 `row_duration()` 动态等待后再让攻击方掷骰（PVE、LAN 主机与客机共用 `_await_appear_fx()`）。**联机同步（用户 2026-12-05 明确）**：主机 `round_open` 快照 meta 带 `appear_fx=true`，客机 `_apply_net_snapshot()` 视图刷新后 `_lan_queue_appear_fx()` 排队，`_lan_play_anim()` → `_lan_play_appear_fx()` 用同一套特效对本地/远端双方骰行各播一行；主机等特效播完才发投骰阶段，客机按队列先特效后投骰动画，两端画面顺序一致。复查修复：原 `or` 短路导致敌方行不播、隐藏视图占 stagger、光雾盖在骰子上洗白、特效中断后 alpha 残留；现两行分别调用、按 `get_index()` 左→右排序、跳过隐藏视图、光雾/粒子移到 3D 渲染区之后、`tree_exiting` 复位 alpha。验证：COIN OK、keywords 1207、sim 12 行、ui_play winner=1 round=10、ui_smoke、ui_start rolls=2、GAUNTLET OK、lan_state 138、ui_lan_anim frames=2（新增客机 appear_fx 排队断言）、soak 68716 项、fuzz 483087/3008、ui_stress 142 项 0 泄漏、shot 八图；开窗主机双行 5+5、客机本地/远端 5+5 与时序探针（特效结束 4480ms、掷骰 4519ms、ordered=true）后已删。
> - 2026-12-04 硬币抛掷提速 + 动画精修 + 结果文案（纯视觉，无规则/数值改动）：`SPIN_TURNS 4→2`、抛掷段 1.53→1.16s（整段可见约 4.31→3.85s）；旋转改 SINE IN_OUT，下沉压扁、落地双回弹、抛起底光略亮、落定金/蓝闪光，结果文字 0.92→1.0 弹出并移到展示台下方；文案「我方先手/后手」改「先手/后手」。`_accent_tween` 由 `_hide/show_face` kill，skip 逻辑不变。验证：COIN OK、keywords 1207、sim 12 行、ui_play winner=1 round=6、ui_smoke、ui_start rolls=2、GAUNTLET OK、lan_state 138、ui_lan_anim frames=4、soak 68948 项、fuzz 482993/3008、ui_stress 142 项 0 泄漏、shot 八图；开窗四图目检后探针已删。
> - 2026-12-04 硬币资源缓存 + 跳过/重入收口（无规则/数值改动）：`CoinVisuals` 硬币本体/展示台/青钢环/外圈网格静态缓存，`CoinFlip` glow 贴图静态复用；`play()` 所有 tween 记录到 `_tween`，新增 `_gen` 令牌，`skip()` 仅 busy 时生效并立即收层/解除 busy/只发一次 closed；`_result_tween` 收层时 kill，`show_face` 复位 glow/缩放/结果文字；`coin.gd` 补 skip 断言。验证：COIN OK、keywords 1207、sim 12 行、ui_play winner=1 round=6、ui_smoke、ui_start rolls=2、GAUNTLET OK、lan_state 138、ui_lan_anim frames=3、soak 68910 项、fuzz 483317/3008、ui_stress 142 项 0 泄漏、shot 八图。
> - 2026-12-04 先手硬币抛掷动画 + 落定结果文字（纯视觉，无规则/数值改动）：压暗层/硬币淡入 0.18s → 下沉蓄力 0.14s → 抛起 4 圈 + 轻微水平摆头 0.55s → 下落 0.60s → 落台回弹 0.24s → 落定缩放/光晕反馈 → 「我方先手」（金）或「我方后手」（冰蓝）停留 2.0s 后整层淡出。`coin_flip.gd` 新增 `result_label`、`_show_result/_hide_result/_landing_accent`，`_set_hop` 加蓄力段；`play_and_wait` 等结果展示结束才返回；PVE/单挑多约 4s，LAN 仍未接入（**2026-12-05 已接入联机**）。`coin.gd` 补结果文字断言；COIN OK、ui_stress 142 项 0 失败 0 泄漏、shot 八图通过。
> - 2026-12-04 战报伤害句式收口（纯 UI/日志，无规则/数值改动）：按用户反馈，伤害事件不再写「我方造成 X 点伤害，敌方受到 X 点伤害」两条同义句；`battle_ui._log_dmg_text()` 改为单句我方视角——我方出手「我方造成 X 点伤害/连击伤害/反击伤害/瞬伤/荆棘伤害/中毒伤害」，敌方出手「我方受到 X 点…」；无出手方（荆棘/中毒）按目标单句「我方/敌方受到…」；瞬伤不再叠成「瞬伤伤害」。`ui_smoke`/`ui_lan_anim` 断言同步，`shot_log.png` 目检为「我方造成 7 点伤害」「我方受到 3 点瞬伤」。本次复跑：keywords 1207、sim 12 行、ui_play winner=1 round=6、ui_smoke、ui_lan_anim frames=4、COIN OK、shot 八图。
> - 2026-12-04 第三轮：先手硬币改用绘制贴图（纯视觉）：`ImageGen` 画红底金剑/蓝底金盾两面，裁切后存 `game/assets/ui/coin_face_first.png`/`coin_face_second.png`；`coin_visuals.gd` 删掉程序化浮雕，改为自建 UV 圆盘 + 贴图自发光 + 立体金色外圈，反面 v 取反保证翻面后正立。接口不变，`COIN OK`、ui_smoke、ui_play、ui_start、GAUNTLET 全绿。
> - 2026-12-04 先手硬币 3D 演出（新功能；无规则/数值改动）：新增 `scripts/ui/coin_visuals.gd`（红面金剑=先手/蓝面金盾=后手；金币、面盘、面环、剑/盾浮雕、展示台+青钢环；静态缓存；gl_compatibility 用低金属度+自发光保金色）、`scripts/ui/coin_flip.gd` + `scenes/coin_flip.tscn`（全屏压暗 + SubViewport 3D + 4 圈抛掷/回弹/淡出；`show_face/play/play_and_wait`、`landed/closed`、auto_hide/speed）。`battle_ui._play_coin_intro()` 在 PVE/单挑第一回合前播放，落面取 `Battle.setup` 已用 Crypto 抽出的 attacker（仅视觉揭示，不改判定）；LAN 暂不接入（**2026-12-05 已接入联机**，见顶部同日条）。新增 `tests/coin.gd`（COIN OK）。踩坑：同一 Tween 对同一 position 排多段 tween_property 会被后段覆盖，改用 tween_method；软阴影 Gradient 在 gl_compatibility 白底方框，已去掉。验证：COIN OK、keywords 1207、sim 12 行、ui_play winner=1 round=4、ui_smoke、ui_start rolls=2、GAUNTLET OK、lan_state 138、ui_lan_anim frames=4、soak 68714 项、fuzz 482993/3008、ui_stress 142 项 0 泄漏、shot 八图。
> - 2026-12-04 第二轮改动验收（AI 复查，无规则/数值改动）：复核用户第二轮全部改动（素材清理/快照守卫/LAN 看门狗/静态缓存/可维护性拆分），确认无回归；发现并修复状态栏力量「下回合」缓存 bug——`_status_text_cached()` 签名缺临时/永久标记，1 层 5 点从 `expire=round+1` 改永久时 size/total/round 不变，旧文本不消失。新增 `_strength_has_next_turn(p)` 供文本与签名共用，`ui_smoke` 补临时层→永久层回归断言。`_stage_fit` 在 `canvas_items`+`expand` 下确实恒为 1（只居中），与文档一致；`opening.gd` 的 `intro_real/` 注释已同步清理。验证：keywords 1207、sim 12 行、ui_play winner=1 round=8、ui_smoke、ui_start rolls=2、GAUNTLET OK、lan_state 138、ui_lan_anim frames=4、soak 68988 项、fuzz 483644/3008、ui_stress 142 项 0 失败 0 泄漏、shot 八图。
> - 2026-12-04 选骰提示缓存 + 逐骰求值复用（纯 UI，无规则/数值改动）：`_fx_hint_item()` 按效果词缓存浅色/金色 BBCode；`_fx_hints_cached_for()` 用 `PackedInt64Array` 签名（need/phase/char_id/unyielding/hp/strength/die instance id/id/sides/value/yaocai/face）跨 refresh 复用浅色提示，拖拽选骰不再每步穷举组合；`_lit_ctx()` 一次求值被动条件/点数统计/ctx，`_die_lit_fx()` 逐骰只做归属判断，无提示普通骰跳过 lit/字符串拼接。同一探针人类选骰 `refresh()` 419.9→226.3µs（约 -46%），空闲约 121µs，缓存命中约 3.5µs（重算约 68µs）；`ui_smoke` 补「未变复用/骰点变化失效」断言。验证：keywords 1207、sim 12 行、ui_play winner=1 round=7、ui_smoke、ui_start rolls=2、GAUNTLET OK、lan_state 133、ui_lan_anim frames=3、soak 69002 项、fuzz 482881/3008、ui_stress 142 项 0 失败 0 泄漏、shot 八图重跑。临时性能探针已删除。
> - 2026-12-04 按钮手型光标随可用性同步（纯 UI，无规则/数值改动）：新增 `ButtonStyles.update_cursor(control, usable)`，`apply()/apply_primary()` 先同步光标再走样式缓存；战斗页 `refresh()` 按 disabled 同步重投/确认/曜彩按钮（防守、非人类、未选够、无次数→箭头；攻击且有选骰/就绪→手型），双方曜彩名仅在角色带曜彩时手型并显示 tooltip；选卡页角色卡/曜彩随 `_selection_locked` 切换，开始/单挑随 disabled，返回/联机按钮恒手型；`DieView` 原有条件光标保留。`ui_smoke`/`ui_start` 补断言。验证：keywords 1207、sim 12 行、ui_play winner=1 round=8、ui_smoke、ui_start rolls=2、GAUNTLET OK、lan_state 133、ui_lan_anim frames=2、soak 68800 项、fuzz 483276/3008、ui_stress 142 项 0 失败 0 泄漏、shot 八图。
> - 2026-12-04 全屏 HUD 等比缩放 + 角色卡加高（纯 UI，无规则/数值改动）：16:10/更高视口下原 `SelSum` 随中心下移会压住固定 `DiceTip`；最终将战斗 HUD 全部放进 1920×1080 `Stage`，`_fit_stage()` 按 `min(vw/1920, vh/1080)` 等比缩放并居中，背景/暗角/`YcDim`/`YcPopup`/`SummaryView` 保留 root 全屏；Stage 移到弹窗之前，`_mode_label`/HP 飘字挂 Stage（飘字用本地坐标），`RollView` 路径改用 `roll_view` 引用。无头跳过方形占位视口。开窗实测 1080/1200/1440/2560×1080 舞台位置 (0,0)/(0,60)/(0,180)/(320,0)，标题与 DiceTip 均不重叠。角色卡 296×226→296×234，属性区固定 122，「已选」角标保持 204..226 并在下方留 8px；`CharScroll` 底边 883→905（内容 736/滚动区 740）确保 12 张卡完整。`ui_smoke` 补 Stage 层级/卡高/角标留白/滚动内容断言。验证：keywords 1207、sim 12 行、ui_play winner=1 round=4、ui_smoke、ui_start、GAUNTLET OK、lan_state 129、ui_lan_anim frames=4、soak 68796 项、fuzz 482904/3008、ui_stress 142 项 0 失败 0 泄漏 0 tween、shot 七图目检。
> - 2026-12-04 单挑中科大提示入按钮（纯 UI，无规则/数值改动）：删除独立 `GauntletHint` 行，改为 `GauntletBtn` 子节点 `GauntletTitle`（24px 浅蓝「单挑中科大」）+ `GauntletHint`（15px 琥珀高难说明）两行，按钮 58→70；按钮与 `StartBtn` 间新增 6px `GauntletGap`（两侧 VBox separation 各 10px，实际间距 26px），按钮底部上移 16px、顶部上移 28px，开始按钮不动；子 Label 点击穿透，禁用时标题降为 45% 透明度。`ui_smoke`/`gauntlet` 补父节点、按钮矩形、最小高、间距与透明度断言。验证：keywords 1207、sim 12 行、ui_play、ui_smoke、ui_start、GAUNTLET OK、lan_state 129、ui_lan_anim、soak 68920 项、fuzz 483267/3008、ui_stress 142 项 0 失败 0 泄漏 0 tween、shot 七图目检。
> - 2026-12-02 联机准备门槛复核 + 选卡名字去粗（无规则/数值改动）：复核确认倒计时与 `host_start()` 原本都要求 `both_click_ready()`；补客机重新进入大厅清空残留 `client_click_ready`，开始条件收敛为纯函数 `_can_begin_countdown()`，`lan_state` 126→129（重新进大厅清准备/仅主机准备不开始/双方准备才满足）。真实双进程 ENet：仅客机准备、仅主机准备各等 4 秒均不倒计时/不开局；双方准备后 3 秒倒计时正常 START（payload physics/math）。选卡右栏当前角色名去掉 RichText `[b]`，保持纯白 18px 常规字重；`ui_smoke` 断言纯白且无 `[b]物理学院[/b]`。验证：keywords 1207、sim 12 行、ui_play、ui_smoke、ui_start、GAUNTLET OK、lan_state 129、ui_lan_anim、soak 68882 项、fuzz 483344/3008、ui_stress 142 项 0 失败 0 泄漏 0 tween、shot 七图；探针/日志已删。
> - 2026-12-02 第二轮收口（无规则/数值改动）：`LanSession` 对客机/主机迟到 RPC 统一补 `finished` 门槛（`HELLO_ACK`、`LOBBY_ENTER/SELECT/READY/STATE`、`COUNTDOWN_START/CANCEL`、`START`、`ACTION_ACK`），终局后迟到包不再把会话拉回大厅或重置 `start_payload`；`lan_state` 122→126（四项迟到包断言）。`battle_ui._die_fx_hints()` 增加可选 `hint_pas`，`refresh()` 复用已算好的 `_hint_passives()`，避免每次点选重复过滤被动。`ui_smoke` 真实 PVE 等待的 `time_scale` 10→60，回归更快且连续 8 次全绿。验证：keywords 1207；sim 12 行；ui_play；ui_smoke；ui_start；GAUNTLET OK；lan_state 126；ui_lan_anim；soak 2000 局 0 失败（69026 项）；fuzz valid 20005 步 0 失败（483260 项）、invalid 3000 步 0 失败（3008 项）；ui_stress 142 项 0 失败 0 泄漏 0 tween；shot 七图目检；双进程真实 ENet 一局 host winner=1 / client winner=0（round 18、比分 0/1 镜像）。探针与 `.uid` 已删。
> - 2026-12-02 验收复查（稳定性修复，无规则/数值改动）：复核近期视觉/性能/联机改动，修 3 处真实问题 + 1 处测试竞态。①`dice_roll.roll()` 的等待由 `await` 改成本节点 `_process` 计时，起始页投骰中切场景释放节点时不再报 `Resumed function 'roll()' after await, but class instance is gone`；②`battle_ui._animate_roll()` 看门狗改用 `Time.get_ticks_msec()` 真实 8 秒，`ui_stress` 的 `time_scale=60` 下单帧 delta>8 不再误判正常演出超时；③`Battle.restore_snapshot()` 整型字段严格 `TYPE_INT`（拒绝 hp=30.5），并补 `strength` 项、`face_counts`、`stats.fx` 嵌套类型校验，坏快照不会在 `strength_total`/`_summary_text` 裸访问崩溃；④`ui_smoke` 使用曜彩保留选骰回归先等真实 PVE 协程停在人类输入阶段，消除帧序偶发失败（连续 8 次全绿）。验证：keywords 1207；sim 12 行；ui_play；ui_smoke；ui_start；GAUNTLET OK；lan_state 122；ui_lan_anim；soak 2000 局 0 失败（68948 项）；fuzz valid 20000 步 0 失败（482345 项）、invalid 3000 步 0 失败（3008 项）；ui_stress 142 项 0 失败 0 泄漏 0 tween、无投骰超时警告；shot 七图目检；双进程真实 ENet 一局 host winner=0 / client winner=1（round 10、比分 1/0 镜像）。探针与 `.uid` 已删。
> - 2026-12-02 欢迎页 Night-Lab 统一 + 开场回退原片轻度调色（纯视觉）：欢迎页删自绘霓虹竞技场，改 Bg+BgDim+Atmosphere、钢质骰盘/青钢环/玻璃面板、白标题+青副标题、琥珀/青模式卡+小方片徽章、版本标签；开场生成动画被用户否决，回退 `assets/intro/` 原片并挂轻度调色 shader（降霓虹饱和/提对比/压高光）；intro_real/ 与源视频暂保留未引用（**2026-12-04 已按用户批准清理**）。ui_start/ui_smoke + 开窗目检通过；待用户开窗验收。
> - 2026-12-02 视觉方向 A 落地（纯视觉，无规则/数值改动）：用户经三张同布局概念图选定 Night-Lab 氛围精修。新增 `battle_atmosphere.gd`（战斗/选卡共用程序化氛围层，blend_add 天幕/光斑/尘粒 + 暗角呼吸，位于 BgDim 之上）；`ambient_bg` 分级+景深 shader；BgDim 0.56/0.66→0.46/0.56；信息条/战绩面板半透+亮边+软阴影玻璃感；骰子菲涅尔边缘光；选卡底图 28s 呼吸推拉（投骰落地 2D 冲击环曾加入，按用户同日反馈删除）。ui_smoke 增断言；全链 + ui_stress 0 泄漏 0 tween + shot 七图目检通过；待用户开窗验收。概念图仅保留 A（vibe_images/），B/C 已删。
> - 2026-12-02 第八轮复查（提效 + 稳定性，无规则/数值改动）：实测战斗页 `refresh()` 1903µs/次，热点是 `ButtonStyles.apply_primary` 每次重复套 9 个主题覆盖（826µs）与 `_update_dice_tip`/`_refresh_preview` 的颜色覆盖；改为按「按钮+状态」缓存后 refresh 203µs（约 9×）。选卡页四个样式函数每次新建 StyleBox 并重套覆盖（`_refresh_yc` 14898µs、角色切换 37164µs），改为样式集按状态键缓存 + 状态未变跳过：`_refresh_yc` 91µs、角色切换 5992µs。效果显示 `_select()` 只重套高亮变化的行（1377→152µs）。`dice_roll` 翻滚 tween 改绑骰子节点，旧骰释放即 kill。`Battle.restore_snapshot()` 补玩家行标量字段类型校验（`SNAPSHOT_INT_FIELDS/BOOL_FIELDS`，写入复用同表），`lan_state` 108→114。`LanSession._rpc_hello` 补 `_ended/game_active/finished` 门槛；`_reset_for_game`/`_prepare_rematch_lobby` 重复清空收敛为 `_reset_round_state()`。`opening._auto_advance()` await 后补 `is_inside_tree()`；`ambient_bg` 缺帧先判 exists 不再每帧重试。核实不采纳：viewport `size_changed` lambda 由引擎在实例释放时自动断开（探针 81→0）；快照 150 局最大 6436B@21 回合，余量充足不改增量协议。`ui_smoke` 新增样式状态切换断言。验证：keywords 1207、sim 12 行、ui_play winner=1 round=5、ui_smoke、ui_start rolls=2、GAUNTLET OK、lan_state 114、ui_lan_anim、soak 68796 项、fuzz 483349/3008、ui_stress 142 项 0 泄漏 0 tween、shot 七图；双进程两局含再来一局镜像（round 11/7、rev 84/52、比分 [2,0]），探针已删。
> - 2026-12-02 选卡右栏信息收口（纯 UI，无规则/数值改动）：删除 `InfoTitle`「出战确认」标题节点；`InfoLabel` 首行「已选」独立，下一行显示纯白常规字重角色名（不加粗）；「推荐曜彩骰」与「曜彩骰」两行只把曜彩名设为纯白，标签保持弱色；无曜彩角色只保留「推荐曜彩骰：无（本院系无曜彩骰）」，不再重复「曜彩骰：无」。`ui_smoke` 断言无 `InfoTitle`/「出战确认」、解析文本前两行为「已选」「物理学院」、角色名与推荐/当前曜彩名均带 `[color=#FFFFFF]`；`shot` 刷新目检。
> - 2026-12-02 选卡长院系名/角标修复 + 状态加固（纯 UI，无规则/数值改动）：`_make_char_card()` 对超过 8 字的院系名使用 16px 单行显示（`AUTOWRAP_OFF` + `clip_text`，名称区 184×60），修「人工智能与数据科学学院」等长名称压住右上角「已选」角标/越出卡片；角标移到卡片底部 `y=204..226`、字号 13，三条属性条下方不再与名称或数值重叠。属性进度条在 `_add_stat_row()` 内统一 `clampf(frac,0,1)`。`_on_char()`/`_on_yc()` 在 `_starting` 时忽略输入，避免切场景瞬间改选；`_on_gauntlet()` 失败路径去掉重复 `_update_lan_controls()`。`ui_smoke` 遍历 12 张卡断言长名称文字宽度不超过 184px、角标在名称和最后一条属性之后且不越出卡片底边；另断言生命科学原文「50%」保留、切场景时角色/曜彩不响应。验证：keywords 1207；sim 12 行；ui_play winner=1 round=9；ui_smoke；ui_start rolls=2；GAUNTLET OK；lan_state 108；ui_lan_anim；soak 2000 局 0 失败（68734 项）；fuzz valid 20000 步 0 失败（483035 项）；fuzz invalid 3000 步 0 失败（3008 项）；ui_stress 142 项 0 失败 0 泄漏；shot 七图刷新。
> - 2026-12-02 选卡属性名与少年班攻击条（纯 UI，无规则/数值改动）：全部角色卡统一显示「生命值/攻击等级/防御等级」；标签在 `_add_stat_row` 共用，12 张卡一次生效。少年班 atk=0（自由选骰）攻击条按满格显示，数值保留 `?`。`ui_smoke` 遍历全部卡并断言少年班 `stat_frac=1.0`，`shot` 刷新。左上角单机/单挑去掉冗余「★=你」；联机保留星标并写「★ 是你」。
> - 2026-12-02 美术可读性精修（纯 UI，无规则/数值改动）：选卡右栏 578px；曜彩 3 列 4 行、`YcScroll` 210px；InfoLabel 行距 4px 与分层着色；角色卡属性标签 16px；`GauntletHint` 17px+描边；战斗按钮禁用态、模式标签、敌方骰标题、DiceTip/LogLine/SelSumTitle 提亮；战绩表格列/行距 32/10。`ui_smoke` 断言 11 枚曜彩全部可见，`shot` 七图刷新。
> - 2026-12-02 飘字/敌合计/挑战说明（纯 UI，无规则/数值改动）：伤害/回血飘字常规 52px、带来源 44px、敌方顶部 30px，寿命 1.4s、上浮 72px、堆叠 60/110px、描边 8px；敌方信息条 y24 预留顶部空间。`EnemyDiceTotal` 20→28px、最小高 30px。选卡页 `GauntletHint` 在「单挑中科大」上方显示「高难挑战 · 一命连战其余 N 个学院 AI（输一场即失败）」，单机显示、联机/已连接隐藏（2026-12-04 已移入按钮内两行）。`ui_smoke`/`gauntlet` 增加字号、位置、合计与说明显隐断言。
> - 2026-12-02 单挑中科大（单机挑战模式，无规则/数值改动）：`select_ui` 单机选卡页在「开始对局」上方新增「单挑中科大」；按 `GameData.CHARACTERS` 展示顺序跳过自己依次挑战（12 角色时 11 场），每场 `Battle.setup` 重置双方满血，输一场即整轮失败，全部胜利通关；AI 使用各学院 `yc_reco`。`GameStateData` 新增 `gauntlet_active/order/index/wins/char_id/yc_name/cleared/failed` 与 `start_gauntlet/gauntlet_is_valid/gauntlet_advance/gauntlet_record_win/gauntlet_record_loss/gauntlet_restart/clear_gauntlet`；战斗页左上角固定三行「单挑中科大 第 N/M 场 / 我方 / 敌方」，胜负页显示进度，胜利后「下一场」、失败/通关后「重新挑战」，「返回选卡」成功切场景后才清空本轮；进度只跨场景保存在本次运行中，不落盘。`_setup_gauntlet_battle()` 只信 `gauntlet_char_id/yc_name` 并校验对手/无曜彩学院；状态失效时战绩页降级为只可返回；下一场/重新挑战切场景失败回滚进度。新增 `tests/gauntlet.gd`（非法输入/脏顺序/无曜彩化学/三行标签/满血/推荐曜彩/下一场/失效降级）。验证：GAUNTLET OK、ui_smoke/ui_start、全链；无规则/数值/服务端/git 改动。
> - 2026-12-02 血条伤害/回血飘字（无规则/数值改动）：`Battle.hits` 覆盖全部伤害来源；新增 `Battle.heals`，`heal(p,n,idx=-1)` 返回实际回血量并记录 `{target, amount}`（满血/阵亡/KO 后不记录），内部调用传明确索引；快照包含并在客机视图置换 target，`restore_snapshot()` 拒绝非法 target/amount。`battle_ui._flush_hp_stream()` 逐条消费 hits/heals（不复制数组）：伤害红字 `-N`（带来源）、回血蓝字 `+N`，居中在角色血条上方；敌方顶部空间不足时用较小字号并左右排开，我方在底部向上错开。`ui_smoke` 覆盖单机颜色/文字/位置；`ui_lan_anim` 覆盖客机 target 置换后的本地红字/敌方蓝字。验证：keywords 1207、sim 12 行、ui_play winner=1 round=8、ui_smoke、ui_start、lan_state 108、ui_lan_anim、soak 69088 项、fuzz 482957/3008、ui_stress 142 项、shot 七图；无规则/数值/服务端/git 改动。
> - 2026-12-01 未投掷骰显示占位 1（无规则/数值改动）：按用户反馈，首回合防御方不再全部空白。`DieVisuals.UNROLLED_FACE_TEXT="1"`，未投掷普通骰（value=0）/曜彩骰（face<0）只显示朝向镜头的第 0 面并临时改成 1，其余面隐藏；`_label_for()` 用 `face_text` meta 保存原文字，投出后恢复全部真实刻字。核心 `Die.value/face` 不变（0/-1），不参与结算；tooltip 与曜彩效果仍显示「未投掷」。`shot.gd` 夹具给敌方已提交骰补真实点数；`ui_smoke` 断言防御方 value=0、第 0 面为 1、其余隐藏，并覆盖曜彩第 0 面非 1 的占位/恢复。验证：keywords 1207、sim 12 行、ui_play winner=1 round=3、ui_smoke、ui_start、lan_state 100、ui_lan_anim、soak 68978 项、fuzz 483162/3008、ui_stress 142 项、shot 七图；无规则/数值/服务端/git 改动。本条取代同日早先“未投掷保持空骰面”的显示口径。
> - 2026-12-01 占位 1 后效率/信号稳定性收口（无规则/数值改动）：`DieView` 增 `_labels_rolled` 缓存（-1/0/1），只在重建/骰面变化/未投掷↔已投出切换时写 Label3D；`battle_ui._animate_roll()` 先挂 `DiceRoll.finished` one-shot 再启动 `roller.roll()`，避免错过同步信号后白等 8 秒看门狗（正常结束/异常残留旧回调均断开）；`DieVisuals` 用 `FACE_TEXT_META`/`UNROLLED_FACE_INDEX` 常量；`ui_smoke` 增加同一视图“未投掷→投出→未投掷”的刻字缓存切换断言。验证：keywords 1207、sim 12 行、ui_play winner=1 round=8、ui_smoke、ui_start、lan_state 100、ui_lan_anim、soak 68968 项、fuzz 482962/3008、ui_stress 142 项、shot 七图；无规则/数值/服务端/git 改动。
> - 2026-12-01 中心点数标题用词修正（无规则/数值改动）：按用户反馈把中间标题统一为「我方骰子点数」/「敌方骰子点数」；`battle.tscn` 默认值、`battle_ui._set_sum_side()` 动态标题及 `ui_smoke`/`ui_lan_anim` 断言同步；UI 场景/代码/测试无旧文案。验证：keywords 1207、sim 12 行、ui_play winner=1 round=4、ui_smoke、ui_start、lan_state 100、ui_lan_anim、soak 69102 项、fuzz 482430/3008、ui_stress 142 项、shot 七图。
> - 2026-12-01 拖拽选骰（无规则/数值改动）：按住左键滑过多个骰子可一次选择/取消。按下只记起点，滑到另一颗才进入拖拽；起点未选→整段选择、已选→整段取消；命定骰跳过、每颗只处理一次，原地按下-松开仍为单颗 toggle；拖拽结束抑制 Button release 补发的 `pressed`（200ms）。玩家候选行 `Button.button_down/up` 接 `_on_die_button_down/_on_die_button_up`；`_input` 用 `InputEventMouseMotion.position` 命中 `_die_views.get_global_rect()`，`_process` 松手/阶段结束兜底；每滑到新骰子 `_lan_send_preview()` + `refresh()`。拖拽只在 `battle_ui` 实现一份，PVE/LAN 主机/客机共用；`ui_lan_anim` 也覆盖客机视图拖拽。验证：ui_smoke 拖拽选择/反向取消/原地点击；窗口探针真实鼠标 select/deselect/click 均 true（已删）；keywords 1207、sim 12 行、ui_play winner=1 round=9、ui_start、lan_state 100、ui_lan_anim、soak 68886 项、fuzz 482622/3008、ui_stress 142 项、shot 七图；双进程完整 LAN 一局 host winner=0 / client winner=1（round=17，客机 drag_used=true，镜像），探针已删。
> - 2026-12-01 选骰展示复查与效率收口（无规则/数值改动）：确认左上敌方所选、右下我方所选、中心当前方骰子点数（我方蓝/对方红）、未选方已提交合计贴骰块上/下均已实现。`_view_active_idx()` 统一权威 idx→视图 idx（非法值 -1，客机置换仅一处）；`_enemy_sum_now()` 统一「预览→已提交→-1」；`_sum_side` 缓存阵营，只在蓝/红切换时重套样式；中心/贴块总计文本仅在变化时赋值；快照 `start/round_open` 恢复候选行。`ui_smoke` 增加 6 颗所选块换行/不压玩家条断言。验证：keywords 1207、sim 12 行、ui_play winner=1 round=7、ui_smoke、ui_start、lan_state 100、ui_lan_anim、soak 68804 项、fuzz 482954/3008、ui_stress 142 项、shot 七图；双进程完整 LAN 一局 host winner=0 / client winner=1（round=8，镜像），探针已删。
> - 2026-12-01 选骰展示（无规则/数值改动）：中心改为唯一 `SelSum` 圆环，只显示当前选骰一方的骰子点数——我方蓝「我方骰子点数」、对方红「敌方骰子点数」，由 `_active_idx`（0/1/-1）驱动；LAN 对手选骰时用 `_enemy_live_ids` 实时预览、否则用已提交 `players[1].sel`，都没有显示 0。移除 `EnemySelSum` 并列粉圈。敌方 `EnemyDiceTotal` 移到骰行下方（仅提交后显示）；新增右下 `PlayerDiceBlock`（合计在上、5 列 96×132、标题「我方所选」在下），右缘 1540/底缘 906 与左上敌块镜像；我方提交后候选行隐藏、所选骰子移到右下块，新回合恢复候选行。`_own_selected()` 过滤已移除曜彩骰并按值排序；`_active_idx` 在 PVE 阶段/提交、LAN 主机本地/远程、客机快照 `active` 视图置换时同步，纯 UI 不参与权威结算。验证：keywords 1207、sim 12 行、ui_play、ui_smoke（单中心蓝/红/隐藏、贴块布局）、ui_start、lan_state 100、ui_lan_anim、soak 68876 项、fuzz 482857/3008、ui_stress 142 项、shot 七图（新增 `shot_own_selected.png`）；双进程完整 LAN 一局 host winner=0 / client winner=1（round=10，镜像），探针已删。
> - 2026-12-01 第三轮复查（无规则/数值改动）：新增 `DieVisuals.face_labels_visible()/apply_face_label_visibility()`，`DieView` 与 `DiceRoll` 共用——修复未投掷曜彩骰在 3D 投骰演出中露出第 0 面刻字（可能恰好是 1 点）。中心合计隐藏拆为 `_sum_anim_hidden`（投骰/重投/曜彩演出）与 `_sum_phase_hidden`（结算/终局/超时/断线），动画结束只清动画标志，不会误恢复结算/终局合计；坏 anim meta 不再永久隐藏；ACK 拒绝/无动画时恢复。LAN `SELECTION` 预览只更新合计标签（避免整页 refresh 提前消费掉血飘字）、重复预览去重、发送前检查连接与回合、接收端拒绝非法回合/阶段；`_on_reroll` 重投前真正隐藏合计。验证：keywords 1207、sim 12 行、ui_play、ui_smoke（两态隐藏断言）、ui_start、lan_state 100、ui_lan_anim（预览过滤）、soak 68900 项、fuzz 482930/3008、ui_stress 142 项、shot 六图；双进程完整 LAN 一局 host winner=1 / client winner=0（round=10，预览 18/20），预览 RPC 双向探针 OK（已删）。**该显示口径已被上方占位 1 条取代；隐藏错误第 0 面的实现保留。**
> - 2026-12-01 首回合防御方空骰面 + 双方选骰合计 + LAN 实时预览（无规则/数值改动）：`_open_round_ui()` 不再预投双方，改为各阶段 `roll_phase(idx)`；首回合防御方未投出前保持空骰面（`DieView` 隐藏 Label3D），标题「敌方未投掷」，第 2 回合起未重投仍显示「敌方上回合」。战斗页中心新增粉色 `EnemySelSum` 圆环，与蓝色 `SelSum` 并列：我方随 `_sel` 实时求和，敌方在提交（`_en_committed`）或 LAN 实时预览（`_enemy_live_ids`）时显示，投骰/结算/终局隐藏；移除 0.9 秒短时 `_enemy_sum_shown`。协议升 v4，新增 `SELECTION` 预览 RPC（`send_selection_preview/selection_preview_received`，带 round/phase；`LanProtocol.valid_preview_ids` 过滤），只作 UI 提示，不参与权威结算；`_yaocai_face_fx` 对 face<0 返回空。验证：keywords 1207、sim 12 行、ui_play、ui_smoke（空骰面/双合计/预览）、ui_start、lan_state 100、ui_lan_anim、soak 68850 项、fuzz 483140/3008、ui_stress 142 项、shot 六图；双进程完整 LAN 一局 host winner=1 / client winner=0（round=10，预览包 18/20），探针已删。无规则/数值/服务端/git 改动。**该条“空骰面”显示口径已被上方占位 1 条取代；不预投/各阶段投骰的核心逻辑保留。**
> - 2026-12-01 联机复查收口（无规则/数值改动）：`LanProtocol.valid_selection()` 要求有曜彩角色必须带曜彩（空曜彩只允许 yc=0 角色）；`LanSession` 大厅状态/倒计时取消增加 `game_active` 守卫，`_clear_ready_state()` 统一清准备；`LanUi` 兼容 `Array`/`PackedStringArray`；`lan_state` 97 项（现 129）。
> - 2026-12-01 欢迎页骰子缩小 / 返回按钮 / 联机入口收口 / 主机地址与准备倒计时（无规则、数值改动）：起始页 `TRAY_SPREAD` 1.35→2.1，骰子约 120–150px，接近战斗候选骰；选卡页 `QuitBtn`→`BackBtn`「返回」，`_on_back()` 结束 LAN 会话后切 `start.tscn`；单机选卡隐藏联机按钮/状态行，好友对决进入联机模式才显示「联机设置」/准备状态；主机地址按 `IP.get_local_interfaces()` 列出各网卡 IPv4/公网 IPv6（2000::/3），VPN/ULA/链路本地单列，地址滚动 320px；局域网协议 v3 新增 READY + 倒计时，双方选角合法后各点「准备」，主机在双方准备后启动 3 秒真实时间倒计时，客机同步显示「3/2/1/开始！」；本地点准备即锁定选角（取消准备后可改选），倒计时期间不可取消；取消/断线/重赛/开局清空准备；`host_start()` 必须双方已准备。验证：`keywords 1207`、sim 12 行、`ui_play`、`ui_smoke`、`ui_start`（返回回 Start）、`lan_state 97`、`ui_lan_anim`、`ui_stress 142`、`shot` 全绿；双进程倒计时均约 3202ms 后进入 Battle，完整 LAN 一局 host winner=0 / client winner=1（round=9，探针已删）。无规则/数值/服务端/git 改动。
> - 2026-12-01 欢迎页/选卡/战斗统一（无规则/数值改动；选卡联机按钮/开始按钮口径已被上条取代）：开场保留 110 帧原片 + 白光但播完自动切 `start.tscn`，不再有「开始游戏」按钮/透明点击层/开场 BGM/162 帧循环（循环帧只供战斗 ambient）；起始页「单机游戏」「好友对决」都切同一个 `select.tscn`，好友对决只置 `GameStateData.lan_prompt` 让选卡页自动打开唯一联机浮层，起始页不再建会话/维护第二套 LAN UI；当时选卡页始终显示联机按钮与状态行（单机显示“单机模式”），按钮文案恒为「开始对局」（该口径已被上条“单机隐藏联机入口 + 准备/倒计时”取代），角色卡徽章/字号与曜彩按钮全部放大（44px 高、字 20，11 枚仍全可见）；战斗页左上角状态标签单机/联机共用（PVE=单机对战/我方/敌方 AI，LAN=主机/客机昵称），结算页统一「返回选卡 / 再来一局」，PVE 也支持再来一局；PVE 与 LAN 主机共用 `_open_round_ui()/_settle_round_ui()` 回合开始/结算大字。验证：ui_start/ui_smoke/ui_play/lan_state/ui_lan_anim 全绿；双进程起始页→好友对决→选卡→开局并打到第 12 回合终局（host winner=0 / client winner=1，统一结算页「返回选卡/再来一局」）；PVE 再来一局探针重开 Battle（探针已删）。
> - 2026-12-01 第二轮代码复查（无规则/数值/联机逻辑改动）：开场 `Video` 改 `KEEP_ASPECT_COVERED`（与 `_update_overlay` 的 cover 点击层一致，修非 16:9 窗口按钮错位），`_update_overlay` 缓存视口尺寸只在 resize 重算；选卡曜彩按钮 48→42px、行距 10→8，11 个曜彩 6 行 292px 全部在 300px `YcScroll` 内（`ui_smoke` 断言 + shot 目检）；`select_ui` START 负载增加数组类型与本地角色/曜彩校验，抽 `_lan_start_failed()`，LAN 浮层支持 Esc 关闭；`battle_skin` 已显示面板立即套皮肤并校验节点。验证：`ui_start`/`ui_smoke`/`ui_play`/`lan_state`/`ui_lan_anim`/`ui_stress`/`shot` 全绿；临时双进程选卡页开局探针 host physics/网络渗透、client math/重复试验均进入 Battle（players=2，探针已删）。
> - 2026-12-01 视觉合并后复查与稳定性收口（无规则/数值/联机逻辑改动）：确认核心/结算/AI/`lan_*`/`battle_ui.gd`/`start.tscn`/`start_ui.gd` 未在合并中修改；战斗场景 44 个 `%` 节点与功能节点 offset/size/text/visible/mouse_filter 与合并前一致；选卡状态机函数不变。修复/收口：选卡联机状态行 `_net_bar` 增加 `AUTOWRAP_WORD_SMART` + 最多 3 行（超出省略），右侧 `YcScroll` 330→300 预留 30px（1080p 实测 3 行状态 body_min=792 与内高 792 恰好不溢出）；开场 `_enter_loop` 先取回原片在途线程预取再清空；确认乒乓 0/161 是两端不是相邻帧，缓存继续用 `absi`（不采用环形距离，避免多留约 30% 帧）；开场切换起始页失败时恢复画面/按钮；`opening.gd`/`bgm.gd` 离开场景树显式 stop 音轨；`battle_skin` 缓存 StyleBox 并对缺失节点降级；`ui_smoke` 增加 `_net_bar.autowrap_mode` 断言。验证链全绿，窗口模式开场 110→162 帧切换/点击切 Start、普通 `quit()` 无资源泄漏；`gameplus/` 已在合并验证后按用户要求删除（276 个源素材文件全部已复制到 `game/assets/`）。
> - 2026-12-01 gameplus 视觉合并（无规则/数值/联机逻辑改动）：按用户四项决定合入开场（110 帧原片 + 162 帧乒乓循环）、选卡 Night-Lab 重设计与战斗全套视觉（`bg_lab_night` 背景 + 162 帧动态环境 + 暗角 + 深色玻璃面板 + BGM）；起始页保持现状。主场景改为 `opening.tscn`（后续已改为自动跳转、无开始按钮/循环）；选卡页保留当前联机/单机逻辑，只替换视觉与版式；战斗场景保留当前全部节点/布局/LAN 快照动画，`RoundLabel` 移入 `RoundChip` 但仍为 `%RoundLabel`。素材在 `game/assets/`（272 JPG + 3 WAV + 1 PNG），`--import` 276 步；无头模式跳过开场/环境/背景音乐纹理与播放。验证链全绿，shot 六图目检，真实双进程 ENet 一局 host `winner=0 round=8` / client `winner=1 round=8`、score `[1,0]`；临时探针与额外截图已删。`gameplus/` 源目录已在合并验证后删除，运行时只用 `game/assets/`。
> - 2026-12-01 联机模块复查与稳定性收口（无规则/数值改动）：主机侧大厅/动作/`BATTLE_READY`/再来一局 RPC 统一要求 `handshake_done`（大厅类还要求未开局），半开连接不能推进选角/对局；客机 `_rpc_result` 优先采用主机 RESULT 的权威 `score`（旧包无 score 才按 winner 累加）；客机开局快照同一 revision 只尝试恢复一次，连续 3 份坏快照以“状态同步失败（快照无效）”收局；客机 RESULT 到达时结束当前人类阶段，异常 winner 不再卡住 `_human_phase`；新回合快照取消上一回合残留的“敌方选骰合计”计时。双进程真实 ENet 全场景两局含再来一局：逐快照 `meta/data` 哈希两轮 201/201、110/110 均无差异、客机 revision 连续无缺（163/145、63/103）、每局 3D 投骰 48/48、42/42 与 20/20、30/30 一致、视图置换后状态签名逐快照一致；开窗双实例截图核对同回合骰面/镜像战绩一致，临时探针与截图已删除。主机侧投骰/曜彩/重投的动画快照已统一收敛为 `_lan_publish_anim()`（先隐藏对应骰行、带 anim meta 发布，消除 5 处重复构造）；重构后真实双进程战斗探针一局 `round=14`、动画 35/35、胜负镜像通过（探针已删）。
> - 2026-12-01 开局双方投骰（无规则/数值改动；已被同日第三轮“各阶段投骰 + 空骰面”取代）：首回合防守方原来要等自己阶段才投骰，导致客机自己的骰面为空、主机敌方行无客机骰子；当时改为 PVE/LAN 在 `round_open` 后预投双方骰子，各阶段仍播放一次投骰演出（`roll_phase` 幂等），快照从回合开始就包含双方骰面；双进程强制主机先手/客机先手及完整一局均通过。预投会让防御方在演出前提前露出结果，第三轮已改为各阶段投掷、未投骰按用户口径显示占位 1（核心 value=0）。
> - 2026-11-30 客机重投/曜彩显示修复（无规则/数值改动）：客机动作发出后 `_run_lan_view()` 正 await `_human_phase()`，动画快照只能排队无法播放，骰行一直隐藏；现在 `_human_phase()` 等待循环直接消费 `_lan_anim_queue`，播完主机下发的 3D 演出再恢复输入；动画 id 缺失时也恢复骰行/输入。`ui_lan_anim` 增加对应断言；临时双进程真实对局强制客机重投验证 `saw=true ok=true row=true human=true dice=5`，探针已删除。
> - 2026-11-30 单机入口（无规则/数值改动；历史口径）：起始页「单机游戏」置 `GameStateData.single_player=true`，选卡页隐藏「局域网联机」按钮；2026-12-01 上半轮曾统一为按钮/状态行始终显示，随后按用户要求改为单机入口隐藏联机按钮/状态行、好友对决才显示「联机设置」，`single_player` 保持删除。
> - 2026-11-30 联机动画同步（无规则/数值改动）：主机随机后把新骰值与 `anim/anim_ids/anim_idx/anim_quick` 一并下发；主客两端都按同一批 `die.id` 播放 3D 投骰/重投/曜彩动画（主机也播放客机阶段的投骰），联机动画当时用 `DiceRoll.roll(..., sync=true)` 按稳定 id/点数/顺序生成同一段翻滚轨迹（无随机种子通道，单机/起始页仍用 Crypto 随机翻滚；**2026-12-05 起改为**主机 Crypto 生成 `anim_params` 随快照下发，见顶部同日条）；客机由 `_run_lan_view()` 串行队列播放并在动画/ACK 前锁输入；提交快照带 `committer`，对手提交时两端都显示 0.9 秒敌方合计。另加客机战斗场景就绪握手 `BATTLE_READY`（主机收到后才开第一轮）与终局结果延迟收面板（先播完排队动画）；临时双进程真实对局探针逐段核对 `round/phase/die ids` 一致（16/16、5/5 两局，含 reroll/yaocai），探针已删除。
> - 2026-11-30 代码优化与稳定性复查（无规则/数值改动）：`Battle` 抽出 `_make_player_base()`，`restore_snapshot()` 不再为每份快照创建一批立即丢弃的 Die，并拒绝同玩家/跨玩家重复骰 id、重复选骰与选择对方骰（`lan_state` 81 项）；`LanSession` 统一连接/握手看门狗（客机 20 秒未完成 HELLO_ACK、主机侧 15 秒未收到 HELLO），起始页删除本地计时器、选卡页也获得同样超时，沉默连接不再永久占住客机位；`start_ui` 修图例/提示文字拦截骰盘点击、12 个刻度共用网格/材质、失败处理去重；`battle_ui` 修客机先手时主机把本回合敌方骰标成“上回合”、`active<0` 时清理排队阶段、拒绝重复 die_ids、动作队列上限 64、断线后不再 round_close/等满演出；`select_ui` 在 START 切场景期间禁止“断开联机”。
> - 2026-11-30 起始界面：新增主场景 `scenes/start.tscn` + `scripts/ui/start_ui.gd`；左侧 3D 骰盘复用 `DiceRoll`/`DieVisuals`（2 顶刊论文 + 2 六面 + 1 八面，点击重投；`DiceRoll.roll` 新增可选 `spread`，战斗默认 1.0），右侧单机/好友对决；好友对决浮层建立 `LanSession`，连接成功切选卡页由 `select_ui` 接管大厅（后续已统一为选卡页浮层，起始页不再建会话）；主机地址文案抽到 `LanUi.host_addresses_text()`；新增 `tests/ui_start.gd`。同日 LAN 复查修复：主机 commit 分胜负后仍 settle/round_close（战绩回合数不再少 1）、阶段前清结算大字、客机新回合清本地高亮、`restore_snapshot` 两阶段校验保证坏快照不污染 Die、去掉重复 commit 快照；客机按快照 meta 显示横幅/结算大字、未投掷骰隐藏贴面数字、起始页加入 20 秒握手超时；`lan_state` 增至 66 项。无规则/数值改动。
> - 2026-11-28 测试代码瘦身：`ui_play`/`ui_stress`/`shot` 共用 `ui_driver.gd` 假人操作，`soak`/`fuzz_actions` 共用 `test_lcg.gd`；`ui_play` 加 `time_scale=10`（约 97s → 5–10s）；`ui_stress` 默认改为 10 局 + 50 次往返、`time_scale=60`（约 35s，深度 30/100 可传参）；删除临时 `debug1.gd`。默认链与深度 30/100 均验证通过，无规则/数值改动。
> - 2026-11-28 第七轮复查：独立只读代理审计核心/UI；修使用曜彩后清空已选骰（`_on_yc_use` 不再 `_sel.clear()`，`ui_smoke` 回归）、效果显示自动关闭（`_close_glossary()` 在确认/重投/使用曜彩/打开曜彩弹窗/进入战绩页时调用，修终局遮挡）、`KEYWORDS["力量"]` 补回 DESIGN §3 末句；pool 缺键、命定截断、round_le phase、sum_ge 加成健壮性；无规则/数值改动。
> - 2026-11-27 第六轮复查微优化：修状态栏力量「（下回合）」标记只看第一层的问题（地球永久力量 + 理实积淀临时力量混合时漏标，改为遍历任意层），`ui_smoke` 加断言；`_sync_dice_row` 每帧预计算 `_hint_passives` 传给 `_die_lit_fx` 复用；`DieView.set_selected()` 去掉重复 `arm_render`（材质切换已补帧）。无规则/数值改动。
> - 2026-11-27 第三轮：代码审查与去重（3 处修复 + 共享助手），keywords 1207；详见 `DESIGN.md` §10 同日第三轮。
> - 2026-11-27 选中骰高光：`DieVisuals.selected_material_for()`（粗糙度 0.50、镜面 0.40、自发光 +0.05）+ `DieView._apply_material()` 切换材质；未选中骰/演出骰不变。
> - 2026-11-27 骰下提示两态：取消面数标注；普通骰只列可能效果——未选中浅色、确定会生效金色（对子类选中对子即金且只金对子骰，全偶数/全相同/全为某值须选满才金）；网安/工程不逐骰标注，地球只标全 6 的力量×100%+治愈，生命不屈用后不显示；`_die_lit_fx()` 逐骰判定归属。
> - 2026-11-27 提示逻辑去重（无行为变化）：`_sel_ready()`/`_hint_passives()`/`_yaocai_face_fx()`/`_fx_hint_ok()` 各收敛为单一实现，浅色提示与金色加深共用；`_die_fx_hints()` 预计算提示被动并复用求值 ctx。
> - 2026-11-27 开局黑块修复：敌方信息条首帧不再按未布局的 `fit_content` 最小高度撑高（先判 `enemy_passive.size.x >= INFO_LAYOUT_MIN_W`，否则用空条高度），修第一回合投骰期间屏幕中部大黑块。
> - 2026-11-27 第四轮复查收口：核心/UI/测试复查无新增可复现 bug；布局判据常量化、`ui_smoke` 假玩家块恢复真实 `_phase/_need/_sel`；验证链全绿（keywords 1207、ui_play、soak 2000、fuzz 20000、ui_stress、shot）。
> - 2026-11-27 第五轮冗余合并 + 官方滚动替换：金色常量收敛到 `GlossaryPanel.GOLD`；`ui_smoke._fake_player()` 与 `shot._fast_forward()` 合并重复样板；经用户批准，`GlossaryPanel._scroll_to()` 改用官方 `ScrollContainer.ensure_control_visible()`（6 帧重试等布局完成，末行贴底完整显示；`ui_smoke` 增末行矩形完全可见断言，临时探针目检首/末行后已删除）；`Geometry3D` 凸包仅点集、不适用。
> - 2026-11-27 第二轮：`DieVisuals` 倾角按骰型拆分（d4 -28°、d6 -14°、d8 -8°、d12 -18°）；`battle.tscn` 新增中心 `SelSum` 蓝圈，`battle_ui._update_sel_sum()` 实时求和（敌方提交后显示 0.9s）。
> - 2026-11-27 骰顶裁切修复：`DieVisuals.display_bounds()` + `DieView._apply_rest()` 自动居中/适配；d8 主色 `#FDB26B`。
> - 2026-11-26 第五轮 UI 微调：选中金边加粗、DiceTip 上提、敌方骰块外移并改 5 列 Grid（第 6 颗换行），无规则/数值改动。
> - 2026-11-26 3D 骰外观重做 + 同日第二轮（对手骰行移入信息栏，已于第五轮外移）+ 同日第四轮（选骰静态视图改为结果面朝玩家、按骰型上仰 + 正交镜头，取代 62° 顶面方案）。
> - 2026-11-25 方向调整（云存储暂停，稳定性→LAN→AI→美术）与稳定性两轮（测试骨架、幂等守卫）。
> - 2026-11-17 界面打磨三轮；更早见 `DESIGN.md` §10。
>
> 规则细节以 `DESIGN.md` 为准，数值以 `参考素材/角色，骰子参数.xlsx` 为准；本文件负责「背景、约定、架构、代码索引、进度、坑」。
> 只想知道「改某功能去哪个文件」→ 直接看 §5.1 代码索引；只想知道「别踩什么雷」→ §2 约定 + §8 坑。

## 1. 项目是什么

- 用户自研骰子对战游戏 **科大战力党**（Godot 4.7，GDScript），借鉴《崩坏：星穹铁道》「上骰了！战力党！」玩法，角色为科大院系。
- 1v1 攻防：双方按攻击/防御等级选骰，点数和比大小扣血，关键词（攻击等级/防御等级/连击/洞穿/反击/骇入/力场/荆棘/中毒/韧性/力量/不屈/跃升/瞬伤/虹吸/治愈/升级/命定）与角色被动、曜彩骰面效果叠加。
- v1 范围：单机 PVE（贪心 AI）+ 局域网 1v1（手动 IPv4/IPv6）、12 角色、11 曜彩骰、2D 界面 + 投骰、选骰与敌方骰子 3D。后期天气模块。
- **当前状态（2026-12-06）**：开场过场（自动跳转）→ 起始页（左侧可点击 3D 骰盘 + 右侧单机/好友对决）→ 两种模式共用选卡页（单机隐藏联机入口，好友对决自动打开联机浮层）→ 单机 PVE（含「单挑中科大」与通关彩蛋「AI自动对战」）/ 局域网 1v1 → 统一战绩页；Night-Lab 视觉、先手硬币、骰子出现粒子、3D 投骰/拖拽选骰/暂停/完整战报/曜彩只读页均已就位；P3 AI 强化、联机画面与 PVE 对齐、暂停与第三轮稳定性/联机加固已完成，验证链全绿，待用户双窗/两台机与视觉实玩验收。LAN 自动发现暂缓，仅手动 IPv4/IPv6 + UDP 42420。
- 2026-11-26 完成代码整理轮与 3D 骰外观重做：共享按钮样式、骰体装配、骰行池化、阶段被动过滤；数字贴面、全不透明、精确正多面体、选骰静态视图「结果面朝玩家 + 按骰型上仰」（正交镜头 size 2.0）；同日第五轮把选中金边加粗（壳层 1.10）、DiceTip 上提、敌方骰块移到信息条框外名字正下方（96×132、Grid 5 列、第 6 颗换行）。2026-11-27 修复骰顶裁切（投影包围盒居中 + 按骰型放大正交 size），八面骰主色改 #FDB26B；同日第二轮按反馈把 d8 倾角压到 -8°（正视）、d6 减到 -14°，并在页面中心加入双方选骰合计蓝圈；同日第三至六轮全量代码审查与去重/收口（3 处修复 + 提示与力量标注微优化，keywords 1207）；2026-11-28 第七轮修交互与数据健壮性（使用曜彩保留已选骰、效果显示自动关闭、pool/命定/round_le/sum_ge 兜底，无规则/数值改动）。待用户开窗确认手感。
- 2026-11-25 完成稳定性两轮（测试骨架 + 同回合 API 幂等守卫）；2026-11-30 完成局域网 1v1（M1–M4，自动发现暂缓），待双窗/两台机实玩验收；2026-12-01 合入 Night-Lab 视觉（开场/选卡/战斗皮肤/BGM），待用户验收；**2026-12-05 完成 P3 AI 强化**（7 院参考 + 后补五院/防御 + 期望值重投 + `tests/ai.gd` 55 项），待用户实玩体验；同日单挑战绩页增加「已击败 N 个敌人」并在通关后提供「AI自动对战」随机双学院表演赛（`tests/exhibition.gd`），新增战斗暂停（单机冻结/联机双方同步，`tests/pause.gd`），均待用户实玩验收；2026-12-05 完成第三轮代码稳定性/联机加固与小性能优化（结算屏障/快照语义校验/坏快照断线/暂停与提交合计收口），全链 + soak/fuzz/ui_stress + shot 九图 + 双进程 ENet 探针通过；下一阶段 **P4 美术收尾**。详见 §7 与 `DESIGN.md` §11。

## 2. 协作约定（必须遵守）

- **用户是设计师，拥有全部数值所有权**：`参考素材/角色，骰子参数.xlsx` 是数值唯一依据；改任何数值必须先列方案给用户批准，批准后同步改 xlsx 与 `gamedata.gd`。
- **不做平衡调整**：机制与数值对齐米哈游官方版本（用户 2026-10-11 确认），离群值仅记录不处理；sim（随机曜彩）定位为回归监控。已知离群（2026-11-11 复核）：信息 83.3%、核科学 75.0%、工程 76.5% 偏高，数学 14.4% 偏低（管理 67.4% 仍在历史区间；Crypto 无种子，逐次波动可达数个百分点；核科学经骰池对齐官方三月七后由 ~92-98% 回落）。
- **严格按用户指令执行**：用户给的命令/exe 名/流程照原样用；不要因自己探测失败就宣称工具不可用。
- **改完代码必须无头验证再汇报**（命令见 §6）；无法验证时要明说，不得暗示成功。
- **规则空白不擅自定**：遇到参考素材与文档都没定义的情形（例：被击倒方是否还触发「受到伤害」被动），先查 `DESIGN.md` §9 已定约定 / §10 决策日志；查不到就把方案与影响列给用户裁决，批准后改代码并回写 §9/§10。
- **外部结论一律复核**：第三方审计报告、网络抓取资料（如曾出现的《银河战力党-官方资料汇编.md》，用户明示可能有误、且已不在仓库）必须先对代码与 xlsx 核实再采信。2026-10-15 一份外部审计报告声称"已有裁决"，经查 DESIGN/keywords 无实据，按未定义规则重新报裁决。
- **git 由用户主导**：仓库已跟踪（分支以仓库当前状态为准，`.gitignore` 为 Godot 4 标准模板）；git 提交与仓库状态由用户全权负责，AI 不执行 git 操作、不跟踪不汇报 git 状态，也不擅自改 `.gitignore`（用户 2026-10-16 指示）。
- **xlsx 数值表**：默认只读（Python zipfile 解 XML）；确需写入时先取得用户批准并备份（历史上写 sheet2 B 列前已备份 `_xlsx/original-backup.xlsx`）。
- 用户反馈逐条落实，并追加记录到 `DESIGN.md` §10 决策日志 / §11 进度（用户要求所有意见与进度都进文档）。
- 用户用中文交流；交付物偏好：xlsx、截图、mp4 作为规格输入，需要真实解析（xlsx 用 Python zipfile 解 XML；截图用 Read 看图）。

## 3. 环境事实（Windows）

- Godot 4.7.2 在 PATH，**exe 全名** `Godot_v4.7.2-stable_win64.exe`（不要简写成 godot）。
- 新增 `class_name` 脚本后，先跑 `--headless --path game --import` 刷新全局类缓存，否则 `-s` 脚本解析报 "Identifier not declared"。
- `-s` 无头模式**不注册 autoload** → 跨场景状态用静态类 `GameStateData`，不用 autoload。
- Godot 4.7 的 Crypto 随机方法名是 `generate_random_bytes`（不是 get_random_bytes）；`CryptoRandomNumberGenerator` 类不存在于该构建。
- 随机数必须走 Crypto（用户公平性要求），`GameRng` 无种子通道。
- Excel 打开着 xlsx 时（存在 `~$...xlsx` 锁文件）替换文件报 WinError 5 → 先请用户关 Excel。
- Python 3.13 可用于 xlsx zip 内 XML 修改；ffmpeg 在 `D:\App files\ffmpeg-n8.1.2-win64-gpl-8.1\bin`（抽帧看视频/截图用）。

## 4. 权威资料清单（项目根 `D:\warrior party\`，与磁盘实际文件一一对应）

| 文件 | 内容 |
|---|---|
| `AGENTS.md` | 跨工具智能体交接入口：任何 AI 编程工具打开本项目先读它，内含硬规则、命令速查、常见任务菜谱 |
| `CONTEXT.md` | 本文件 |
| `DESIGN.md` | **规则权威**：冻结规则全文 + §5.1 数据驱动合法取值 + §10 决策日志 + §11 进度待办（改规则先改它） |
| `README.md` | 目录结构说明：根目录、`参考素材/` 与 game/ 每个文件/文件夹的用途登记、维护约定 |
| `GODOT_GUIDE.md` | 本机 Godot 4.7.2 使用手册：启动方式、无头验证与期望输出、截图自检、临时探针规范、API 踩坑、排错表 |
| `参考素材/角色，骰子参数.xlsx` | **数值权威**：sheet1 角色属性（12 行）、sheet2 骰子属性（11 曜彩骰，B 列面表已录入）。默认只读 |
| `参考素材/科大战力党-构思.txt` | 用户原始构思（Godot、Crypto 随机、2D+投骰3D、贪心 PVE、中期局域网、后期天气） |
| `参考素材/原作截图/*.png` | 原作战斗界面截图 5 张（进攻方选骰子 / 进攻方使用曜彩骰时 / 防御时显示界面 / 未选中时显示可能的效果 / 选中时高亮显示获得效果）——布局、曜彩弹窗、防御展示与逐骰效果标注的对照依据 |
| `参考素材/效果/page1~4.jpg` | 官方关键词解释截图 15 条（游戏内共 18 条，另 3 条用户补充，全文见 DESIGN §3） |
| `参考素材/曜彩骰定义/*.jpg` | 11 张曜彩骰面表与使用条件截图，gamedata 面表录入依据；**文件名仍为旧曜彩名**（只读素材，用户决定不改），新名对照见 README |
| `LICENSE` | GNU GPL v3 |
| `.gitignore` | Godot 4 标准模板（`.godot/`、`*.exe`、导出产物、`*.tmp` 等）；**未忽略 Excel 锁文件 `~$*.xlsx`** |
| `game/` | Godot 4.7.2 工程（可执行内容全在这里），结构见 §5 |
| `_frames/` | scratch：原作录屏抽帧 `ex1_*.jpg`(8)/`ex2_*.jpg`(14)（**唯一动态参考，勿删**）、shot.gd 输出的 `shot_*.png`(9)（覆盖生成；含 `shot_roll.png` 投骰瞬间、`shot_dice_selected.png` 与 `shot_log.png`）；历史探针图已清理（2026-10-24） |
| `_xlsx/` | scratch：**仅存 `original-backup.xlsx`**（写 B 列前的原表备份，永久保留，勿删）；解包产物与解析记录已清理（2026-10-24） |

> 已不在仓库但文档里可能还被提到的：`示例1.mp4` / `示例2.mp4`（原作参考录屏，已移除，仅存 `_frames/ex*_*.jpg` 抽帧）；`银河战力党-官方资料汇编.md`（网络抓取件，用户明示可能有误、非权威，xlsx 优先）。
> 出现 `参考素材/~$角色，骰子参数.xlsx` 表示用户 Excel 正开着该表：此时替换 xlsx 会报 WinError 5，且不要把它提交进 git。

## 5. 代码架构（`game/`）

```
game/
  project.godot            主场景 scenes/opening.tscn（开场）；全局主题 theme.tres（默认字号32）；
                           [display] 基准 1920×1080 + canvas_items 拉伸 + aspect=expand
  theme.tres               全局 GUI 主题（解决字体过小）
  assets/                  Night-Lab 视觉素材（2026-12-01 从 gameplus 合入；源目录已删除）
    intro/                 110 张 intro_*.jpg（开场原片 24fps）+ 162 张 loop_*.jpg（骰子循环 24fps）
                           + intro_audio.wav；总计约 32MB，勿删
    audio/                 bgm_select.wav / bgm_battle.wav（选卡/战斗 BGM，全曲循环）
    ui/                    bg_lab_night.png（选卡/战斗静态背景，1792×988）
  scripts/core/
    die.gd                 Die：sides/value/yaocai/face；升级链 d4→d6→d8→d12
    gamedata.gd            12 角色 + 11 曜彩骰面表/使用条件（纯数据，照 xlsx 录入；
                           intro 字段 = Excel 介绍原文，界面展示不得简写）
    game_rng.gd            GameRng：仅 Crypto.generate_random_bytes
    battle.gd              Battle：分步回合 API（见下）；结算时序与关键词实现（跃升/骇入先改点
                           再求和、并列目标随机取；地球「攻击后」在攻击结算后、中毒前生效，不参与本次伤害；
                           多来源连击按 combo_count 逐段结算；do_reroll 强制带命定骰并返回实际集合）；
                           damage()/heal() 对 HP≤0 目标返回并钳 HP≥0，
                           damage() 写 hits 逐笔掉血事件、heal() 写 heals 逐笔回血事件；KO 后所有效果停止（逐迭代/逐效果 winner 守卫）
    ai.gd                  AIController：通用枚举选骰贪心（_trigger_bonus 条件口径与 eval_cond 一致；
                           不屈一次性已用不再估值）+ 2026-12-05 的物理/化学/地球/数学/少年班专属攻击，物理按两段伤害精确估值；其余角色通用评分。补全全角色防御
                           （_special_defense_selection/_max_defense）与期望值重投 _generic_reroll
                           （信息/核科学低于期望，物理/工程/生命/网安/AI/管理更激进）；
                           choose_reroll 返回勾选数组（核心层会补命定骰）
    driver.gd              Driver：同步编排（模拟用）run_round/run_game；攻方 commit 致死后跳过阵亡方防御阶段
    game_state.gd          GameStateData：静态变量 char_id/yc_name（跨场景）、gauntlet_*（单挑中科大进度）、
                           exhibition_active（通关彩蛋一次性标记，战斗页读取后消费）、
                           gauntlet_is_valid（角色/曜彩/顺序/下标/胜场一致性校验）
  scripts/net/
    lan_protocol.gd        局域网协议常量/校验：VERSION=4（动作包含 round；大厅 READY/COUNTDOWN；战斗内 SELECTION 实时选骰预览；旧客机握手拒绝）、UDP 42420、昵称 1–16、IPv4/IPv6（去 []；
                           拒绝 %zone，ENet 无法建连）、选角合法性、动作类型、valid_action/action_seq（seq/type/phase/round/die_ids 结构校验、
                           坏动作安全回 ACK）、预览 id 过滤、单包 64 KiB 上限
    lan_session.gd         ENetMultiplayerPeer 会话（Node，挂 /root/LanSession，非 autoload；静态 current）：
                           主机/客机握手（客机 20 秒未完成 HELLO_ACK、主机侧 15 秒未收到 HELLO 即断开释放客机位）、
                           昵称、选角大厅、START、客机战斗场景就绪 BATTLE_READY、动作意图、快照 revision、RESULT、
                           断线判负、会话比分、再来一局；主机 set_bind_ip("*") 双栈；client_lobby_ready
                           防 START 抢在客机 select 就绪前到达；latest_result/last_end_* 供场景加载前
                           已到达的结果补放；close_session 先从 /root 摘除再 queue_free（固定 RPC 路径）；
                           断线判负后 _shutdown_peer 关闭 ENet，不保留监听；reset/close 先置 _ended；
                           客户端各 RPC 有结束态守卫
  scripts/ui/
    opening.gd             开场（主场景 scenes/opening.tscn）：INTRO_FMT=assets/intro/ 110 帧原片 24fps
                           + 4.18s 白光，4.54s 自动淡黑切 start.tscn；原片挂轻度调色 shader
                           （INTRO_GRADE_CODE：降霓虹饱和/提对比/压高光，2026-12-02 用户裁决回退原片）；
                           没有开始按钮/透明点击层/开场 BGM，也不加载 162 帧循环；
                           无头模式跳过纹理/音轨但保留时间轴（ui_start 验证自动跳转）
    start_ui.gd            起始页（scenes/start.tscn，Night-Lab 统一）：Bg(bg_lab_night)+BgDim+Atmosphere 背景
                           （不再自绘霓虹竞技场）+ 左侧 3D 骰盘（钢质圆台/青钢环/玻璃面板）+ 右侧模式卡
                           （单机琥珀主操作/好友青描边+小方片徽章）+ 右下版本标签；
                           骰盘固定 2 顶刊论文（6面99）+2 普通六面+1 普通八面，进入自动投一次、点击重投；
                           复用 DiceRoll/DieVisuals，TRAY_SPREAD=2.1 放大起始页镜头/摆位，屏幕骰子约
                           战斗页 128×150 大小；「单机游戏」与「好友对决」都切同一个 select.tscn，
                           后者只置 GameStateData.lan_prompt；起始页不建 LanSession、不维护联机浮层
    lan_ui.gd              LanUi：选卡页联机浮层的主机地址文案（按 IP.get_local_interfaces()
                           逐网卡列出 IPv4/公网 IPv6 2000::/3，VPN/ULA/链路本地单列；去重/过滤
                           loopback/APIPA），纯展示无 RPC
    select_ui.gd           选卡 Night-Lab 重设计（单机/联机同一版式）：运行时生成 4 列角色卡
                           （296×234，院系色条/徽章 54/角色名 20、长名 16/生命值、攻击等级、防御等级
                           16+22；「已选」角标在卡片底部属性条下方）与 3 列曜彩按钮
                           （44px 高/6px 行距、字 20，11 枚 4 行全部可见）；右侧 578px 曜彩/出战信息面板（无「出战确认」标题）；
                           信息栏显示骰池构成与 Excel 原文介绍；少年班显示「攻?」；主操作按钮琥珀启用态
                           （_style_primary），联机按钮青色描边（_style_outline），角色卡/曜彩按钮
                           选中态与推荐星标由 _apply_card_style/_apply_dice_style 统一；
                           单机入口隐藏联机按钮/状态行、按钮为「开始对局」；好友对决进入联机模式才显示
                           「联机设置」与准备状态；唯一联机浮层（昵称/IP/作为主机/加入/关闭/状态/
                           各网卡 IPv4+公网 IPv6；好友对决进入时自动打开，Esc 关闭）；联机按钮为
                           「准备/取消准备/准备完成」，双方准备后中央 3 秒倒计时再开局，准备期间锁定
                           选角；左上角「返回」结束会话回 start.tscn；`_ready` 消费 lan_prompt、绑定
                           已有会话并 enter_lobby，补查已结束会话，START 负载校验角色/曜彩（失败走
                           _lan_start_failed）
    ambient_bg.gd          战斗页动态背景：loop_*.jpg 顶部 515/659 区域，24fps 乒乓（2*162-2 周期），
                           线程预取 ±12 帧、常驻约 30 张；按 cover 顶部对齐铺满，父节点裁切；
                           循环纹理挂色彩分级+轻微景深 shader（提对比/降饱和/冷调+5-tap 模糊）让背景退后；
                           无头模式跳过纹理加载与 shader
    battle_atmosphere.gd   程序化氛围层（战斗/选卡共用，2026-12-02 视觉方向 A）：blend_add canvas shader 的
                           渐变天幕+4 个漂移光斑+稀疏尘粒（TIME 驱动，无每帧脚本开销）；暗角呼吸 tween 作用于
                           同场景 Vignette（选卡无该节点自动跳过）；节点位于 BgDim 之上、Vignette 之下；
                           mouse_filter=IGNORE；无头 visible=false 跳过 shader
    bgm.gd                 选卡/战斗 BGM：给 AudioStreamWAV 设全曲 LOOP_FORWARD 后 play()；
                           无头模式跳过 play()（dummy 音频驱动退出会泄漏 playback）
    battle_skin.gd         战绩面板显示时覆盖 Night-Lab 深色玻璃 StyleBox（battle_ui._show_summary
                           自身写死中性灰样式，Skin 在 visibility_changed 时再覆盖）
    button_styles.gd       ButtonStyles：战斗页按钮样式（选卡页 Night-Lab 样式已改为 select_ui 内
                           _style_primary/_style_outline/_apply_card_style/_apply_dice_style，但
                           ButtonStyles.TEXT_DIS 仍被复用）
    battle_ui.gd           战斗界面：人类=玩家0 异步编排；布局分区见 battle.tscn；
                           命定自动锁定；升序排骰；选中即重投（可选任意颗至全部，重投有 3D 短版翻滚）；
                           结算分行显示；扣血闪红+飘字；效果文案中文映射；曜彩六面表弹窗
                           （开关式，不可用时按钮副行与弹窗内明示中文原因）；信息条名字右侧
                           攻/防等级角标与状态栏（荆棘待结算/力场/不屈/中毒/力量/跃升）；
                           选骰效果预览（已选触发金色汇总行＋逐骰点数下方金色效果标注，
                           少年班/计数类/与骰值无关条件不标注）；
                           确认按钮整合 已选/需选 计数；
                           敌方提交选骰后骰子网格只显示其所选骰 + 「总计 N」；
                           攻方选骰期间敌方行显示守方上回合投出的骰子；
                           曜彩骰按钮底部标注当前面技能（金色有技能/灰色无效果）；
                           曜彩六面表卡片（_make_face_cell，3×2 点数+效果，_fit_yc_popup 窄窗降列）；
                           双方 HP 进度条（#E9517D，refresh 同步）；
                           血量反馈（_flush_hp_events/_damage_feedback/_heal_feedback，主伤害/连击/反击/瞬伤/荆棘/中毒统一红字、回血蓝字）；
                           骰型配色（4 天蓝/6 紫/8 橙/12 与曜彩近黑+蓝紫，3D 材质由 DieVisuals 统一生成）；
                           效果显示弹窗（glossary.gd，原关键词图鉴；效果名点击展开，
                           列表可滚动查看全部 18 条并高亮/定位到所点效果）；
                           终局战绩汇总页（伤害与触发统计，battle.gd stats 支撑）；
                           曜彩骰 3D 演出（_animate_yaocai，演出期间锁输入）；
                           攻/防等级徽章随 refresh() 更新（_refresh_badges/_def_level_shown）；
                           选骰界面 3D 化：候选骰/敌方骰为 DieView 对象池（_die_views/_enemy_views），
                           _obtain_view/_prune_views 统一创建/复用/清理，_sync_dice_row/_sync_enemy_row 按 Die 增量刷新、
                           不重建 SubViewport；_phase_passives 统一「当前阶段生效被动」过滤；
                           投骰/重投/曜彩演出期间隐藏对应骰行，避免静态骰提前露点
                           LAN 分支：主机 _run_lan_host() 跑权威回合；客机 _run_lan_view() 只恢复快照；
                           开局三种模式同画面：_play_coin_intro() 硬币（主机发 coin 快照，客机 _lan_play_coin() 排队播放；
                           硬币期间 _coin_hides_dice() 压住骰行）→ _open_round_ui() 骰子出现特效（round_open 带 appear_fx）→ 攻击方掷骰；
                           阶段横幅统一 _phase_banner()（你/敌方）；
                           快照 meta 的 anim/anim_ids/anim_idx/anim_quick/anim_params 让两端按同一批 die.id 与同一组
                           主机 Crypto 随机翻滚参数（DiceRoll.random_params/valid_params）播放投骰/重投/曜彩，
                           客机 _lan_anim_queue 串行播放并在动画/ACK 前锁输入；客机 UI 就绪发 BATTLE_READY，
                           主机收到才开第一轮；客机收到 RESULT 先播完排队动画再收战绩面板（断线/异常立即停）；
                           客机动作只发 use_yaocai/reroll/commit（协议 v5：动作带 round、大厅 READY + 3 秒倒计时、战斗内 SELECTION 实时选骰预览、PAUSE/PAUSE_READY/PAUSE_STATE 双方同步暂停；选角校验要求有曜彩角色必须带曜彩；主机按 round/phase 拒绝迟到包）；60 秒真实时间超时（暂停期间冻结）；终局会话比分 + 再来一局
                           单挑中科大：_setup_gauntlet_battle 只信 gauntlet_char_id/yc_name，对手取 gauntlet_current_opponent、AI 曜彩取 yc_reco；_mode_label 三行显示场次/我方/敌方；_gauntlet_summary_data 单场只记一次胜负，状态失效时降级只可返回；_summary_text 表格前显示「当前已击败 N 个敌人（共 M 个学院）」；_setup_gauntlet_summary_buttons 胜场「下一场」、失败/通关「重新挑战」、通关额外显示「AI自动对战」；_on_gauntlet_rematch 切场景失败回滚 index/wins/flags；彩蛋走 _setup_exhibition_battle（随机双学院 + yc_reco）、_exhibition_mode、_ai_preview_idx（0/1 双方逐颗预览）、_on_exhibition/_start_exhibition_scene，结束后「再来一场」重抽
    glossary.gd            GlossaryPanel：效果显示弹窗（18 条定义照录 DESIGN §3 / GameData.KEYWORDS；
                           列表可滚动，打开时高亮并定位到所点效果，行可点击切换高亮；
                           _fit_to_viewport 窄窗按边距收窄）
    coin_visuals.gd        先手硬币几何/材质（CoinVisuals 静态类）：红面金剑=先手、蓝面金盾=后手；
                           两面贴图 assets/ui/coin_face_first/second.png（ImageGen 绘制，UV 取内切圆）+ 金色边圈/立体外圈 Bezel +
                           展示台/青钢环；几何/材质/贴图静态缓存；gl_compatibility 下低金属度+贴图自发光保金色
    coin_flip.gd           先手硬币演出（Control + SubViewport 3D）：全屏压暗、淡入/下沉蓄力/2 圈（SINE 缓动）/双回弹/落定缩放与光晕，
                           文字层参照原作「硬币显示」：顶部常驻小标题「投掷硬币」，落定后弹出大字「先手」（金）/「后手」（冰蓝）
                           `result_label` 与深色胶囊副标题「由您先发起攻击 / 由对手先发起攻击」，停留 2s 再淡出；
                           可选 `result_text`/`hint_text` 覆盖（AI 自动对战用「蓝方先手/红方先手」与「由蓝方/红方先发起攻击」，默认空保持原文案）；
                           show_face(face)、play(face,auto_hide,speed)、await play_and_wait(...)、landed/closed 信号；
                           battle_ui._play_coin_intro() 在单机/联机主机/联机客机开局前按已抽出的 attacker 播放，仅视觉揭示；
                           联机：主机等客机 BATTLE_READY 后发 coin 快照再开播，客机 _lan_play_coin() 排队播放，
                           两端各按本地视角显示先手/后手（客机视图置换后 attacker 同样换位）
    dice_appear_fx.gd      骰子出现特效（DiceAppearFx 静态类）：金色光雾从 3D 骰子后方亮起 → 34 颗金色粒子迸散 →
                           光雾淡出、骰子本体淡入；单颗 0.62s、同行 0.04s 依次触发；只在开局骰子首次出现时对双方骰行各播一行，
                           首回合按 row_duration() 动态等待后再掷骰；隐藏视图跳过、按 get_index() 左→右排序；
                           联机：主机 round_open 快照带 appear_fx，客机 _lan_queue_appear_fx()/_lan_play_appear_fx()
                           排队播同一套特效；特效提前移除时 tree_exiting 复位 SubViewportContainer.modulate.a
    dice_roll.gd           投骰 3D 演出（SubViewport 透明背景，普通投骰约 2.3s、重投 quick 约 1.3s；
                           真骰型 d4 正四面体/d6 立方/d8 正八面体/d12 正十二面体 + 曜彩立方，
                           d6/曜彩用官方 BoxMesh，其余用精确正多面体 ArrayMesh；每个面挂贴面 Label3D，
                           翻滚后停在所掷点数面；镜头按骰数推近；roll(dice_a, dice_b, quick, spread, params)，spread 可选放大镜头/摆位，
                           params 为每颗骰 6 个整数的翻滚参数（单机留空→本机 Crypto 随机；联机主机 DiceRoll.random_params()
                           用专用 Crypto 生成并随快照 anim_params 下发，客机 DiceRoll.valid_params() 校验后照参数播放）；
                           起始页 TRAY_SPREAD=2.1（骰子约战斗页大小），战斗默认 1.0；
                           所在 SubViewport 空闲/停稳改为 UPDATE_ONCE（渲染一帧后自动转 DISABLED，保留最后一帧纹理，隐藏时不再每帧渲染）、
                           roll() 期间 UPDATE_ALWAYS；ui_start 断言三态切换；
                           几何/材质/刻字/灯光直接复用 DieVisuals 的静态缓存，本文件只做演出编排）
    die_visuals.gd         3D 骰几何/材质/刻字/停骰姿态（DieVisuals 静态类，按骰型静态缓存；
                           骰体全不透明、数字贴面、d4 逐面预旋转刻字；make_die_instance() 统一装配网格+逐面刻字；
                           dice_roll 与选中态静态骰共用同一套骰体）
    die_view.gd            DieView：单个骰子的静态 3D 视图（上部无边框 Button 内嵌 SubViewportContainer
                           与小 SubViewport（own_world_3d/透明/UPDATE_ONCE）+ 下部效果提示）；
                           选中金色/命定粉色不透明反壳描边（CULL_FRONT，无 additive 发光），悬停轻微放大；
                           静态视图结果面正对镜头，按骰型绕屏幕水平轴上仰（d4 -28°/d6 -14°/d8 -8°/d12 -18°），正交镜头 size 2.0，露出底面/侧面；普通 cell 128×150，敌方 cell 96×132（带提示）
  scenes/opening.tscn（开场，主场景）, start.tscn（起始页）, select.tscn（Night-Lab 选卡）, battle.tscn（Night-Lab 战斗）, coin_flip.tscn（先手硬币演出层）
  tests/
    sim.gd                 792 局 AI vs AI 回归监控模拟（随机曜彩）
    keywords.gd            关键词级断言测试：无 RNG 摆定骰面直接断言结算数值
                           （36 组场景 1207 断言，改核心结算必跑，应 pass=1207 fail=0）
    ui_driver.gd           ui_play/ui_stress/shot 共用的假人操作（曜彩 → 进攻期重投 → 选满/选一颗确认）
    ui_play.gd             无头假人：走人类 UI 全路径（含重投、曜彩使用；time_scale=10，约 5–10s）
    gauntlet.gd            单挑中科大回归：状态机/入口/对手顺序/满血/推荐曜彩/首回合 round 与 appear_fx/
                           每场「已击败 N 个敌人」/通关 AI自动对战按钮/下一场重播/失效降级
    exhibition.gd          通关彩蛋回归：随机双学院、双方 AI（无人类阶段）、蓝/红方预览与文案
                           （信息条/左侧轨道牌/所选块）、红先蓝后提交边角、完整一局、战绩页「AI 自动对战」与「再来一场」
    pause.gd               战斗暂停回归：左侧无 01/02、右上暂停键、1/4 屏面板、单机冻结/恢复、
                           联机等待对方继续的按钮状态
    lan_state.gd           LAN 快照/协议/会话单测（188 项）：Battle.snapshot/restore_snapshot 往返、Die 引用一致、
                           客机 view_idx=1 视图置换、非法版本/重复骰 id（同玩家/跨玩家）/重复选骰/选择对方骰/非法角色/骰面合法但玩家/ctx/attacker/winner 非法时不污染现有 Die、
                           昵称/IP/选角/64 KiB 校验、动作结构校验（seq/type/phase/round/die_ids）、
                           ctx flags 类型/未知键与 values/atk_value 类型、骰行深层字段类型、结果/大厅/START 版本与布尔字段类型、
                           断线计分、同帧重建固定节点名、连接失败前清角色、终局后断开不计分、
                           RESULT 比分优先采用主机 score（缺失/非法才按 winner 累加）、大厅主机掉线不判胜负、无客机不可开始、
                           重赛清空旧选角并保留比分、客机连接/主机握手看门狗状态机
    ui_start.gd             开场+起始页冒烟：主场景为 opening.tscn，播完自动切 Start（无 StartBtn）；
                           骰盘 2 顶刊+2 六面+1 八面、顶刊六面均 99、进入自动投/点击重投；
                           投骰 SubViewport 空闲/投骰/停稳三态（UPDATE_ONCE/ALWAYS/ONCE）；
                           好友对决切选卡并自动打开联机浮层、单机入口进同一选卡页且不自动打开；
                           期望 UI START OK
    ui_lan_anim.gd          客机快照动画回归：假客机会话 + 主机 Battle 快照，验证 anim 队列、骰行隐藏、
                           人类阶段等待 ACK 时播放重投、缺失 id 恢复、客机视图拖拽、终局先播完排队动画；期望 UI LAN ANIM OK
    ui_smoke.gd            场景实例化冒烟 + 效果显示/推荐曜彩/HP 条/窄窗弹窗/效果名中文映射/预期效果连击×N 断言
                           + 首回合防御方占位 1 + DiceRow 结构（点选切换/池化 id/命定锁定/逐骰提示精确性/敌方 96×132/敌方标题（含上回合）与总计/
                           选骰提示/确认按钮启用/状态栏独立行/战绩遮罩/布局 offset）（30 帧后检查）
    test_lcg.gd            soak/fuzz 共用的确定性动作选择 LCG（不是游戏随机数）
    ui_stress.gd           UI 压力：默认 10 局 + 50 次往返（time_scale=60，约 35s）；深度可传
                           --games=30 --cycles=100；lifecycle 模式可无头只跑往返
    shot.gd                布局截图自检（开窗跑，输出 _frames/shot_*.png 九张：选卡/战斗/选中骰/投骰瞬间/我方已选块/曜彩弹窗/效果显示/完整战报/战绩页；
                           等到人类首个可操作阶段（进攻或防御）直接截选中态；若人类首次操作前已分胜负则换一局；
                           投骰瞬间在真实 _animate_roll 演出中抓帧；战绩页由脚本自动打完真实对局后截图，不是手工摆数据）
```

**战斗界面布局（1080p 坐标，参照原作截图定稿）**：敌方信息条 x360 起、y24 起（左右 20/上下 8px 内边距；顶部留出放大后的敌方伤害飘字；名字/HP 文本/HP 进度条/曜彩行（双方曜彩名均可点击查看只读介绍）→ 被动 → 状态，只按内容收紧，不再包骰块）→ 敌方骰块在框外、名字正下方 x380（cell 96×132 = 3D 96×96 + 36px/13px 提示、不可点击；Grid 5 列、第 6 颗换行；来源标题在上、合计「总计 N」在骰行**下方**、28px，仅提交后显示；块宽上限 680，不越过居中横幅文字）→ 横幅 y252–312 / 预期效果 y318–368（居中）→ 中心选骰合计：唯一 `SelSum` 圆环 x±60、y −70..50（1080p；更高视口由 1920×1080 `Stage` 整层等比缩放/居中；只显示当前选骰方：我方蓝「我方骰子点数」/对方红「敌方骰子点数」；投骰/结算/终局隐藏）→ 结算 Big y380–560 → 回合数左中 → 投骰演出 RollView y380–680 居中透明 → 选骰提示 DiceTip y664–692（点击选择/取消 + 已选/需选，已上提避免贴骰顶）→ 骰子候选 DiceRow x±700、y720–870、separation 16（cell 128×150 = 上部 128×108 无边框 Button 内 3D 渲染区 + 下部 42px、16px 字号效果提示）→ 我方所选块 `PlayerDiceBlock` 右下：右缘 1540（=1920−380，与敌块镜像）、底缘 906（玩家条上沿 910 前 4px），合计「总计 N」在上、Grid 5 列 96×132、标题「我方所选」在下；提交后候选行隐藏、第 6 颗换行时块向上生长 → 日志 LogLine y872–910（单行显示最近事件，最多合并两条；点击打开完整战报 `LogView`：全屏遮罩 + 1200×760 居中面板 + 滚动列表）→ 玩家信息条 y910–1064（左右 20/上下 8px 内边距；名字/HP/曜彩行 → 被动 → 状态独立行，被动/状态 22px）→ 操作按钮右列固定 260px、x1620–1880、y560–1040（重投/曜彩长文案强制双行，避免按钮文本撑宽 VBox 向左扩展压住玩家信息栏；确认按已选/需选数启用）→ 曜彩弹窗右上 x1300–1880、y100–600（580×500，六面卡片 3×2；窄视口按 40px 边距收窄并降列）。效果显示基准 1000×820 居中、战绩面板 1040 宽×内容高度（300~520）居中（SummaryView 全屏 65% 黑色遮罩 + 不透明面板），窄视口均按边距收窄。选卡页为 Night-Lab 版式：4 列角色卡（296×234）+ 右侧 578px 曜彩/已选信息面板（曜彩 3 列 4 行、`YcScroll` 210px，无「出战确认」标题）；`CharScroll` 为 root 直系 ScrollContainer，不再套 CenterContainer。战斗 HUD 全部位于 1920×1080 `Stage` 内，窗口比例变化时由 `_fit_stage()` 整层等比缩放/居中；背景/暗角、`YcDim`/`YcPopup`、`LogView`、`SummaryView` 保持 root 直系并铺满窗口。**约束：每颗骰的 SubViewport 尺寸 = cell 渲染区（普通 128×108、敌方 96×96）；`DieView._apply_rest()` 按投影包围盒把骰子移到渲染区正中，并按 `max(2.0, max(bbox_h, bbox_w/aspect)/0.94)` 自动放大正交 size（d8 约 2.5），避免 d4/d8/d12 顶尖/边角被裁；改 cell 尺寸必须同步 SubViewport 与镜头。**

**Battle 分步 API（回合编排顺序，用户指定）**：
`round_open()`（清 sel、攻方重投=2）→ 每方阶段：`roll_phase(idx)`（**不预投**；未投掷普通骰 value=0、曜彩骰 face=-1，界面按 2026-12-01 用户口径显示占位「1」，核心不参与结算）→ 可选 `roll_yaocai(idx,phase)` → 攻方可 `do_reroll(idx, dice数组)` ×2（返回实际重投集合；命定骰会被强制加入）→ `commit_selection(idx,phase,sel)`（确认即锁定）→ 双方完成后 `settle()` → `round_close()`。
结算时序：瞬伤立即 → 结算开始荆棘 → 主伤害/连击/洞穿/反击 → 攻击后被动（地球力量设置/治愈，不参与本次伤害）→ 回合结算后中毒；每次扣血即查 HP，无平局。

### 5.1 代码索引（要改 X 去哪个函数）

> `core/` = `game/scripts/core/`，`ui/` = `game/scripts/ui/`。行号会变，故只给函数名（用 Grep 定位）。

| 想改 / 想查 | 位置 |
|---|---|
| 角色数值、被动、曜彩面表、关键词文本 | `core/gamedata.gd`（`CHARACTERS` / `YAOCAI` / `KEYWORDS`）；数值须先看 xlsx 与 DESIGN §4/§6 |
| 被动条件判定 | `core/battle.gd eval_cond()`（static 纯函数；AI `_trigger_bonus`、界面预期效果/逐骰提示都必须复用它；合法 `c.t` 见 DESIGN §5.1） |
| 被动 / 曜彩面效果执行 | `core/battle.gd apply_fx()`（合法 `fx.op` 见 DESIGN §5.1） |
| 攻/防等级与上限 | `battle.gd atk_eff() / def_eff() / selection_count() / pool_count()`；`atk_set`（工程）优先于 `atk_perm`，一律按普通骰数封顶 |
| 一回合的结算流程 | `battle.gd settle()`（顺序注释在函数上方）；改骰点的 `_apply_leap()` / `_apply_hacks()` 必须在求和之前，且受 `winner < 0` 守卫；地球「攻击后」在主伤害/连击/反击之后、中毒之前评估（`_ctx_a.atk_value` 已更新为最终攻击值） |
| 「受到伤害」被动 | `battle.gd _eval_on_damaged()`——仅 settle 的主伤害/每段连击后调用，均有 `winner < 0` 守卫 |
| 扣血 / 治疗 / 胜负判定 / 逐笔血量事件 / 战报 | `battle.gd damage()`（HP≤0 直接返回；钳 HP≥0、设 winner、写 stats（实际扣血）、向 `hits` 记 `{target, amount, kind}` 并写 `dmg dealer ... target ... amount ... kind ...` 战报，返回实际扣血）/ `heal(p,n,idx=-1,kind="heal")`（HP≤0 不复活；内部调用传明确索引，返回实际回血并向 `heals` 记 `{target, amount}` 与 `heal target ...` 战报）；`amount` 为扣血/回血前后差值（不屈/满血上限时与名义值不同）；战报统一走 `_append_log()`（空行过滤 + `LOG_MAX=200` 上限 + `log_seq` 递增） |
| 血量飘字 / 闪色 / HP 进度条 | `battle_ui.gd _flush_hp_events() / _flush_hp_stream() / _damage_feedback() / _heal_feedback() / _spawn_hp_float()`（在 `refresh()` 末尾消费 `hits`/`heals` 新增事件；伤害红 `-N`、回血蓝 `+N`；常规 52px、带来源 44px、敌方顶部 30px，寿命 1.4s，锚定 `%EnemyHpBar/%PlayerHpBar` 上方；单机/LAN 主机/LAN 客机共用）；HP 条样式 `_style_hp_bar()`，数值随 `refresh()` 同步 |
| 弹窗尺寸自适应 | `glossary.gd _fit_to_viewport()`（效果显示 1000×820 居中）、`battle_ui.gd _fit_yc_popup()`（曜彩 580×500 右缘 40，窄窗 3→2→1 列）、`_fit_sum_panel()`（战绩 1040 宽×内容高度 300~520 居中）与 `_fit_log_panel()`（完整战报 1200×760 居中，窄窗按边距收窄）；均接视口 `size_changed` |
| 曜彩可用性与中文原因 | `battle.gd yaocai_usable()` / `yaocai_reason()`（两者口径必须严格一致，keywords 有一致性断言） |
| 重投 / 命定锁定 | `battle.gd do_reroll()`（返回实际重投集合，命定骰强制加入）/ `is_mingding()` / `_enforce_mingding()`；人类/AI 重投动画必须用 `do_reroll()` 的返回值 |
| 结算横幅注记 | `battle_ui.gd _settle_notes()`（防御阶段跳过/commit 已分胜负/结算中 KO/力场/多段连击），由 `_round_ui()` 组装 |
| 回合收尾（buff 到期、曜彩消失、攻守互换、`round += 1`） | `battle.gd round_close()` |
| 战绩统计口径 | `battle.gd stats`（`dmg_dealt` / `dmg_taken` / `fx`），由 damage / apply_fx / roll_yaocai / do_reroll 写入；伤害按实际扣血累计（2026-11-10 起，与 hits/飘字/战绩统计同口径） |
| AI 选骰 / 重投 / 曜彩 | `core/ai.gd choose_selection() / choose_reroll() / choose_yaocai()`，组合枚举 `_combos() / combinations()`，被动估值 `_trigger_bonus()` 直接调用 `Battle.eval_cond()`（唯一条件实现）；2026-12-05 起 12 院攻击走 `_special_attack_selection()` → `_*_pick()`、防御走 `_special_defense_selection()` → `_nuclear_pick/_max_defense`、重投走 `_*_reroll()/_generic_reroll()`（依据只读参考 `参考素材/AI强化参考/`，详见 DESIGN §10）；只接收己方 `p` |
| 无头对局编排（sim 用） | `core/driver.gd run_round() / run_game()`（80 回合上限按 HP 判定） |
| 页面加载卡顿 / 启动预热 | `ui/opening.gd _WARM_BATTLE_UI/_WARM_SELECT_UI/_WARM_START_UI`（`preload` 常量，利用启动黑屏期预编译三个页面脚本）；实测编译后 `select.tscn`/`battle.tscn` 同步 load 约 5.5/10.9ms。`GlossaryPanel` 的 18 行关键词也改为首次 `open()` 构建（约 36ms），页面 `_ready` 选卡/战斗 83.6/48.1→60.7/30.7ms。不要改成 `load_threaded_request`：Godot 4.7.2 对非纹理资源 `load_threaded_get` 退出时会泄漏 1 个 RefCounted（纹理线程预取不泄漏，`use_sub_threads` 开关均如此） |
| 人类对局编排（异步） | `ui/battle_ui.gd _run() → _round_ui() → _phase_ui() / _ai_phase() / _human_phase()` |
| PVE AI 选骰演出 | `battle_ui.gd _ai_phase() → _ai_show_selection() / _ai_reveal_order() / _clear_ai_preview()` + `_ai_preview_dice`（纯 UI 预览，不写 `sel`/不入快照）；`_sync_enemy_row()` 按预览套人类同款金边、`_enemy_sum_now()` 让中心红色合计随点亮累加、`_clear_enemy_preview()` 同时清 LAN 预览。节奏常量 `AI_PICK_STEP/AI_REROLL_HOLD/AI_CONFIRM_HOLD/AI_AFTER_YAOCAI_PAUSE`（2026-12-05 先按用户口径 ×2+0.5s，后二次反馈略降为：逐颗 0.60s、重投前 0.75s、确认前 1.00s、曜彩后 0.65s；AI 提交后中心合计停留 1.20s + 收起后 0.10s，玩家/LAN 为 0.5s + 0.10s），全部走 `_wait()` 受 `time_scale` 影响；逐颗点亮刷新走 `_refresh_enemy_preview()`（只 `_sync_enemy_row`+`_update_sel_sum`，不跑整页 refresh） |
| 界面中文文案（效果名/日志/战报面板） | `battle_ui.gd FX_NAMES / _fx_text() / _fx_name() / _fx_list_text() / _log_text() / _log_event_text() / _log_inline_text() / _log_bbcode() / _open_log_view() / _rebuild_log_view()`（`FX_NAMES` 是效果名唯一映射；`_log_event_text` 解析 `dmg`/`heal`/`fx`/`KO`/`yc roll` 成中文句，单行最多合并最近两条 ≤48 字；完整战报 `LogView` 按事件类型着色，`log_seq` 变化时重建） |
| refresh 文本缓存 / Esc 层级 / 骰下提示缓存 | `battle_ui.gd _sync_yc_label() / _sync_status_text() / _log_line_seq / _log_built_seq / _status_bb_last`：曜彩名、状态 BBCode、单行战报未变化时跳过文本设置/关键词着色/日志解析；缓存同时比对 Label 当前文本（外部写入不会被扣住）；状态签名含 `_strength_has_next_turn()`，「下回合」临时力量层改永久也会失效重算。`_fx_hint_item()/_fx_hint_cache` 缓存效果词两态 BBCode；`_fx_hints_cached_for()` 按 need/phase/char_id/unyielding/die 状态签名复用浅色提示；`_lit_ctx()/_die_lit_fx()` 整行一次求值被动条件。Esc 在 `_unhandled_input()` 按「效果显示 → 完整战报 → 曜彩弹窗」从最上层关闭 |
| 逐骰效果标注、预期效果汇总行 | `battle_ui.gd _phase_passives() / _hint_passives() / _die_fx_hints() / _die_lit_fx() / _active_fx() / _refresh_preview()`：`_phase_passives` 统一「当前阶段生效被动」过滤；`_hint_passives` 再做「骰值条件白名单 + 有效果词」过滤（浅色/金色共用）；`_die_fx_hints(..., hint_pas)` 用 `AIController.combinations()` 穷举刚好 need 颗且含命定骰的选择、用 `Battle.eval_cond()` 判定（对子类还要求该骰能凑对）；`refresh()` 传入已算的 `hint_pas` 避免重复过滤；`_die_lit_fx` 用 `_sel_ready()` 逐骰判定「确定会生效」（对子类选中即金、其余须选满），可由 `_sync_dice_row` 传入预计算的 `hint_pas` 复用，`_active_fx` 供预期效果行；提示渲染在 `DieView` 骰下 RichTextLabel（普通骰不显示面数，浅色=可能 / 金色=已生效） |
| 信息条徽章与状态栏 | `battle_ui.gd _add_stat_badges() / _refresh_badges() / _atk_badge_text() / _def_level_shown() / _status_text()`；状态栏是信息条 VBox 的独立第三行，不要塞回横向 Row；信息栏内边距由 `_pad_info_bar()` 统一设置；力量「（下回合）」标记遍历 strength 任一层（可能永久 + 临时混合） |
| 终局战绩页 | `battle_ui.gd _show_summary() / _summary_text()`（总回合数用 `battle.round - 1`，因 round_close 无条件 +1）；`shot.gd` 的战绩截图来自自动打完的真实对局 |
| 按钮样式（选中/推荐/禁用/主操作） | 战斗页 `ui/button_styles.gd ButtonStyles`（`apply()`/`apply_primary()`/`TEXT_DIS`）；选卡页 Night-Lab 样式在 `select_ui.gd` 的 `_style_primary/_style_outline/_apply_card_style/_apply_dice_style`（2026-12-01 重设计后不再共用 `ButtonStyles.apply`），不要复制到战斗页。两页都按「按钮 instance id + 状态键」缓存已套用状态（`ButtonStyles._applied` / `select_ui._style_applied`）与样式集（`select_ui._style_sets`）：状态未变直接 return，不重套 `add_theme_*_override`（重复主题覆盖是 refresh/选卡刷新的主要开销，2026-12-02 第八轮实测）；可点击控件光标统一 `ButtonStyles.update_cursor(control, usable)`（可用=手型、禁用/不可交互=箭头；`apply()/apply_primary()` 已自动调用，其他动态按钮在 disabled 变化后调用） |
| 单个骰子的外观/选中态（cell、描边、悬停、提示） | `ui/die_view.gd` DieView：上部无边框 Button + SubViewportContainer（普通 128×150、敌方 96×132）；金色/命定粉色不透明反壳描边（CULL_FRONT，无 additive 发光）；`set_die()` 仅在骰面/选中/锁定变化时 `arm_render`，并调 `DieVisuals.apply_face_label_visibility()` 给未投掷骰显示占位 1、投出后恢复真实刻字；`_apply_rest()` 按投影包围盒居中并按骰型放大正交 size，避免顶尖被裁 |
| 拖拽选骰（多选/取消） | `battle_ui.gd _on_die_button_down() / _on_die_button_up() / _drag_hit() / _drag_check_at() / _end_die_drag()` + `_die_views`（PVE/LAN 主机/客机共用同一套，不按模式分支）：按下只记起点，滑过另一颗才进入拖拽；起点未选→选择、已选→取消；命定跳过、每颗只处理一次；`_input` 用 `InputEventMouseMotion.position` 命中 `DieView` 视图的 `get_global_rect()`，`_process` 松手/阶段结束兜底；release 后 200ms 抑制 Button 补发的 `pressed`；每滑到新骰子发 LAN `SELECTION` 预览并 refresh |
| 3D 骰几何/材质/刻字/停骰姿态/灯光 | `ui/die_visuals.gd` DieVisuals（静态缓存；`make_die_instance()` 统一装配网格+逐面刻字；`dice_roll` 演出与静态选骰共用同一套骰体；`add_lighting()` 统一方向光/环境光；`TIER_COLOR[8] = #FDB26B`） |
| 静态选骰正视姿态 | `ui/die_visuals.gd display_rotation() / _display_tilt_for() / _triangle_top_yaw() / align_display_labels() / display_bounds()` + `ui/die_view.gd CAM_NORMAL / CAM_SIZE / FIT_MARGIN`：结果面朝镜头、按骰型绕屏幕水平轴上仰（d4 -28°、d6 -14°、d8 -8°、d12 -18°；d8 已压到接近正视）；正交镜头基础 size 2.0，按投影包围盒（含 1.10 选中壳）自动放大（d8 约 2.5）并居中；投骰演出仍用 `_rest_rotation()` 的物理停姿，两者不要混用 |
| 页面中心选骰合计 | `battle.tscn SelSum`（单圆环 + 标题 + 数值，颜色/标题随 `_active_idx` 切换；HUD 在 1920×1080 `Stage` 内等比缩放，背景/弹窗全屏）+ `battle_ui.gd _update_sel_sum() / _set_sum_side() / _fit_stage() / _enemy_selected() / _enemy_live_dice() / _hold_committed_sum()`：只显示当前选骰一方——我方取 `Battle.dice_sum(_sel)`（蓝），对方优先 LAN `_enemy_live_ids` 预览、否则已提交 `players[1].sel`（红），都没有显示 0；投骰/重投/曜彩演出由 `_sum_anim_hidden` 隐藏，结算/终局/超时/断线由 `_sum_phase_hidden` 隐藏，动画结束只清动画标志；提交后 `SUM_COMMIT_HOLD=0.5s` 内继续显示提交方合计再收起（用户 2026-12-05 口径）；求和口径与贴块/结算共用 `Battle.dice_sum()` |
| 战斗 HUD 等比舞台 | `battle_ui.gd _setup_stage()/_fit_stage()/_stage_fit()`：把除背景/暗角/`YcDim`/`YcPopup`/`SummaryView`/音频外的控件重挂到 1920×1080 `Stage`，按 `min(vw/1920, vh/1080)` 等比缩放并居中；Stage 移到 `YcDim` 之前，`_mode_label`/HP 飘字挂 Stage（飘字用本地坐标）；无头跳过 |
| 我方已选骰块（右下） | `battle.tscn PlayerDiceBlock / PlayerDiceTotal / PlayerDice / PlayerDiceLabel` + `battle_ui.gd _own_selected() / _sync_player_selected_row()` + `_player_views`：提交后显示 `players[0].sel`（过滤已移除曜彩骰、按值排序），5 列 96×132，合计在骰行上方、标题「我方所选」在下方；右缘 1540/底缘 906 与左上敌块镜像；块显示时候选 `DiceRow` 隐藏，新回合 `round_open` 恢复 |
| 选骰行刷新（池化/增量） | `battle_ui.gd _obtain_view() / _prune_views() / _sync_dice_row() / _sync_enemy_row() / _sync_player_selected_row()` + `_die_views` / `_enemy_views` / `_player_views`（按 Die 对象池化，不重建 SubViewport；创建/清理只走前两个助手）；敌方标题/合计在 `_sync_enemy_row` 维护（合计在骰行下方），我方所选块在 `_sync_player_selected_row` 维护 |
| 3D 投骰演出 | `ui/dice_roll.gd roll(dice_a, dice_b, quick=false, spread=1.0, params=[])`（quick 为重投短版；spread 仅起始页用于放大镜头/摆位，默认 1.0 不影响战斗；params 为每颗骰 `[角x, 角y, 角z(0..628), 圈数x/y/z(1..2)]`，留空则本机 Crypto 随机——单机/起始页；联机由主机 `_lan_publish_anim()` 用 `DiceRoll.random_params()` 生成、随快照 `anim_params` 下发，两端 `_animate_roll(..., params)` 播放同一组随机参数）；人类/AI 重投走 `battle_ui._animate_roll(picks, idx, true)`，曜彩演出走 `battle_ui._animate_yaocai()`；演出中未投掷骰同样走 `DieVisuals.apply_face_label_visibility()` 显示占位 1，投出后恢复真实刻字 |
| 效果显示（原关键词图鉴） | `ui/glossary.gd`（`GlossaryPanel.kw_bbcode()` 把任意文本里的效果词变成可点击链接；`open(kw)` 高亮并滚动到该效果，列表行可点击切换；**18 行关键词改为首次 `open()` 时 `_build_content()` 延迟构建（约 36ms）**，`_ready()` 只做面板样式/锚点/窄窗适配；`_select()` 用 `_row_lit` 只重套高亮发生变化的行，不再每次刷全部 18 行主题覆盖；`_fit_to_viewport()` 窄窗收窄；`_scroll_to()` 用官方 `ScrollContainer.ensure_control_visible()`，连续 6 帧等布局完成，底部行贴底完整显示，不再手写 `scroll_vertical`）；`battle_ui._close_glossary()` 在确认/重投/使用曜彩/打开曜彩弹窗/进入战绩页时关闭面板，避免非模态面板盖住后续界面 |
| 曜彩六面表 / 使用条件 / 双方只读介绍 | `battle_ui.gd _on_yc() / _on_own_yc_input() / _on_enemy_yc_input() / _open_yc_info(idx, allow_use) / _make_face_cell() / _fit_yc_popup()`；自己打开带「使用」按钮与可用性原因，点击 `PlayerYc`/`EnemyYc` 打开对称只读页（标题「我方曜彩「名」」/「敌方曜彩「名」」、隐藏使用按钮、只显示「本局剩余 N 次」）；`_yc_popup_view_only` 防止非人类阶段 `refresh()` 自动关闭；可用性判定 `battle.gd yaocai_usable() / yaocai_reason()` |
| 选卡界面 | `ui/select_ui.gd`（初始空选/选角自动带推荐/上局恢复 `_ready()/_on_char()/_can_start()`；骰池文案 `_pool_text()`、少年班「攻?」`_atk_text()`、推荐曜彩 `_reco_line()/_refresh_yc()`、化学禁曜彩、主按钮 `_style_primary()`、角色卡 `_make_char_card()/_apply_card_style()`、曜彩按钮 `_apply_dice_style()`；四个样式函数按状态键缓存样式集与已套用状态（`_style_sets/_style_applied/_style_skip()/_empty_focus()`），状态未变不重套主题覆盖；「开始对局」上方「单挑中科大」`_on_gauntlet/_gauntlet_order`，单机才显示、按选卡顺序跳过自己；曜彩按钮 44px 高 + 6px 行距、字 20，3 列 11 枚 4 行全部在 210px `YcScroll` 内；单机隐藏联机按钮/状态行、按钮为「开始对局」，好友对决进入联机模式才显示「联机设置」/准备按钮与 3 秒倒计时；左上角「返回」回起始页） |
| 起始页/骰盘/模式入口 | `ui/start_ui.gd` + `scenes/start.tscn`：`_build_dice()`（2 顶刊+2 六面+1 八面）、`_build_tray()`（TRAY_SPREAD 缩放骰盘）、`_roll_showcase()`（`Die.roll(GameRng)` + `DiceRoll.roll(..., spread)`）、`_on_single()/_on_friend()`（都切 select；好友对决置 `GameStateData.lan_prompt`，不再建会话/维护 LAN 浮层） |
| 开场动画 | `ui/opening.gd` + `scenes/opening.tscn`：`INTRO_FMT` 110 帧 24fps + 4.54s 白光；白光峰值时 `_auto_advance()` 自动淡黑切 `start.tscn`。没有 StartBtn/透明点击层，不加载 162 帧循环、不播开场 BGM；`Video` 仍用 `KEEP_ASPECT_COVERED` 满屏；`qa_time` 仅 QA 锁时间轴；主场景由 `project.godot` 指向 `opening.tscn` |
| 战斗视觉皮肤 | `scenes/battle.tscn` 的 `Bg`/`Ambient`/`BgDim`/`Atmosphere`/`Vignette`/`Skin`/`Bgm` 与左侧 `RailEChip`/`RoundChip`/`RailPChip`；`ambient_bg.gd` 循环帧顶部区域+色彩分级/景深 shader；`battle_atmosphere.gd` 全屏程序化氛围（光斑/尘粒/天幕）与暗角呼吸；`battle_skin.gd` 覆盖战绩面板（显示时立即套皮肤，节点失效跳过）；`bgm.gd` 全曲循环；`RoundLabel` 在 `RoundChip` 内但仍是 `%RoundLabel`。不改战斗节点布局/LAN 逻辑 |
| 背景氛围与玻璃感（2026-12-02 方向 A） | `battle_atmosphere.gd`（氛围层，战斗/选卡共用）+ `ambient_bg.gd GRADE_CODE`（分级/景深）+ `battle_ui._pad_info_bar()`/`battle_skin._get_style()`（半透+亮边+软阴影玻璃感）+ `die_visuals` 基础材质 rim + `select_ui._start_bg_drift()`（底图呼吸推拉）。氛围层必须在 BgDim 之上，否则加光被压暗层吃掉；gl_compatibility 无屏幕纹理，真模糊不可用。投骰落地冲击环曾加入后按用户反馈删除 |
| 选卡视觉皮肤 | `scenes/select.tscn` 的 `Bg`/`BgDim`/`TopBar`/`CharScroll`/`RightPanel`；`select_ui.gd` 的 `_make_char_card`（4 列 296×234；徽章 54/角色名 20、长名 16/属性 16+22；「已选」角标在底部属性条下方）/`_apply_card_style`/`_apply_dice_style`/`_style_primary`/`_style_outline`；单机隐藏联机按钮/状态行，联机模式才显示「联机设置」/准备状态；唯一联机浮层运行时构建、好友对决自动打开、Esc 关闭；准备后中央 3 秒倒计时；顶栏「返回」回 start.tscn |
| 主机地址文案 | `ui/lan_ui.gd LanUi.host_addresses_text()`：起始页与选卡页共用；按 `IP.get_local_interfaces()` 逐网卡列 IPv4/公网 IPv6（2000::/3），VPN/ULA/链路本地单列；去重、过滤 loopback/APIPA，320px 滚动；不要在两处各写一份 |
| 跨场景传参 | `core/game_state.gd GameStateData.char_id / yc_name`（静态类，不用 autoload） |
| 随机数 | `core/game_rng.gd GameRng.randi_range() / coin_flip()`（仅 Crypto，无种子通道） |
| 局域网连接/大厅/断线/再来一局 | `net/lan_session.gd`（`host_game/join_game/set_local_selection/set_local_click_ready/enter_lobby/host_start/request_rematch/close_session`；`host_click_ready/client_click_ready/countdown_active` + 3 秒真实倒计时；`client_lobby_ready` + `can_host_start`；`send_action_ack/send_selection_preview/peer_lost`；`latest_result/last_end_*` 结果补放；大厅断线清理/断线方判负/关闭时先摘除固定 RPC 节点）；协议常量/校验 `net/lan_protocol.gd`（v5 READY/COUNTDOWN/SELECTION/PAUSE；`valid_preview_ids`；`valid_action/action_seq` 在主机侧先验动作结构，坏包回 ACK 不中断编排） |
| 战斗暂停 | `battle_ui._on_pause_pressed()/_enter_pause_ui()/_leave_pause_ui()/_on_pause_resume()/_on_pause_back()` + `PauseBtn`/`PauseLayer` 场景节点；单机用 `Engine.time_scale=0` 冻结 `_wait`/Tween；`_deadline_now_ms()` 让 60 秒超时与投骰看门狗暂停期间冻结；LAN 由 `lan_session.gd` 的 `request_pause/send_pause/send_pause_ready` + `PAUSE/PAUSE_READY/PAUSE_STATE` RPC 同步，`pause_state_changed(paused, local_ready, remote_ready)` 驱动 UI；双方都 ready 才恢复 |
| 联机快照/视图置换 | `core/battle.gd snapshot()/restore_snapshot()/_snapshot_die()/_snapshot_ctx()/_restore_ctx()/_swap_log_view()`；`restore_snapshot` 两阶段：先校验顶层 `players/dice/stats` 必须是 Array、骰面/玩家/ctx/stats/hits/heals 的类型、target/amount 与引用，以及玩家行标量字段类型（`SNAPSHOT_INT_FIELDS/SNAPSHOT_BOOL_FIELDS`，写入阶段复用同一表）、顶层 `SNAPSHOT_TOP_INT_FIELDS/SNAPSHOT_TOP_BOOL_FIELDS`、骰行 id/sides/face/value 与 dice_ids/sel_ids 元素、ctx flags（`combo_count/leech` 非负整数、`pierce` 布尔、未知键拒绝）/values/sel_ids/atk_value/bonus/face_points、`strength` 项/`face_counts`/`stats.fx` 的嵌套类型，全部通过后才复用/创建 Die；`_restore_ctx()` 自身也复验容器/整数类型；快照携带 `log` 与只增不减的 `log_seq`，客机视图置换同时换日志 token；Die 稳定 id 在 `core/die.gd`；单测 `tests/lan_state.gd`（含“顶层 players/dice/stats 非数组不污染”“骰面合法但玩家/ctx 非法不污染”“hp/布尔标记/重投次数类型非法不污染”“力量项/面数统计/战绩嵌套非法不污染”“ctx flags/values 深层类型非法不污染”“战报条目/LOG_MAX 上限”断言） |
| 联机战斗编排 | `ui/battle_ui.gd _prepare_lan_battle()/_run_lan_host()/_run_lan_view()/_lan_publish()/_lan_wait_remote()/_lan_apply_remote_action()/_apply_net_snapshot()/_on_lan_result()/_on_rematch()`；60 秒用 `Time.get_ticks_msec()`，不受 `time_scale` 影响；主机 commit 分胜负后仍 settle/round_close（与 PVE 口径一致，`round-1` 战绩才正确），每阶段前清结算大字；客机在 `meta.kind=start/round_open` 清 `_sel`；本地 commit 的快照只在 `_on_confirm()` 发布一次。开局：`_lan_wait_client_battle_ready()` 只等 `BATTLE_READY`（超时由 `LanSession.BATTLE_READY_TIMEOUT_SEC=20` 看门狗收局），客机 `_lan_opening` 在首份阶段快照/回合>1 时清除、只用于开局压骰行；快照 meta 用 `_meta_int()/_meta_bool()` 安全取值，`anim` 只接受 `LAN_ANIM_KINDS`（roll/yaocai/reroll） |
| 选卡页联机浮层 | `ui/select_ui.gd _build_lan_ui()/_on_lan_host()/_on_lan_join()/_bind_lan_session()/_update_lan_controls()/_sync_local_selection()/_on_lan_game_start()/_lan_start_failed()/_unhandled_input()`（START 负载做数组类型与 `LanProtocol.valid_selection` 校验，Esc 关闭浮层） |
| 骰子与升级链 | `core/die.gd`（`CHAIN` / `upgrade()` / `is_yaocai()`） |

### 5.2 玩家状态字段词典（`battle.gd _make_player()` 返回的 Dictionary）

改核心逻辑前先查这张表，字段互相牵连（尤其 pending → round 的转换时机）。

> `Battle.hits` / `Battle.heals`（Battle 级字段，不在 player 字典里）：`hits` 逐次掉血事件 `{target, amount, kind}`，由 `damage()` 唯一写入；`kind` = main/combo/counter/instant/thorns/poison，`amount` = 实际扣血。`heals` 逐次回血事件 `{target, amount}`，由 `heal(p,n,idx,kind)` 唯一写入，只记实际回血；内部效果/虹吸传明确玩家索引，快照恢复会校验 target/amount。`Battle.log` 是战报文本数组（`_append_log()` 唯一写入，保留最近 `LOG_MAX=200` 条），`Battle.log_seq` 只增不减、随快照同步，界面用 `_hit_seen`/`_heal_seen`/`_log_built_seq` 记录消费位置，避免重复飘字/重复重建战报。

| 字段 | 含义与生命周期 |
|---|---|
| `cfg` `hp` `hp_max` `dice` | 角色配置引用、当前/上限 HP、本回合实际存在的骰（常规 5 颗 + 已投出的曜彩）；`cfg.pool` 允许省略 0 颗骰型，`_make_player`/`pool_count` 均按 `Die.CHAIN` + `.get` 兜底 |
| `atk_perm` `def_perm` | 永久等级加成（AI 学院受伤≥8 双 +1、数学洞穿 +1），经 `atk_eff`/`def_eff` 按普通骰数封顶 |
| `atk_set` | 攻击等级**覆盖**值（工程触发后置 5）；`>=0` 时优先于 `cfg.atk + atk_perm` |
| `def_pending` `counter_pending` | 「下次防御」类临时效果（网安 防御等级+3 与反击）；防御 `commit_selection` 时 `counter_pending → counter_round`、`def_pending` 清零 |
| `counter_round` | 本回合反击生效标志，settle 末尾按 `def_value > atk_value` 判定差值回打；带洞穿的攻击不触发（`not summary.pierce`，2026-11-10） |
| `strength` | 力量层数组 `[{n, expire}]`：`expire = round+1` 为下回合到期（理实积淀），`-1` 为永久（地空）；`round_close` 清理 |
| `toughness` | 韧性层数，计入防御值；**当前无授予通道**（见 DESIGN §5.2） |
| `thorns` | 荆棘层数，结算开始扣自身血后清零（通宵鏖战加给自身）；一方 KO 后不再结算、层数保留 |
| `poison` | 中毒层数，结算后扣血并 -1（一方 KO 后不再结算）；**当前无授予通道** |
| `field` `unyielding_round` `unyielding_used` | 力场（挡非洞穿的主伤害与连击、洞穿可破）、本回合不屈、不屈是否已用（生命学院仅 1 次）；前两者 `round_close` 清除 |
| `leap_perm` `leap_round` | 永久跃升（管理/工程）→ `round_open` 复制到 `leap_round`，`settle` 前对攻守各触发一次 |
| `hack_pending` | 待结算骇入（信息学院被动 / 网络渗透面），由 `_apply_hacks()` 消费；全 1 时把其中一颗 1 抬到 2（用户 2026-11-10 裁决） |
| `yc_name` `yc_uses` `yc_rolled` `yc_triggered` | 携带曜彩名、整局剩余次数、本回合是否已投、已触发面效果次数（管理被动计数用） |
| `accum` | 自身历回合攻击值+防御值累加（工程 `accum_ge` 条件），`round_close` 累加 |
| `face_counts` | `{1: n, 4: n}`——选定过的 1 点 / 4 点累计次数（顶刊论文 / 重复试验解锁条件），`commit_selection` 写入 |
| `sel` `rerolls` `rolled` | 本阶段已锁定的选骰数组、本回合剩余重投次数（`round_open` 给攻方置 2）、本回合是否已 `roll_phase`（防止重复投掷改写点数）；三者在 `round_open` 重置，`commit_selection` 后 `sel` 非空即视为已提交 |

### 5.3 代码审查入口（2026-11-12 / 2026-11-26 / 2026-12-01）

**2026-12-01 gameplus 视觉合并（无规则/数值/联机逻辑改动）**：

| 关注点 | 位置 | 应有结果 |
|---|---|---|
| 开场→起始页 | `project.godot run/main_scene` + `opening.gd _auto_advance()` | 主场景是 `opening.tscn`；没有 StartBtn/点击层，4.54s 白光后自动 `change_scene_to_file("res://scenes/start.tscn")`；ui_start 验证自动跳转 |
| 战斗节点完整 | `battle.tscn` vs `battle_ui.gd` 的 `%UniqueName` | 当前 44 个 `%` 节点全在；`RoundLabel` 虽移入 `RoundChip/RoundHBox/RoundVBox`，仍保留 `unique_name_in_owner` |
| 战斗布局未回退 | `battle.tscn` 功能节点 offset/size/text | 与合并前逐项一致；新增 `Bg/Ambient/Vignette/Skin/Bgm/Rail*Chip/EnemyTag/PlayerTag/Version` 只做视觉 |
| 选卡统一 | `select_ui.gd` | 单机/联机同一版式：单机隐藏联机按钮/状态行、按钮为「开始对局」；好友对决进入联机模式才显示「联机设置」/准备状态；唯一 LAN 浮层由 `lan_prompt` 自动打开；双方准备后 3 秒同步倒计时；`LanUi` 地址文案按网卡列 IPv4/公网 IPv6、`has_ended`/空会话清理、`_starting` 防断线、320px 地址滚动；左上角「返回」结束会话回 start.tscn |
| 无头测试不加载视觉 | `opening.gd`/`ambient_bg.gd`/`bgm.gd` | `DisplayServer.get_name()=="headless"` 时跳过帧纹理/音频，避免 dummy 纹理报错与退出泄漏；不要删这些 guard |
| 视觉素材可重现 | `game/assets/{intro,audio,ui}` | 272 张 JPG + 3 WAV + 1 PNG；首次 `--import` 276 步；`gameplus/` 源目录已删除，唯一运行时素材在 `game/assets/` |

**2026-11-26 代码整理轮（只去重/改文档，无规则/数值改动）**：

| 关注点 | 位置 | 应有结果 |
|---|---|---|
| 按钮样式各页一套 | `ui/button_styles.gd` + `select_ui.gd` | 战斗页走 `ButtonStyles`；选卡页 Night-Lab 样式走 `select_ui._style_primary/_style_outline/_apply_card_style/_apply_dice_style`（2026-12-01 重设计），两页不要互相复制 |
| 骰体装配只有一套 | `ui/die_visuals.gd make_die_instance()` | `die_view`/`dice_roll` 都调它；不应各自写 mesh+label 循环 |
| 骰行池化只有一套 | `battle_ui._obtain_view()/_prune_views()` | `_sync_dice_row`/`_sync_enemy_row` 复用；不应重复创建/清理视图 |
| 阶段被动过滤只有一套 | `battle_ui._phase_passives()` | `_refresh_preview`/`_die_fx_hints` 共用 |
| 静态选骰姿态 | `DieVisuals.display_rotation()` + `DieView.CAM_NORMAL` | 结果面朝镜头、按骰型上仰（d4 -28°、d6 -14°、d8 -8°、d12 -18°）；`dice_roll` 仍用 `_rest_rotation()` |
| 静态骰不裁切 | `DieVisuals.display_bounds()` + `DieView._apply_rest()` | 按投影包围盒（含 1.10 选中壳）居中，`size = max(2.0, max(h, w/aspect)/0.94)`；探测 SubViewport alpha 边界应 `edge=false` |
| 中心选骰合计只有一套口径 | `battle_ui._update_sel_sum()` + `Battle.dice_sum()` | 只显示当前选骰方（`_active_idx`）；我方实时/敌方预览/敌方提交都走 `dice_sum`；隐藏分 `_sum_anim_hidden`（投骰/重投/曜彩演出）与 `_sum_phase_hidden`（结算/终局/超时/断线），动画结束不恢复后者；`ui_smoke` 有蓝/红切换、数值、标题、显隐、两态与中心位置断言 |
| 未投掷刻字占位只有一套 | `DieVisuals.face_labels_visible()/apply_face_label_visibility()` + `DieView._labels_rolled` | `DieView.set_die()` 与 `DiceRoll` 共用；未投掷普通骰（value=0）/曜彩骰（face<0）只显示朝向镜头的第 0 面并临时改成「1」，其余面隐藏；`_label_for()` 的 `face_text` meta 保存原面文字，投出后恢复全部真实 Label3D；`_labels_rolled` 缓存避免每次 refresh 重复写标签 |

**2026-11-27 代码审查轮（只修 bug/去重，无规则/数值改动）**：

| 关注点 | 位置 | 应有结果 |
|---|---|---|
| 受伤被动瞬伤战绩口径 | `battle.gd _eval_on_damaged()` | on_damaged 的所有 fx（含 `instant`）统一走 `apply_fx()`；keywords 断言 `stats[1].fx.instant == 2` |
| 骇入不跨回合 | `battle.gd round_open()` | 每回合重置 `hack_pending`；`_apply_hacks()` 仍在 settle 内消费 |
| 投骰计时器生命周期 | `dice_roll.roll()` + `battle_ui._animate_roll()` | `dice_roll` 用本节点 `_process` 计时（节点释放即停，无 await 协程恢复）；`_animate_roll` 用真实时间 `Time.get_ticks_msec()+8000` 看门狗并每帧检查 `is_inside_tree()`；不新增 `SceneTreeTimer` |
| 投骰视口渲染模式 | `dice_roll._ready()/roll()/_process()` | `_ready()` 与停稳后 `SubViewport.UPDATE_ONCE`（保留最后一帧纹理，隐藏时不再每帧渲染）；`roll()` 期间 `UPDATE_ALWAYS`；`ui_start` 断言 ONCE→ALWAYS→ONCE |
| 效果名唯一映射 | `battle_ui.FX_NAMES` | `_fx_text()`/`_fx_name()` 共用；`ui_smoke` 遍历所有 fx 断言有中文名 |
| 伤害公式唯一实现 | `battle.gd _damage_after_defense()` | 主伤害与连击段共用，洞穿/力场分支只此一处 |
| 选骰确认唯一判断 | `battle_ui._selection_ready()` + `_sel_ready(sel, need)` | refresh/骰行提示/`_on_confirm`/`_die_lit_fx` 共用；按骰判定的函数不再隐式读全局 `_sel` |
| 敌方已选过滤唯一 | `battle_ui._enemy_selected()` | 骰块「总计」与中心合计共用，过滤已移除骰 |
| 静姿刻字 basis 复用 | `DieVisuals._face_basis()` | `display_rotation()`/`align_display_labels()` 不再手写 up_ref 逻辑；`display_label_basis()` 已删 |
| 曜彩可用性唯一判定 | `battle.gd yaocai_usable()/yaocai_reason()` | `yaocai_usable()` 仅返回 `yaocai_reason()==""`；不再维护两份条件链，`keywords` 保留一致性断言 |
| 曜彩面数数据驱动 | `die.gd roll()` + `battle.gd _yaocai_face_valid()` | 面号上限取 `GameData.YAOCAI[].faces.size()`；`is_mingding()`/commit 守卫共用，不再写死 6 |
| 选中骰高光不串色 | `die_visuals.gd selected_material_for()` + `die_view.gd _apply_material()` | 选中变体按骰型+基色单独缓存，未选中骰仍用基础材质；只换 `material_override`，不改网格/壳层，骰体保持不透明；`set_selected()` 依赖材质切换补帧，不再重复 `arm_render()` |
| 提示被动筛选唯一 | `battle_ui._hint_passives()` + `_fx_hint_ok()` | 阶段被动→`HINT_COND_TYPES`→有效果词只此一处；浅色 `_die_fx_hints()` 与金色 `_die_lit_fx()` 共用；`unyielding_once` 用后过滤 |
| 曜彩面效果取表唯一 | `battle_ui._yaocai_face_fx()` | 骰下提示/金色加深/预期效果行共用，越界面号按第 1 面 |
| 信息条首帧高度 | `battle_ui._sync_enemy_row()` + `INFO_LAYOUT_MIN_W` | 布局未完成（`enemy_passive.size.x < INFO_LAYOUT_MIN_W`）时用 `ENEMY_BAR_EMPTY_MIN`，不读 `fit_content` 最小高度；与 `_show_summary()` 同坑 |

**2026-11-12 代码整理轮**：本轮只做代码去重、bug 修复与界面可读性，未改任何数值/规则/xlsx。涉及文件：`core/battle.gd`、`core/ai.gd`、`core/gamedata.gd`、`ui/battle_ui.gd`、`ui/die_view.gd`、`ui/die_visuals.gd`、`ui/dice_roll.gd`、`ui/glossary.gd`、`ui/select_ui.gd`、`scenes/battle.tscn`、`tests/ui_smoke.gd`、`tests/shot.gd`、`tests/sim.gd`。建议按下面顺序抽查；表中「应有结果」可直接用 Grep/测试核对。

| 关注点 | 位置 | 应有结果 |
|---|---|---|
| 条件判定是否只有一套 | `core/battle.gd eval_cond()`（static） | AI `_trigger_bonus`、界面 `_refresh_preview`/`_die_fx_hints` 全部调用它；不应再有手写条件 `match` 副本 |
| 求和/对子/骰池计数 | `battle.gd dice_sum()/pairs_count()/pool_count()` | 结算/AI/界面共用；除 AI 构建 values 外不应散落 `sum +=` 循环 |
| 3D 骰外观是否共用 | `ui/die_visuals.gd`、`ui/dice_roll.gd`、`ui/die_view.gd` | 几何/刻字/网格/材质/灯光集中在 `DieVisuals`；`dice_roll` 无 `_faces_for` 等转发包装；Grep `roller._faces_for` 应为空 |
| 逐骰提示是否精确 | `battle_ui._die_fx_hints()` + `AIController.combinations()` | 穷举「刚好 need 颗且含全部命定骰」的选择后调用 `Battle.eval_cond`；提示只列可能效果（不标面数），金色由 `_die_lit_fx()` 判「确定会生效 + 该骰归属」；`ui_smoke` 有逐角色口径断言（网安/工程无提示、化学选满才金、信息只标同点骰、核科学只金凑对骰、生命不屈用后无提示、地球只标全 6） |
| 小视口是否只在必要时重渲染 | `die_view.set_die()/set_selected()/set_locked()` | 骰面变化、选中材质切换、锁定壳层变化各自补一帧；`refresh()` 不应无条件重渲染全部骰；`set_selected` 不再额外 `arm_render`（避免一次点击两次 UPDATE_ONCE） |
| 重投权限 | `battle.gd round_open()/do_reroll()` | 每回合双方 `rerolls` 先清零，再给攻方 2；防守方（含残留次数）与 KO 后 `do_reroll()` 均返回 `[]`；keywords 有对应断言 |
| 回合结束/新回合状态 | `battle.gd round_close()` + `battle_ui._round_ui()` | `round_end` 被动逐被动/逐效果受 `winner` 守卫；新回合先清 UI `_sel`、攻方重投次数=2、`yc_rolled/field/unyielding/leap_round` 等按 `round_close` 清理 |
| 人类操作状态 | `battle_ui.refresh()/_on_confirm()/_on_die()` | 选够才启用确认；`DiceTip` 显示选择/取消与已选/需选；命定骰锁定不可取消；重投/曜彩演出期间锁输入 |
| 敌方骰展示边界 | `battle_ui.refresh()/_sync_enemy_row()` | 不预投：首回合未投掷的骰子核心 value=0，界面显示占位 1，标题「敌方未投掷」；第 2 回合起未重投前显示上回合点数（「敌方上回合」）；提交后「敌方所选」；`en.sel` 中已移除的曜彩骰不得计入「总计」 |
| 信息条布局 | `battle.tscn` 的 `EnemyStatus/PlayerStatus` | 状态是 VBox 第三行，不是名字/HP 横排里的子项；长状态不挤 HP 条（`shot.gd` 可目检） |
| 战绩页可读性 | `battle.tscn SummaryView` + `battle_ui._show_summary()` | 全屏 65% 黑遮罩 + 不透明面板，战斗文字不透出 |
| 截图工具稳定性 | `tests/shot.gd` | 等人类首个可操作阶段（进攻或防御）直接截图；首次操作前分胜负会换一局（最多 4 次） |
| 全链验证 | `keywords/sim/ui_play/ui_smoke/ui_start/gauntlet/exhibition/pause/lan_state/ui_lan_anim/shot` | `pass=1207 fail=0`；sim 12 行无 `Out of bounds`；`UI PLAY DONE`；`UI SMOKE OK`（含拖拽选择/取消、伤害红字/回血蓝字在血条上方、字号 52/44/30px、寿命 1.4s、敌方合计 28px、挑战说明、战报伤害/瞬伤/荆棘/虹吸/骰子升级/攻击等级提升/跃升文案与完整面板、11 枚曜彩 3 列 4 行/210px、12 张卡完整属性名/少年班攻击条满格/样式状态切换：「已选」角标与曜彩选中描边随改选移动、确认按钮金边与选骰提示颜色随就绪态切换）；`UI START OK`（含投骰 SubViewport 空闲/投骰/停稳三态）；`GAUNTLET OK`（单挑中科大非法输入/脏顺序/无曜彩学院/高难挑战说明显隐/三行标签/击败数/通关 AI自动对战按钮/下一场/失效降级）；`EXHIBITION OK`（随机双学院/双方 AI/蓝红方预览与文案/红先蓝后提交/完整一局/再来一场）；`PAUSE OK`（左侧无编号/暂停面板/单机冻结/联机等待按钮/客机暂停请求 5 秒兜底解锁）；`LAN_STATE OK checks=188`（含 `hits`/`heals` 与客机 target 置换、战报条目与 LOG_MAX 上限、顶层 players/dice/stats 容器与玩家行标量类型、strength/face_counts/stats 嵌套守卫、骰行/上下文深层类型与动作结构校验、终局迟到 RPC 守卫、暂停双方继续门槛、暂停期动作/预览拒绝与结果清暂停）；`UI LAN ANIM OK`（含客机视图拖拽、客机 HP 飘字 target 置换）；shot 九图更新 |

**审查时不必再报的既有设计取舍**：敌方缩小骰不可点击（光标箭头）、第 1 回合后显示敌方上回合骰、骰下提示玩家 42px（16px 字号）/敌方 36px（13px 字号）、确认按钮选够才可点、战绩页遮罩；停骰姿态仍需开窗/临时探针核对，但 2026-12-05 起 `shot.gd` 已用 `shot_roll.png` 捕捉真实投骰翻滚中间帧，不再属于「抓不到投骰瞬间」；P3 AI 剩余不足（防守不利用攻方已锁定信息、无致死意识、`sum_ge`/`attack_after` 情境估值、曜彩情境使用）是已记录缺口（DESIGN §11），不是本轮回归；`choose_reroll` 超池与少年班子集上限已修。

## 6. 运行与验证命令（含期望输出与实测耗时）

```bash
cd "D:/warrior party/game"
Godot_v4.7.2-stable_win64.exe --headless --path . --import          # 新增 class_name/素材后必跑（视觉素材首次 276 步；数十秒，无关键输出）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/keywords.gd  # 期望 KEYWORDS pass=1207 fail=0（<1s）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/sim.gd       # 期望 12 行胜率表、stderr 无 Out of bounds（约 1-2s）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/ui_play.gd   # 期望 UI PLAY DONE winner=N round=N（time_scale=10，约 5-10s）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/ui_smoke.gd  # 期望 UI SMOKE OK（<1s）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/ui_start.gd  # 期望 UI START OK（开场自动进起始页/骰盘/好友对决自动浮层/单机同页，约 1-2s）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/gauntlet.gd  # 期望 GAUNTLET OK（单挑中科大脏数据/顺序跳过自己/无曜彩/三行标签/满血/推荐曜彩/首回合 round 与 appear_fx/击败数/通关按钮/下一场重播/失效降级）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/exhibition.gd # 期望 EXHIBITION OK（通关彩蛋：随机双学院/双方 AI/蓝红方预览与文案/红先蓝后提交/完整一局/再来一场）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/pause.gd      # 期望 PAUSE OK（左侧无 01/02、右上暂停键、1/4 屏面板、单机冻结/恢复、联机等待按钮）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/lan_state.gd # 期望 LAN_STATE OK checks=188 fails=0（含战报条目/LOG_MAX 上限/顶层 players·dice·stats 容器类型/顶层标量与事件类型守卫/动作结构校验/ctx flags 与 values 深层类型/同一颗骰进双方选骰拒绝/恢复日志封顶/暂停双方继续门槛/暂停期间动作与预览守卫/终局与断线清暂停状态）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/ui_lan_anim.gd # 期望 UI LAN ANIM OK（客机动画队列，约 1s）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/soak.gd      # 期望 SOAK OK games=2000 fails=0（约 5-15s）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/fuzz_actions.gd # 期望 FUZZ OK steps≥20000（默认 valid）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/fuzz_actions.gd -- --mode=invalid # 期望 FUZZ OK steps=3000
Godot_v4.7.2-stable_win64.exe --path . -s res://tests/ui_stress.gd    # 压力测试（开窗；默认 10 局 + 50 次往返、time_scale=60，约 35s；深度压力加 -- --games=30 --cycles=100；加 --headless -- --mode=lifecycle 只跑生命周期）
Godot_v4.7.2-stable_win64.exe --path . -s res://tests/shot.gd          # 布局截图自检（开窗，非 headless；无 stdout，看 _frames/shot_*.png，现九张，含 shot_roll）
Godot_v4.7.2-stable_win64.exe --path "D:\warrior party\game"        # 开窗游玩（最终视觉确认靠用户）
```

- 标准流程：改代码 → （新增 class_name/素材才 import）→ keywords + sim + ui_play + ui_smoke + ui_start（改开场/起始页/联机入口时）+ lan_state（改联机/快照时）→ 稳定性阶段加跑 soak + fuzz（+ ui_stress）→ 改布局/字号/演出/视觉皮肤加跑 shot.gd 并 Read 九张图核对（开场另开窗目检）→ 联机改动再用两个窗口/进程贯通一局 → 汇报并提醒用户开窗确认视觉。
- **不要给这些命令追加 Unix 管道/重定向**（`| tail`、`2>/dev/null` 等）：部分环境的 Bash 工具实为 cmd.exe，会报 "'tail' 不是内部或外部命令"。要看完整输出就整条直跑。
- 控制台打印中文可能乱码（GBK 控制台）：需要读大段中文输出时，让脚本写 UTF-8 文件再用 Read 看。
- keywords/sim 的期望值会随改动变化（断言数、胜率）；改动后把新数字回写到文档（本文件 §7、DESIGN §11、AGENTS、README、GODOT_GUIDE 五处）。

## 7. 当前进度（2026-12-05）

- **代码验收修复轮（2026-12-05，无规则/数值改动）**：三路审查问题按用户批准全部修——AI 曜彩面守卫 + 规则数值改读 `gamedata`；`restore_snapshot()` ctx 校验前置并补齐（归属不能用当前 attacker 判定，`round_close` 会翻转它）；掉血/回血事件加 `seq` 并按 `HP_EVENT_MAX=200` 封顶、界面改用 seq；联机暂停期间拒绝动作与预览、终局/断线清暂停状态；战斗页暂停期快照暂存补应用、ACK 提示暂停期不触发、「返回选卡」先收口暂停状态、客机点暂停给提示、`_on_lan_pause_state` 终局守卫、联机恢复只认主机广播；`coin_flip.skip()`/`die_view._exit_tree()`/`kw_bbcode` 缓存/选卡状态行/起始页几何/`play_row()` 计数等小项。`lan_state` 174→188，全链 + soak/fuzz/ui_stress/shot 全绿。详见 DESIGN §10 同日条。
- **美术第二轮（2026-12-05，纯视觉，无规则/数值改动）**：战绩页胜/负徽记（`summary_emblem_win/lose.png`，右上角随面板定位，对局中断不显示）+ 通用弹窗边框（`panel_frame.png` 当 9-patch 用，`SB_frame` 套到战绩页/曜彩弹窗/完整战报/效果显示）+ 暂停键图标（`icon_pause.png`）+ 血条高光渐变、按钮软阴影、信息条顶部描边。战绩面板基准 1040×520→1120×600、曜彩弹窗 580×500→640×520；删除 `_show_summary()` 写死的中性灰样式，`battle_skin.gd` 改为贴图样式时不再覆盖。全链与九图目检通过，详见 DESIGN §10 同日条。

- **暂停弹窗美术（2026-12-05，纯视觉，无规则/数值改动）**：按用户要求用 `ImageGen` 设计暂停面板画面——`game/assets/ui/pause_panel_bg.png`（青钢边框 + 四角切角 + 底部琥珀光线的暗色玻璃面板，中央留空；裁到外框、去水印、按 45° 切角生成八边形 alpha）与 `pause_emblem.png`（两枚凝滞半空的发光骰子 + 全息暂停符；裁到内容、亮度转 alpha 保留光晕），原图留在 `vibe_images/`。`battle.tscn` 的 `PausePanel` 面板样式改 `StyleBoxEmpty`，新增首个子节点 `PauseArt`（`KEEP_ASPECT_COVERED` 铺满）与标题上方的 `PauseEmblem`（210×139）；标题/状态行/按钮与联机等待文案不变。`tests/pause.gd` 增背景与徽记断言；PAUSE OK、ui_smoke、ui_play、GAUNTLET OK、EXHIBITION OK、ui_lan_anim 全绿，开窗两图目检后探针已删。详见 DESIGN §10 同日条。

- **左侧轨道牌去编号 + 战斗暂停（2026-12-05，无规则/数值改动）**：删除 `RailENum/RailPNum`「01/02」；右上角小「暂停」键，单机用 `Engine.time_scale=0` 冻结协程/Tween/60 秒超时/投骰看门狗，弹出 1/4 屏「游戏暂停」面板（返回选卡/继续游戏）。联机协议 v5 新增 `PAUSE/PAUSE_READY/PAUSE_STATE`，任意一方点击双方同步暂停，双方都点继续才恢复；先点方显示等待文案且继续按钮禁用；返回选卡结束本次联机。`tests/pause.gd`、`lan_state` 174 项，双进程 ENet 探针验证通过。详见 DESIGN §10 同日条。
- **确认选骰后中心合计收起停顿统一 0.1s（2026-12-05，纯 UI 时序，无规则/数值改动）**：新增 `COMMIT_SUM_HIDE_PAUSE=0.1`；AI 提交改为中心合计 1.20s + 收起后 0.10s（总 1.30s，原 2.00s），玩家/LAN 主机本地与远端提交为 0.5s + 0.10s。PVE、单挑、联机主机/客机、AI 自动对战共用；客机对手提交由 0.5s 停留结束后的下一份主机阶段快照衔接。ui_smoke/ui_play/GAUNTLET/EXHIBITION/ui_lan_anim 全绿，详见 DESIGN §10 同日条。
- **单挑战绩击败数 + 通关彩蛋 AI 自动对战（2026-12-05，无规则/数值改动）**：单挑每场战绩页表格前显示「当前已击败 N 个敌人（共 M 个学院）」，通关显示「已击败全部 M 个学院敌人」；通关后 `AI自动对战` 按钮随机两个不同学院（各带推荐曜彩），`_exhibition_mode` 让双方都走 `_ai_phase()`，AI 预览支持蓝/红两方，观战文案统一蓝方/红方（含左侧轨道牌），硬币结果/副标题按先手方显示；战绩页「再来一场」重抽、「返回选卡」退出。新增 `tests/exhibition.gd`。全链/soak/fuzz/ui_stress/shot 全绿，详见 DESIGN §10 同日条。
- **AI 展示等待二次略降 + PvP 结算停顿与 PvE 对齐（2026-12-05，纯 UI 时序，无规则/数值改动）**：AI 逐颗选骰 0.70→0.60s、重投前 0.90→0.75s、确认前 1.20→1.00s、曜彩后 0.80→0.65s；AI 提交总停顿 2.30→2.00s（中心合计 1.50→1.20s + 0.80s）。PvP 主机本地/远端提交删掉额外 0.4s，只保留与 PvE 人类相同的 0.5s 中心合计停留；伤害结算 PvE/PvP 同为 2.0s，3D 动画时长未改。全链/soak/fuzz/ui_stress/shot 全绿，详见 DESIGN §10 同日条。
- **AI 所有动作后展示等待 ×2+0.5s（初版，后按同日二次反馈略降）**：逐颗选骰 0.70s、重投前 0.90s、确认前 1.20s、曜彩后 0.80s；AI 提交总停顿 2.30s（中心合计 1.50s + 0.80s）。玩家/LAN 中心合计仍 0.5s；该轮数值已被上方二次略降条取代（0.60/0.75/1.00/0.65/2.00）。详见 DESIGN §10 同日条。
- **提交选骰后中心合计额外停留 0.5s（2026-12-05，纯 UI 时序改动，无规则/数值改动）**：新增 `SUM_COMMIT_HOLD=0.5` 与 `_hold_committed_sum(view_idx)`；PVE/单挑人类在 `_human_phase()` 退出时停留，PVE AI 当时拆为 0.5+0.4（后改 1.20+0.80），LAN 主机远端提交在 `_lan_apply_remote_action()` 内停留，客机对手提交快照用带令牌 `_client_sum_hold()`；PvP 额外 0.4s 已删除，与 PvE 人类同为 0.5s。选骰/结算/回合推进不变；`ui_smoke`/`ui_lan_anim` 新增断言，真实战斗探针确认人类提交后合计可见并按时收起。全链/soak/fuzz/ui_stress/shot 全绿，详见 DESIGN §10 同日条。
- **自动回归补强（2026-12-05，无规则/数值改动）**：`tests/gauntlet.gd` 把单挑战斗流程固化为正式断言——首回合 `battle.round==1`、`_appear_fx_done` 置位、`_coin_active==false`，推进到第二场后新战斗场景重新开回合并重新置位 `_appear_fx_done`；此前这三项只用临时探针确认。`tests/shot.gd` 新增第九张 `shot_roll.png`：在真实 `_animate_roll(pick, 0)` 演出中不 await、等 24 帧抓翻滚中间帧，再等 RollView 收层继续后续截图，补上「静态八图抓不到翻滚瞬间」的空白。gauntlet/shot 验证与全链均绿，详见 DESIGN §10 同日条。
- **PVE AI 选骰演出（2026-12-05，纯表现层，无规则/数值改动）**：AI 重投前与最终确认前按敌方骰行顺序逐颗点亮金边（当前 0.60s/颗，经 ×2+0.5 与二次略降），中心红色「敌方骰子点数」随点亮实时累加；重投前停 0.75s、确认前停 1.00s，提交后切「敌方所选」并清金边；曜彩骰落定后停 0.65s，提交后中心合计 1.20s + 收起后 0.10s（总 1.30s；玩家/LAN 为 0.5s + 0.10s）。实现只在 `battle_ui` 的 `_ai_preview_dice`（UI 预览），不写 `sel`、不入快照、不改 `ai.gd` 决策；LAN 对手是真人无此动画。全链/soak/fuzz/ui_stress/shot 全绿，详见 DESIGN §10 同日条。
- **P3 AI 强化（2026-12-05，无规则/数值改动）**：`scripts/core/ai.gd` 从 7 院参考策略起手，补全五院/防御后做第三轮强度优化：**期望值重投**（信息/核科学低于期望重投；物理/工程/生命/网安/AI/管理按「≤期望+1」更激进；化学未满级只重投奇数、数学保留 6+ 保底；地球全非6；少年班 7/8 阈值）、物理按两段伤害减预计防御 12 精确估值、少年班单颗最高骰（洞穿+连击）、核科学防御对子瞬伤、其余防御最大有效防御。`tests/ai.gd` 55 项回归。对上一版 AI 同角色镜像 14400 局胜率 **70.9%**（12 院均 ≥50%；少年班 69.9%、AI 79.4%、数学 55.8%、物理 82.2%、化学 60.8%、管理 87.1%、核科学 76.2%、网安 91.3%、信息 55.2%、工程 56.8%、生命 85.8%、地球 50.7%）。sim 12 行随 AI 改动变化（少年班 81.1%、AI 29.5%、数学 34.1%、物理 32.6%、化学 62.9%、管理 40.2%、核科学 49.2%、网安 33.3%、信息 81.8%、工程 43.9%、生命 50.0%、地球 61.4%，AI-vs-AI 分布，非平衡调整；离群只记录）。全链/soak/fuzz/ui_stress/shot 全绿，详见 DESIGN §10 同日条。

- 选骰提示缓存（2026-12-04，纯 UI）：`_fx_hint_item()` 按效果词缓存浅色/金色 BBCode；`_fx_hints_cached_for()` 以 need/phase/char_id/unyielding/die 状态签名跨 refresh 复用浅色提示；`_lit_ctx()` 一次求值被动条件，`_die_lit_fx()` 逐骰只做归属判断。同一探针人类选骰 refresh 419.9→226.3µs（约 -46%），空闲约 121µs；`ui_smoke` 补缓存失效断言。
- 按钮手型光标（2026-12-04，纯 UI）：`ButtonStyles.update_cursor()` 统一「可用=手型、禁用/不可交互=箭头」，`apply/apply_primary` 自动同步；战斗页重投/确认/曜彩按钮与双方曜彩名按阶段/选骰/有无曜彩切换，选卡页角色卡/曜彩随锁定、开始/单挑随合法选择切换，起始页与弹窗可点按钮为手型；`ui_smoke`/`ui_start` 补断言。
- 素材清理 + 第二轮优化（2026-12-04，用户批准；无规则/数值改动）：删除未引用的 `game/assets/intro_real/`（110 帧 + `.import`，22MB；`vibe_images/`、`vibe_videos/` 早已不在仓库）；修 7 条稳定性问题——选卡页 `_on_lan_session_ended` 切场景排队期间不再复位 `_starting`、`_animate_roll` 尾段与 `_on_yc_use`/`_on_reroll` 恢复输入都认 `_lan_force_end`、`Battle.restore_snapshot()` 补三处守卫（同一颗骰进双方 `sel` 拒绝 / 顶层标量与 hits·heals 的 `target`·`amount` 必须 `TYPE_INT` / 恢复侧 `log` 按 `LOG_MAX` 封顶且 `log_seq` 不小于保留条数）、`LanSession` 新增开局 `BATTLE_READY_TIMEOUT_SEC=20` 看门狗、`DieView._arm_render` 离树改 `tree_entered` 补一帧、`opening.gd`/`ambient_bg.gd` `_exit_tree` 只取非 FAILED/INVALID 的在途请求、客机等 ACK 超 8 秒给「正在等待主机确认」提示（只提示不解锁）；效率——`_refresh_preview()` 按签名整段早退、状态栏与攻防徽章签名缓存、`GlossaryPanel.kw_bbcode()` 按（颜色,原文）缓存、Shader/材质与 `DieView` 的 `StyleBoxEmpty`/描边材质改静态缓存、`snapshot()` 的 `hits/heals` 改浅拷贝；可维护性——`refresh()` 拆 `_refresh_hp/_autofill_mingding/_refresh_dice_rows/_refresh_buttons/_refresh_log_line`、客机发意图收敛为 `_lan_client_send()`、回合上限提为 `MAX_ROUNDS`；AI 口径统一——新增静态 `Battle.atk_level(p)`，`atk_eff()` 与 `AIController.choose_reroll()` 共用。评估后回退：战报面板增量追加（`append_text` 不同步 `text` 属性，`ui_smoke` 断言失败）。`lan_state` 133→138；全链、soak/fuzz、ui_stress、shot 八图、双进程真实 ENet 一局镜像通过；临时探针已删。详见 DESIGN §10 同日条。
- 先手硬币改用绘制贴图（2026-12-04，纯视觉，无规则数值）：`ImageGen` 画红底金剑（先手）/蓝底金盾（后手）两面，裁成硬币圆铺满方形、圆外填外圈金色后存 `game/assets/ui/coin_face_first.png`/`coin_face_second.png`；`coin_visuals.gd` 删掉程序化剑盾浮雕，改为自建 UV 圆盘贴图（UV 取内切圆）+ 贴图自发光 + 立体金色外圈 `Bezel`，反面 v 取反保证翻面后正立，贴图缺失回退纯色。公开接口不变，`coin_flip.gd`/`battle_ui._play_coin_intro()`/`tests/coin.gd` 未改；先手仍由 `Battle.setup` 的 Crypto 决定。验证：`COIN OK`、ui_smoke、ui_play、ui_start、GAUNTLET 全绿；开窗探针两面目检后已删。详见 DESIGN §10 同日条。
- 硬币文字对齐原作 + 骰子出现粒子特效（2026-12-04，纯视觉，无规则数值；复查修复）：①按 `参考素材/原作截图/硬币显示.png` 补齐硬币三段式文字——顶部常驻小标题「投掷硬币」、硬币下方大字「先手/后手」（54→62px）、深色胶囊副标题「由您先发起攻击 / 由对手先发起攻击」（落定后与大字一起淡入，静态展示不剧透），`coin.gd` 增标题/副标题断言；②按 `参考素材/原作截图/骰子出现0-7.png` 新增 `scripts/ui/dice_appear_fx.gd`（`DiceAppearFx`）：金色光雾从骰子后方亮起 → 34 颗金色粒子迸散 → 光雾淡出、骰子本体淡入，单颗 0.62s、同行 0.04s 依次触发（整行约 0.78s）；**只在开局骰子首次出现时播一次**（`battle_ui._open_round_ui()` 一次性开关对双方骰行各播一行），之后先手/后手掷骰子、重投、曜彩骰都不再播；无头不播也不等。复查修复：原 `or` 短路导致敌方行不播、隐藏视图占 stagger、光雾盖在骰子上洗白、特效中断后 alpha 残留；现两行分别调用、按 `get_index()` 左→右排序、跳过隐藏视图、光雾/粒子移到 3D 渲染区之后、`tree_exiting` 复位 alpha；等待改按 `row_duration()` 动态计算（`max(两行)+0.03s`），PVE、LAN 主机与客机都等特效播完再让攻击方掷骰。**联机同步（用户 2026-12-05 明确）**：主机 `round_open` 快照 meta 带 `appear_fx=true`；客机 `_apply_net_snapshot()` 视图刷新后调用 `_lan_queue_appear_fx()` 排入 `appear_fx` 队列项，`_run_lan_view()` 的队列消费先经 `_lan_play_anim()` → `_lan_play_appear_fx()` 用同一套 `DiceAppearFx` 对本地/远端双方骰行各播一行并等其播完；主机等特效播完才发投骰阶段，客机按队列先特效后投骰动画，两端看到相同的「骰子出现 → 攻击方掷骰」画面（网络延迟只影响到达时间，不改变顺序）。验证：COIN OK、keywords 1207、sim 12 行、ui_play winner=1 round=10、ui_smoke、ui_start rolls=2、GAUNTLET OK、lan_state 138、ui_lan_anim frames=2（新增 round_open `appear_fx` 客机排队断言）、soak 68716 项、fuzz 483087/3008、ui_stress 142 项 0 泄漏、shot 八图；开窗主机双行 5+5、客机本地/远端 5+5 与时序探针（特效结束 4480ms、掷骰 4519ms、ordered=true）后已删。详见 DESIGN §10 同日条。
- 性能/稳定性收口（2026-12-04，无规则数值）：`refresh()` 新增曜彩名/状态栏/单行战报文本缓存（未变不重设 Label、不重跑 `kw_bbcode`、不重复解析日志；缓存同时比对 Label 当前文本），无头 3000 次实测空闲 169.8→107.9µs、人类选骰 435.9→282.4µs。修复 Esc 关闭顺序为「效果显示 → 完整战报 → 曜彩弹窗」。`ui_smoke` 补状态缓存失效与 Esc 顺序断言；全链、soak/fuzz、ui_stress、shot 八图通过。
- 双方曜彩名点击查看只读介绍（2026-12-04，纯 UI）：`_open_yc_info(idx, allow_use)` 统一曜彩弹窗；自己的「投曜彩骰」带使用按钮，点击己方/敌方 `PlayerYc`/`EnemyYc` 均打开只读版（标题「我方曜彩「名」」/「敌方曜彩「名」」、介绍/六面表复用、隐藏使用按钮、只显示「本局剩余 N 次」）。`_yc_popup_view_only` 保证敌方回合/演出期间 `refresh()` 不会关掉只读页；LAN 客机视图置换后 `players[0]` 本地、`players[1]` 远端主机，单机/主机/客机共用同一路径。`ui_smoke`/`ui_lan_anim` 补双方断言；复查战报/HP 飘字/Stage/拖拽/预览等均为两模式共用，并在 `ui_lan_anim` 补客机战报单行/完整面板断言。
- 战报增强（2026-12-04，纯 UI/日志，无规则数值）：`Battle.damage()/heal()/apply_fx()` 逐条记录实际伤害（连击/反击/瞬伤/荆棘/中毒）、实际回血（治愈/虹吸）与效果（骰子升级、攻击/防御等级、力量、跃升、骇入等），`log` 保留最近 200 条并新增 `log_seq`；单行战报输出「我方造成 X 点瞬伤」「我方：骰子升级」等中文句（2026-12-04 收口为单句我方视角，不再重复「敌方受到」），最多合并最近两条；点击战报行打开完整滚动面板（伤害红/治疗绿/效果金/击倒红/曜彩蓝）。lan_state 133、ui_smoke 战报断言、shot 新增 `shot_log.png`（八图）；真实 ENet 双进程验证日志 token 置换与 `log_seq` 一致。
- 欢迎页/开场视觉（2026-12-02，纯视觉）：欢迎页改 Night-Lab 统一（背景/玻璃骰盘/钢质环/琥珀+青模式卡/版本标签，删自绘霓虹竞技场）；开场先试 VideoGen 生成动画被用户否决，**回退原片 + 轻度调色**（降霓虹饱和/提对比/压高光，不虚化不叠加）；`intro_real/` 与源视频暂保留未引用（**2026-12-04 已按用户批准清理**）。ui_start/ui_smoke + 开窗目检通过；待用户开窗验收。

- 视觉方向 A 落地（2026-12-02，纯视觉）：用户经三张同布局概念图选定 Night-Lab 氛围精修。新增 `battle_atmosphere.gd`（战斗/选卡共用程序化氛围层）、`ambient_bg` 分级/景深 shader、BgDim 降压暗、信息条/战绩面板玻璃感、骰子菲涅尔边缘光、选卡底图呼吸推拉（落地冲击环已按用户反馈删除）。全链 + ui_stress 0 泄漏 + shot 七图目检通过；**待用户开窗验收观感**。概念图仅保留 A（`vibe_images/`）。

- 第八轮复查（2026-12-02，提效 + 稳定性，无规则/数值改动）：战斗页 refresh 1903→203µs、选卡 `_refresh_yc` 14898→91µs、角色切换 37164→5992µs、效果显示打开 1377→152µs（样式集/已套用状态按「按钮+状态」缓存，状态未变不重套主题覆盖）；`dice_roll` tween 改绑骰子节点；`restore_snapshot` 补玩家行标量类型校验（lan_state 114）；`_rpc_hello` 补结束/开局门槛；`_reset_round_state()` 收敛开局/重赛重复清空；opening/ambient_bg 补 await 守卫与缺帧 exists 判据。核实不采纳：size_changed lambda 自动断开、快照增量协议（余量充足）。验证链与双进程两局镜像见 §6 与 DESIGN §10 同日条。

- gameplus 视觉合并（2026-12-01）：开场（110 帧原片 + 162 帧乒乓循环）→ `start.tscn`；选卡 Night-Lab 重设计（4 列角色卡 + 右侧曜彩/出战确认面板 + 青光/琥珀按钮 + 退出），保留当前 LAN/单机逻辑；战斗全套视觉（`bg_lab_night` 背景 + 162 帧动态环境 + 暗角 + 深色玻璃信息条/按钮/弹窗 + BGM），所有当前节点/布局/LAN 快照动画不变；起始页保持现状。素材 `game/assets/`（272 JPG + 3 WAV + 1 PNG），主场景 `opening.tscn`，`--import` 276 步；`opening.gd`/`ambient_bg.gd`/`bgm.gd` 有无头 guard。验证链全绿、shot 六图目检、真实双进程 ENet 一局 host `winner=0 round=8` / client `winner=1 round=8`、score `[1,0]`，另走新版选卡页→联机大厅→战斗一局 host `winner=0 round=6` / client `winner=1 round=6`；临时探针/额外截图已删，`gameplus/` 源目录已删除。无规则/数值/联机逻辑改动。
- 联机模块复查与稳定性收口（2026-12-01）：主机侧大厅/动作/`BATTLE_READY`/再来一局 RPC 统一要求 `handshake_done`（大厅类还要求未开局），半开连接不能推进选角/对局；客机 RESULT 优先采用主机权威 `score`（旧包无 score 才按 winner 累加）；客机开局快照同一 revision 只尝试恢复一次，连续 3 份坏快照以“状态同步失败（快照无效）”收局；RESULT 到达同时结束客机当前人类阶段，异常 winner 不再卡住 `_human_phase`；新回合快照取消上一回合残留的“敌方选骰合计”计时。`lan_state` 当时 85 项（现 100 项）。双进程真实 ENet 全场景（start→select→battle）两局含再来一局：逐快照 `meta/data` 哈希两轮 201/201、110/110 均无差异、客机 revision 连续无缺（163/145、63/103）、每局 3D 投骰 48/48、42/42 与 20/20、30/30 一致、视图置换后的状态签名逐快照一致；开窗双实例截图核对同回合骰面/动画隐藏行/镜像战绩一致；临时探针与截图已删除。无规则/数值改动。主机侧投骰/曜彩/重投的动画快照已统一收敛为 `_lan_publish_anim()`（先隐藏对应骰行、带 anim meta 发布，消除 5 处重复构造）；重构后真实双进程战斗探针一局 `round=14`、动画 35/35、胜负镜像通过（探针已删）。
- 单机入口（2026-11-30）：（历史口径）起始页「单机游戏」曾置 `GameStateData.single_player=true` 隐藏「局域网联机」按钮；现为单机入口隐藏联机按钮/状态行、好友对决才显示「联机设置」，`single_player` 已删除。
- 联机动画同步（2026-11-30）：主机在 `roll_phase/roll_yaocai/do_reroll` 后先发布带 `anim/anim_ids/anim_idx/anim_quick` 的快照，再播放 3D 演出；客机 `_apply_net_snapshot()` 隐藏对应骰行并把动画排入 `_lan_anim_queue`，`_run_lan_view()` 串行播放；主机也播放客机阶段的投骰/重投/曜彩动画。客机输入在动画/ACK 前锁定，提交快照 `committer` 让对手提交时两端都显示 0.9 秒敌方合计。客机战斗场景 UI 就绪后发 `BATTLE_READY`，主机收到才开始第一轮；客机收到 RESULT 时先播完已排队动画再收战绩面板（断线/异常仍立即停止）。临时双进程真实对局探针逐段核对 `round/phase/die ids` 一致（16/16、5/5 两局，含 reroll/yaocai），探针已删除。
- 代码优化与稳定性复查（2026-11-30）：`Battle._make_player_base()` 供 `restore_snapshot()` 复用，快照恢复不再创建会被丢弃的 Die；快照层新增同玩家/跨玩家重复骰 id、重复选骰、选择对方骰的拒绝（`lan_state` 81 项）。`LanSession` 集中管理连接/握手看门狗（客机 20 秒未完成 HELLO_ACK、主机侧 15 秒未收到 HELLO），起始页删除本地计时器，选卡页同样受保护；`start_ui` 修文字标签拦截骰盘点击并共用刻度网格/材质；`battle_ui` 修客机先手时敌方骰来源误标、`active<0` 残留排队阶段、重复 die_ids、动作队列上限 64、断线后仍 round_close/等满演出；`select_ui` START 切场景期间禁止断开联机。验证链全绿（详见 `DESIGN.md` §10 同日条）。
- 起始界面（2026-11-30）：主场景 `scenes/start.tscn` + `ui/start_ui.gd`；左侧 3D 骰盘复用 `DiceRoll`/`DieVisuals`（2 顶刊论文 6面99 + 2 普通六面 + 1 普通八面，进入自动投、点击重投；`TRAY_SPREAD` 只影响起始页镜头/摆位），右侧单机/好友对决；好友对决浮层昵称/IP/主机/加入，连接成功保留 `LanSession` 切选卡，双方选角合法即就绪、主机开始；地址文案抽到 `LanUi.host_addresses_text()`；新增 `tests/ui_start.gd`（`UI START OK`）。双进程起始页握手/选角探针通过（已删）。
- LAN 复查修复（2026-11-30）：`_run_lan_host()` 在 commit 分出胜负后仍执行 `settle/round_close`（与 PVE 一致；`round-1` 战绩不再少 1），每阶段前清 `big.text`；客机 `_apply_net_snapshot()` 在 `start/round_open` 清 `_sel`、并按主机快照 meta 显示阶段横幅/结算大字；本地 commit 快照只在 `_on_confirm()` 发布一次；`restore_snapshot()` 两阶段校验，坏快照不再先改 Die 再失败（含非法 attacker/winner）；`lan_state` 增至 66 项。临时 LAN 主机探针验证两回合正常打完 + 第二回合 commit 强制分胜负：`round=3`、战绩“总回合数 2”、新回合结算大字已清空（探针已删）。另修客机阶段横幅/结算大字由快照 meta 驱动、未投掷骰隐藏贴面数字、起始页 ENet 已连但未收到 HELLO 的 20 秒握手超时。
- 局域网 1v1（2026-11-30）：`scripts/net/lan_protocol.gd` + `lan_session.gd`（ENet、手动 IPv4/IPv6、UDP 42420、`/root/LanSession` 非 autoload）；`Die.id` + `Battle.snapshot()/restore_snapshot()` + 客机视图置换；选卡 LAN 浮层；`battle_ui` 主机/客机分支、动作意图、快照 revision、60 秒真实时间超时、断线判负、会话比分、再来一局。自动发现/42421 暂缓。`tests/lan_state.gd` 81 项通过；临时双进程探针跑通 IPv4/IPv6、断线、超时、10/20 局 loopback（已删）；PVE 原链全绿。待用户双窗/两台机实玩验收。
- 局域网复查（2026-11-30）：客机动作 `action_ack`（拒绝恢复输入，避免软锁）；修正主机掉线判负方向（主机掉线=客机胜）；大厅客机断线清空 `client_sel/lobby/rematch`、不记分并禁用开始；结果后断线禁用再来一局；选卡页“断开联机” + 已完成 session 自动清理；动作大小/类型/空选校验收紧。
- 局域网生命周期收口（2026-11-30）：`close_session()` 立即摘除节点再延迟释放，同帧重建仍为 `/root/LanSession`（修 `@Node@2` 导致 RPC 路径失配）；连接失败/协议拒绝先清角色再通知 UI，选卡页单机开始按钮恢复；“返回选卡”结束联机、“再来一局”保持连接；加载前到达的结果/断线在战斗 UI 就绪后补放，LAN 模式改由 `start_payload` 判定，旧快照不再覆盖超时/断线结果；左上角联机标签收窄为 330px 三行；选卡页断线后自动清理已结束会话；重赛回选卡清空旧选角、`finished` 暂置 false，双方新一局选角送达后才可开局；合法曜彩/重投重置 60 秒无动作计时，超时快照先发再置 force_end；`lan_state` 54 项。
- IPv6 联机收口（2026-11-30）：`LanProtocol` 支持 `[::1]` 方括号、拒绝 `%zone`（Godot/ENet 实测无法建连）；主机提示去重/过滤 loopback/APIPA、全局 IPv6 与链路本地分组并放入 220px 滚动区（多网卡面板 1016px→约 567px）；`send_action` 本地预检 64 KiB；断线后 `_shutdown_peer` 关闭 ENet；客机对 `START` 做版本/双方选角校验，非法即清半开会话；选卡页建房/加入失败、连接失败会摘除空会话并清空地址提示。实际 IPv6 `::1` 握手/START/断线判胜通过；`lan_state` 54 项。
- 联机细节复查（2026-11-30）：协议升 v2，客机动作包带 `round`；主机按当前 `round/phase` 校验迟到的 yaocai/reroll/commit；动作队列改在 `_lan_host_phase()` 开始、发布“轮到你”快照前清空，修复快速回包被 `_lan_wait_remote()` 吞掉导致 60 秒超时的竞态；`_reset_peer_after_failure()`/`close_session()` 先置 `_ended` 再关 peer，防关闭时重入断线；客户端 `START/hello_ack/lobby_state/snapshot/action_ack/rematch_*` 均加结束态守卫，晚到快照不覆盖终局，终局后断线保留正常战绩文案；删除未使用的 BYE RPC（此前任意 peer 可在不判负的情况下结束对局）；选卡页 `_ready` 补查已结束/空 `role` 会话，START 场景加载失败结束会话；`%zone` 输入给出明确提示。`lan_state` 54 项；PVE 链全绿；双进程 v2 握手/大厅/START/动作 ACK/再来一局通过（探针已删）。
- 核心：v1 单机 PVE 全流程可玩；battle.gd 分步 API + 结算时序（KO 后停止、地球攻击后、连击叠加、命定锁定/重投必带）；12 角色/11 曜彩；Crypto。
- 测试：keywords 36 组 1207（`pass=1207 fail=0`）；sim 792 局；ui_play；ui_smoke；shot 八图（含人类可操作阶段选中态 `shot_dice_selected.png`、我方提交后右下块 `shot_own_selected.png` 与完整战报 `shot_log.png`）；2026-11-25 新增 soak（2000 局）/ fuzz_actions（2 万步 valid）/ ui_stress（完整 UI 对局 + 场景往返 + 泄漏检查），基线全绿。
- UI：选卡（空选/推荐曜彩/保留选择）、战斗布局、曜彩六面表、HP 条+伤害/回血飘字、效果显示、窄窗自适应、战绩页（已删折线图）、3D 真骰+重投短动画、选骰界面 3D 化（双方候选骰/敌骰为静态 3D 骰、描边选中、骰下提示；敌方骰行/骰块为玩家行的 96×132 缩小版+提示/总计，2026-11-26 第五轮移到信息条框外名字正下方）；选骰提示、状态栏独立行、确认按已选/需选启用、预期效果居中（2026-11-12 打磨）；2026-11-17 三轮界面打磨（首轮：选卡页选中态金色描边、战绩面板按内容自适应、曜彩弹窗全屏遮罩+点外部关闭、曜彩区滚动条修复；第二轮：选卡页 1280px 居中、主操作按钮金色启用态、选满提示/确认变金、日志「战报｜」前缀、战绩三列表格、Esc 关闭弹窗；第三轮：双方信息栏 20/8px 内边距、按钮长文案双行化使按钮列固定 260px、修复信息栏与确认按钮重叠、日志/玩家条上移修复长被动越出屏幕下缘）；2026-11-26 第五轮：选中金边加粗、DiceTip 上提、敌方骰块移到信息条框外名字正下方（Grid 5 列、第 6 颗换行）；2026-11-27：骰顶裁切修复（投影包围盒居中 + 按骰型放大正交 size）、八面骰主色 #FDB26B、d8/d6 静姿倾角按反馈调整、页面中心选骰合计蓝圈；骰下提示取消面数标注、可能效果浅色/确定生效金色（`_active_fx()` 供预期效果行、`_die_lit_fx()` 逐骰归属）；提示逻辑去重（`_hint_passives()`/`_yaocai_face_fx()`/`_sel_ready()`/`_fx_hint_ok()` 各单一实现，无行为变化）；开局黑块修复（敌方信息条首帧不再按未布局的 `fit_content` 撑高，第一回合投骰期间不再出现中部黑块）；第四轮复查收口（布局判据常量化 `INFO_LAYOUT_MIN_W`、`ui_smoke` 假玩家块恢复真实状态，验证链全绿）；第五轮冗余合并（金色常量收敛到 `GlossaryPanel.GOLD`、`ui_smoke._fake_player()`/`shot._fast_forward()`）+ 官方 `ScrollContainer.ensure_control_visible()` 替换效果显示滚动（用户批准；`ui_smoke` 断言末行完全可见）；第六轮复查微优化（力量混合层标注修正、`_hint_passives` 每帧预计算复用、`set_selected` 去重渲染，无规则/数值改动）；第七轮独立审计（使用曜彩保留已选骰、效果显示自动关闭、力量定义补全、pool/命定/round_le/sum_ge 健壮性，无规则/数值改动）。
- 2026-11-26 代码整理轮：新增 `ui/button_styles.gd`（选卡/战斗共用按钮样式）；`DieVisuals.make_die_instance()` 共用骰体+刻字装配；`battle_ui._obtain_view()/_prune_views()` 共用玩家/敌方骰行池化；`_phase_passives()` 共用阶段被动过滤；`DieVisuals._cube_faces()` 合并立方骰面表。验证：keywords 1206、sim 12 行、ui_play DONE、ui_smoke OK、soak 2000 局 0 失败、fuzz 20003 步 0 失败、ui_stress 30 局 + 100 次往返 290 项 0 失败 0 泄漏；shot 六图重跑并目检（无布局回归）；无规则/数值改动。
- 文档：五份文档持续同步；规则见 DESIGN §9、决策日志 §10、待办分级 §11。
- 2026-11-25 方向调整：云服务/战绩存储暂停（`server/` 原样保留，不删除、不继续投入）；优先级改为 **稳定性 → 局域网 1v1 → AI → 美术**。阶段 0 文档已重排；阶段 1 先建 `soak.gd` / `fuzz_actions.gd` / `ui_stress.gd` 再修 P0；LAN v1 已确认自动发现 + 手动 IP 兜底、昵称、会话胜负统计、再来一局。
- 2026-11-25 稳定性第一轮：三份测试已落地；`battle.gd` 入口/索引/归属/幂等守卫、`battle_ui` 异步生命周期（`_wait` 帧驱动、投骰看门狗、人类阶段轮询、输入锁恢复）、`GameStateData.sanitize`、`select_ui` 防重入、`dice_roll` 重入令牌已完成。验证：keywords 1193、sim 12 行、soak 2000 局 0 失败、fuzz 5 万步 0 失败、fuzz invalid 60 步 0 脚本错误、ui_play/ui_smoke 绿；ui_stress 30 局 + 100 往返 0 失败 0 泄漏；shot 六图复核通过。
- 2026-11-26 3D 骰外观重做：数字贴面（法线外 0.0015、单面/深度测试）、骰体全不透明、d6/曜彩用 `BoxMesh`、d4/d8/d12 用精确正多面体 `ArrayMesh`、选中/命定 `CULL_FRONT` 不透明反壳描边、d4 逐面刻字扶正。同日第二轮：敌方骰行改为玩家骰行的 96×132 缩小版（带提示、不可点击、总计）；同日第四轮按参考截图改为选骰静态视图「结果面朝玩家 + 18°/28° 上仰」（正交镜头 size 2.0，取代 62° 顶面方案）。同日第五轮：选中金边壳层 1.06→1.10、DiceTip 上提 16px 到 y664–692、敌方骰块移出敌方信息条并放到框外名字正下方（Grid 5 列、第 6 颗换行、总计在来源标题行右侧）。验证：keywords 1206、sim 12 行、ui_play DONE、ui_smoke OK、ui_stress 30 局 + 100 次往返 290 项 0 失败 0 泄漏、shot 六图目检通过；无规则/数值改动。
- 2026-11-27 骰顶裁切修复 + 八面骰配色：`DieVisuals.display_bounds()` 计算旋转后骰体（含 1.10 选中壳）的投影包围盒，`DieView._apply_rest()` 将其居中并按 `max(2.0, max(bbox_h, bbox_w/aspect)/0.94)` 自动放大正交 size（d8 约 2.5）；修 d4/d8/d12 顶尖/边角被 SubViewport 裁切。`TIER_COLOR[8]` 改为 `#FDB26B`。验证：keywords 1206、sim 12 行、ui_smoke OK、ui_play DONE、soak 2000 局 0 失败（68966 项）、fuzz 20000 步 0 失败（482914 项）、ui_stress 290 项 0 失败 0 泄漏、shot 六图目检、d4/d6/d8/d12 双尺寸包围盒探针全部无触边（探针已删）；无规则/数值改动。
- 2026-11-27 第二轮（静姿倾角 + 中心选骰合计）：`DieVisuals._display_tilt_for()` 按面数选倾角（d4 -28° 不变、d6 -14° 略减、d8 -8° 接近正视、d12 -18° 不变）；`battle.tscn` 新增中心 `SelSum` 蓝圈，`battle_ui._update_sel_sum()` 玩家阶段实时求和、敌方提交后显示 0.9s，投骰/重投/结算期间隐藏；`ui_smoke` 增加数值/标题/显隐/位置与 face-on dot 断言。验证：keywords 1206、sim 12 行、ui_smoke OK、ui_play DONE、soak 2000 局 0 失败（68966 项）、fuzz 20000 步 0 失败（482914 项）、ui_stress 290 项 0 失败、shot 六图目检（未选中中心 0、选中两颗显示实时和）、d4/d6/d8/d12 临时探针目检（已删）；无规则/数值改动。
- 2026-11-27 第三轮（全量代码审查与优化）：修受伤被动瞬伤漏记战绩（on_damaged 统一 `apply_fx`，keywords 新增断言）、骇入跨回合残留（`round_open` 重置 `hack_pending`）、投骰计时器生命周期（`dice_roll` 改帧驱动、`_animate_roll` 加 `is_instance_valid`）；统一 `FX_NAMES`/`_damage_after_defense`/`_selection_ready`/`_enemy_selected`，复用 `_face_basis` 并删除 `display_label_basis`。验证：keywords 1207、sim 12 行、ui_smoke OK、ui_play DONE、soak 2000 局 0 失败（69038 项）、fuzz 20002 步 0 失败（482976 项）、ui_stress 290 项 0 失败、shot 六图目检；无规则/数值改动。
- 2026-11-25 稳定性复查（第二轮）：同回合 API 幂等收紧——`commit_selection` 重复提交、`roll_phase` 重复投掷、提交后 `do_reroll`/`roll_yaocai` 全部拒绝（防双击/网络重放二次触发瞬伤、治愈、被动）；`round_close` 要求先 `settle`；新增玩家字段 `rolled`；`apply_fx` 对最小上下文缺键容错；`settle/round_close/round_open` 增加 attacker 守卫。测试：`keywords` 新增 `_t_api_guards`（36 组 1206）并把 `_t_field/_t_heal/_t_strength` 改为一次提交到位；`fuzz invalid` 增加确定性守卫用例；soak/fuzz 检查 `setup` 返回值与参数合法性；`ui_play` 超时改为退出码 1；`ui_stress` 首帧校验 Battle 初始化与收尾强制泄漏比较；`shot` 未到战绩页判失败。验证：keywords 1206、sim 12 行、soak 2000 局 0 失败、fuzz valid 5 万步 0 失败、fuzz invalid 60 步 0 失败、ui_play DONE、ui_smoke OK、ui_stress 30 局 + 100 往返 290 项 0 失败 0 泄漏、shot 六图复核通过。详见 DESIGN §10 同日条。

关键节点（详细裁决见 DESIGN §9/§10）：
- 2026-10-11：骇入失效修复；keywords 测试上线；平衡冻结。
- 2026-10-13：等级上限=普通骰数；受伤被动仅防御正式结算逐次且 KO 后不触发；审计五处。
- 2026-10-14~17：战绩页/效果显示/配色；核科学池对齐+11 曜彩改名；跃升先于骇入；KO 后效果停止；KO 守卫补齐。
- 2026-10-24~27：参考素材归位；效果显示改版；选卡流程/曜彩六面表/HP 条/窄窗；数据服务器暂缓（只存场次/胜场）。
- 2026-11-10：统计/横幅改实际掉血；洞穿无视防御/不触发反击；骇入全 1 抬一颗。
- 2026-11-11：3D 真骰+重投动画；KO 边界；地球攻击后；命定可重投/不可取消/重投必带；多来源连击叠加；删 HP 折线图；本轮复核（AI 不屈估值、横幅注记、升级口径/attack_after 文档修正）。
- 2026-11-12：用户裁决升级不重投、只改骰子类型保留点数（关闭 11-11 遗留疑问，代码/断言原本已一致，仅文档定案）；选骰界面 3D 化（用户「不要方框，直接选择立体的骰子」：DieView/DieVisuals、双方静态 3D 骰、描边选中、骰下提示、敌方左上 3 列网格、shot 六图；后于 2026-11-26 改为 96×132 缩小行，第五轮再移到信息条框外名字正下方）；代码去重与逐骰提示精确化（统一 `Battle.eval_cond`/静态计数、命定强制入选纳入提示穷举）、界面易读性（选骰提示/敌方骰来源标题/状态栏独立行/确认按数量启用）。
- 2026-11-17：P1 界面打磨首轮（选卡页选中态金色描边/文字色、战绩面板按内容自适应高度、曜彩弹窗全屏遮罩+点外部关闭、曜彩区滚动条修复；验证链全绿；详见 DESIGN §10 同日条）。
- 2026-11-17（第二轮）：P1 可读性与易操作性（选卡页 1280px 居中、主操作按钮金色启用态、选满提示/确认变金、日志「战报｜」前缀、战绩三列表格、Esc 关闭弹窗；验证链全绿；详见 DESIGN §10 同日第二轮条）。
- 2026-11-26：3D 骰外观重做（数字贴面、骰体全不透明、d6/曜彩 BoxMesh + d4/d8/d12 精确正多面体、CULL_FRONT 不透明反壳描边、d4 刻字扶正）；同日第二轮：敌方骰行改为 96×132 缩小版（提示、总计）；同日第四轮：选骰静态视图改为结果面朝玩家 + 按骰型上仰（正交镜头 size 2.0），取代 62° 顶面方案；同日第五轮：选中金边加粗（1.10）、DiceTip 上提、敌方骰块外移到名字正下方（Grid 5 列）；2026-11-27：按投影包围盒居中 + 按骰型自动放大正交 size（修 d4/d8/d12 裁切），八面骰主色 #FDB26B；同日第二轮：d8 倾角 -8°（正视）、d6 -14°、d4/d12 保持，并加入页面中心选骰合计蓝圈；验证链全绿；详见 DESIGN §10 同日条。

## 8. 踩过的坑（避免重犯）

- **ffmpeg 抽帧序号与选项位置（2026-12-02）**：image2 序列默认从 1 开始，开场按 `intro_%03d.jpg` 从 0 读会缺 intro_000 黑屏；`-start_number 0` 是**输出选项**，必须放在输出文件之前（放输入前报 Option not found）。本机 ffmpeg 已升级 n9.0（`/d/App files/ffmpeg-n9.0-win64-gpl-9.0/bin/ffmpeg.exe`），旧 n8.1.2 路径失效。
- **开场素材是 baked 像素（2026-12-02）**：原片骰子是全息线框/玻璃骰，改不了像素；要"真实骰子"只能换素材（VideoGen 生成后抽帧）或引擎前景叠加（用户已否决叠加）。换帧源时保留旧目录不覆盖（loop_*.jpg 仍被战斗 ambient 使用）。

- **加光层必须放在压暗层之上（2026-12-02 视觉轮）**：`Atmosphere` 用 blend_add 只加光；若插在 `BgDim` 之下，加的光会被 46–56% 的压暗再吃掉一半，选卡页几乎看不出变化。现顺序 Bg → Ambient → BgDim → Atmosphere → Vignette。改视觉层顺序后必须重跑 shot 目检，不能只看无头断言。
- **gl_compatibility 没有屏幕纹理（2026-12-02）**：`hint_screen_texture`/BackBufferCopy 真模糊在 Compatibility 渲染器不可用（本机 Intel Arc 用 gl_compatibility）。"真玻璃"只能用半透 bg + 亮描边 + 软阴影近似；不要为模糊切换渲染器。
- **shot.gd 偶发 PNG 保存占用（2026-12-02 多次复现）**：`Can't save PNG at path ...` 多为 Windows 对刚写过/刚被读取的 png 的瞬时占用（索引/杀毒/读图句柄），重跑一次即成功；不是代码 bug。核对八图时间戳确认全部更新后再目检。

- **UI 结果缓存必须带完整输入签名（2026-12-04）**：`refresh()` 的文本缓存除源文本外还比对 Label 当前值；`_fx_hints_cached_for()` 的签名必须覆盖 need/phase/char_id/unyielding/hp/strength 与 die instance id/id/sides/value/yaocai/face，缺一项都会在换骰/快照/阶段切换后显示旧提示。加缓存后用 `ui_smoke` 显式断言「输入未变复用、任一输入变化失效」，不要只靠截图。
- **状态栏缓存签名要含「临时/永久」语义（2026-12-04 验收发现）**：`_status_text_cached()` 只含力量层数/总量/回合不够；`expire=round+1` 的「下回合」临时层与永久层在 size/total 上无法区分，1 层 5 点从临时改永久会让状态栏一直停在「（下回合）」。签名必须带 `_strength_has_next_turn(p)` 位，文本与签名共用同一判据；`ui_smoke` 用临时层→永久层切换断言回归。
- **同一 Tween 不要对同一 position 排多段 tween_property（2026-12-04 硬币踩坑）**：Godot 4.7 实测后段会从开始就覆盖前段（`position:y` 多段时 y 恒 0，rotation 却正常）。抛掷高度改用一个 `tween_method` 单轨逐帧计算抛物线/回弹，旋转另开一轨；同属性多段动画要么拆成独立 Tween 并 await，要么用 tween_method。另：`gl_compatibility` 下软阴影 Gradient 贴图会显示白底方框，不要用；用展示台/圆环提供空间感。
- **禁用按钮仍会响应光标形状（2026-12-04）**：`Button.disabled` 只拦点击，不拦 `mouse_default_cursor_shape`；必须在 disabled/enabled 变化后调用 `ButtonStyles.update_cursor()`，否则防守阶段的重投、未选够的确认按钮仍显示手型。样式函数有「状态未变 return」缓存，光标同步必须放在缓存判断之前（`apply()/apply_primary()` 已这样处理）。
- **主题覆盖是 UI 刷新的主要开销（2026-12-02 第八轮实测）**：`add_theme_stylebox_override/add_theme_color_override` 每次调用都触发主题传播；战斗页 refresh 中 `ButtonStyles.apply_primary` 单项约 826µs、选卡 `_refresh_yc` 约 14.9ms/次。凡随 refresh/状态信号反复调用的样式函数，必须按「按钮+状态」缓存并在状态未变时 return，新建 StyleBox 也按状态键缓存（`ButtonStyles._applied`、`select_ui._style_sets/_style_applied`、`glossary._row_lit`）。改样式后用临时探针计时对比，不要只看截图。
- **文本缓存必须同时比对 Label 当前文本（2026-12-04）**：`refresh()` 的曜彩名/状态栏/单行战报缓存若只比较「源数据上次值」，外部直接写 Label（测试夹具、未来调试代码）后会被缓存扣住、界面停在旧文本。`_sync_yc_label/_sync_status_text` 同时比较目标 Label 的当前文本；状态缓存另存 `_status_bb_last`。新增缓存时照此处理，或用 `force` 参数显式失效。
- **Esc 关闭顺序按节点层级（2026-12-04）**：`GlossaryPanel` 在 `_ready` 最后 `add_child`，位于曜彩弹窗/完整战报之上；关闭顺序必须「效果显示 → 完整战报 → 曜彩弹窗」。原先先关战报/曜彩会把最上层效果显示留在屏幕上；改弹窗层级后同步改 `_unhandled_input` 顺序并补测试。
- **手动 add_child 的场景不是 current_scene（2026-12-02 探针踩坑）**：`change_scene_to_file` 只释放 `current_scene`；测试/探针里 `root.add_child(实例)` 的节点不会被它释放，会残留并继续接收信号。联机双进程探针曾把残留的旧选卡页（`_starting=true`）误认成再来一局的新选卡页，导致准备按钮早退、第二局卡住。探针要么自己回收旧节点，要么改用 `change_scene_to_packed`。
- **viewport `size_changed` 的 lambda 随实例释放自动断开（2026-12-02 核实，非 bug）**：Godot 4.7 对捕获 self 的 lambda 连接在对象释放时自动解绑（探针连接数 81→0，释放后 emit 无错误）。不要为它补 `_exit_tree` 断开或改方法引用，无收益。
- **快照体积余量实测（2026-12-02）**：150 局随机 AI 对局最长 27 回合，`var_to_bytes(snapshot())` 最大 6436B@第 21 回合；80 回合上限内远低于 64 KiB，**不需要**增量 hits/heals/log 协议。`snapshot()` 约 42µs/次、`var_to_bytes` 约 29µs/次。
- **tween 绑到被动画的节点（2026-12-02）**：`dice_roll` 翻滚用 `mi.create_tween()` 而非 `create_tween()`（后者绑在 DiceRoll 上）：下一次 roll 释放旧骰时 tween 随之 kill，避免残留 tween 指向已释放节点（重入/8s 看门狗强制继续路径会出现）。

- **视觉素材在无头模式要跳过（2026-12-01）**：`opening.gd`/`ambient_bg.gd`/`bgm.gd` 在 `DisplayServer.get_name()=="headless"` 时跳过纹理/音频；否则 dummy 渲染器会对 JPG/音频报 `texture_2d_initialize` 错误，且 `AudioStreamWAV`/playback 在退出时泄漏，`ui_smoke`/`ui_stress` 会出现 ObjectDB 泄漏告警。开场必须保留时间轴（不 set_process(false)），否则 ui_start 等不到自动进入起始页；开场/环境背景切场景时还有线程预取在途，`_exit_tree()` 会 `load_threaded_get()` 取回清空。
- **乒乓 0/161 不是相邻帧（2026-12-01 复核）**：循环序列是 0→…→161→160→…→1→0，0 与 161 是两端、不是首尾相接；缓存淘汰继续用 `absi(k-li) > KEEP`。曾试过 `min(|a-b|, COUNT-|a-b|)` 的环形距离，会在 0/161 附近多留约 30% 帧（约十几 MB 纹理）且无收益，已回退；不要再按“首尾相接”改。
- **选卡右侧面板宽约 578px（2026-12-02 可读性轮）**：联机状态行 `_net_bar` 必须 `AUTOWRAP_WORD_SMART` 且 `max_lines_visible=3`（超出省略）；16 字符昵称 + 双方状态会占两行，极端宽字符最多三行。右侧 `YcScroll` 210px；曜彩按钮 3 列、44px 高 + 6px 行距（4 行 194px），11 枚全部可见，省下的高度给出战信息。`InfoLabel` 行距 4、`GauntletHint` 已嵌在「单挑中科大」按钮内（2026-12-04）；角色卡 296×234，`CharScroll` 底边 905（12 张卡完整可见）。改字号/增加状态行/按钮时先跑布局探针或 `shot.gd`，不要把面板撑宽或把 LAN 按钮挤出去。
- **开场画面与点击层必须同用 cover（2026-12-01）**：`opening.tscn` 的 `Video.stretch_mode` 必须是 `STRETCH_KEEP_ASPECT_COVERED`（6），与 `opening.gd _update_overlay()` 的 `max(vp.x/1920, vp.y/1098)` 一致；若改回 `KEEP_ASPECT_CENTERED`（5），16:9 只偏约 10px，非 16:9 窗口会明显错位，烤入按钮点不到。`ui_start` 已加断言；`_update_overlay` 只在视口尺寸变化时重算。
- **音频退出要显式 stop（2026-12-01）**：`opening.gd` 的 `_audio` 与 `bgm.gd` 在 `_exit_tree()` 调用 `stop()`；否则关闭窗口/退出时 AudioServer 清理顺序可能报 `AudioStreamPlaybackWAV` 泄漏。开场已无 BGM 节点，只有原片音轨。
- **开场自动进起始页，不做开始按钮（2026-12-01 用户要求）**：`opening.gd` 在 4.54s 白光峰值自动 `change_scene_to_file("res://scenes/start.tscn")`；不要再加 StartBtn/透明点击层。`ui_start.gd` 直接等 Start，不 emit 按钮。
- **选卡单机/联机共用一版（2026-12-01）**：`select_ui.gd` 的角色卡/曜彩按钮运行时生成；`GameStateData.single_player` 已删除，联机入口由起始页 `lan_prompt` 或已有 `LanSession` 决定。单机入口隐藏联机按钮/状态行、按钮为「开始对局」；好友对决只置 `GameStateData.lan_prompt`，由 `_ready()` 自动打开唯一浮层，联机模式才显示「联机设置」/准备状态。联机双方准备后 3 秒倒计时（协议 v5 READY/COUNTDOWN/SELECTION/PAUSE，v4 为前三条），准备/倒计时期间锁定选角；「返回」结束会话回 `start.tscn`。START 负载在 `_on_lan_game_start()` 里做数组/角色曜彩校验，失败走 `_lan_start_failed()`。
- **战斗场景换皮不能丢节点（2026-12-01）**：`battle.tscn` 采用 Night-Lab 版后，当前 44 个 `%UniqueName` 与 `$EnemyBar/$PlayerBar` 必须全部存在；`RoundLabel` 从根节点移入 `RoundChip/RoundHBox/RoundVBox`，但仍保留 `unique_name_in_owner`。改场景后先跑 `ui_smoke`/`ui_lan_anim`/`ui_play`，再开双进程贯通一局。
- **BGM 的 WAV 需要手动循环**：导入的 `AudioStreamWAV` 没有 loop 元数据，`bgm.gd` 在 `play()` 前设 `LOOP_FORWARD` 且 `loop_end = length * mix_rate`；开局 BGM 在 `opening.gd` 内单独 `_setup_loop`。不要改为一次性播放。
- GDScript 字典值用 `.get()` 防缺键；`var x := dict.field` 会因 Variant 推断失败，需显式类型。
- SceneTree 测试脚本的 assert/运行时错误会中断 `_init`，后面的 `quit(0)` 不会执行，进程会挂住（ui_smoke/ui_play 均踩过）；报错后手动结束 Godot 进程。
- **新测试不要用 `assert`**：release 构建会剥离断言，且 `ui_smoke` 历史上失败时 `quit(0)` 可能执行不到；稳定性测试统一 `_check` 计数 + `quit(1)`。
- **`SceneTreeTimer` 不属于场景**：旧版 `battle_ui._wait()` 用它，场景切换后计时器仍会 timeout，协程可能在已释放节点上恢复；现改为帧驱动（`await process_frame` + `get_process_delta_time()`，每轮检查 `is_inside_tree()`）。`dice_roll.roll()` 的 2.3s 演出计时在 2026-11-27 第三轮曾改为 `await process_frame` 帧驱动，但 2026-12-02 验收复查实测起始页在投骰中切场景仍会报 `Resumed function 'roll()' after await...`；现改为**本节点 `_process` 累计 elapsed**（节点释放即停、无协程恢复），`_wait_token` 防重入逻辑保留。
- **`Battle` 公共入口的守卫（2026-11-25）**：`setup` 校验数据并返回 bool；`roll_phase/do_reroll/roll_yaocai/settle/round_close` 均有索引、阶段、骰归属、KO、每回合幂等守卫。`commit_selection` 是例外：KO 后仍接受提交（keywords `_t_ko_commit_stop` 用它验证“被击倒方 commit 不结算效果”），但所有曜彩面/攻防被动/瞬伤效果都由函数内 `winner < 0` 守卫跳过；新增入口照此办理，先用 fuzz invalid 打一遍再补合法链回归。
- **异步流程必须在每个 await 后检查 `is_inside_tree()`/token**：2026-11-25 已给 `battle_ui` 主协程、投骰看门狗、`dice_roll` 加重入/存活守卫，但新增 await 点仍要自己检查，不能假设节点还活着（`game/scripts` 现有关键入口用 `push_error`/`is_inside_tree`，不用 assert）。
- **浸泡测试复现不靠种子**：`GameRng` 是 Crypto、无种子且禁止加；失败时记录双方角色/曜彩、动作序列与掷骰结果/快照，用回放复现，不要给 `game_rng.gd` 加 seed。
- **LAN 视图置换**：现有 `battle_ui` 把“玩家 0 = 我”写死；客机不要逐处改 0，而是让网络层把快照按本地玩家重排（自己永远在 0 号位），动作再映射回真实 idx。
- **LAN 会话生命周期（2026-11-30）**：`LanSession` 必须挂 `/root/LanSession` 才能在 `change_scene_to_file` 后保留 ENet peer；不用 autoload；所有退出/测试路径显式 `close_session()`，否则会残留 root 子节点破坏 `ui_stress` 泄漏检查。RPC 节点路径两端必须一致。
- **IPv6 地址（2026-11-30）**：`[::1]` 方括号可输入；`fe80::…%12` 这类 `%zone` 在 Godot/ENet 下 `create_client()` 返回成功但无法完成握手，`LanProtocol.valid_ip()` 已拒绝；跨机请优先用双方可路由的全局 IPv6。主机地址提示去重/过滤 loopback/APIPA，并放入 220px `ScrollContainer`，多网卡机器不会把浮层撑出屏幕。
- **断线后不保留监听（2026-11-30）**：`_end_for_disconnect()`/终局断开调用 `_shutdown_peer()` 关闭 ENet；旧会话不能“再来一局”，也不能接受新客机，必须回选卡重新建房/加入（符合不重连口径）。
- **LAN 再来一局竞态**：客机回到 `select.tscn` 后 `_ready()` 发 `enter_lobby`；主机 `can_host_start()` 同时要求双方选角合法与 `client_lobby_ready=true`，否则 START 可能早于客机绑定 `game_start` 而丢失。`_maybe_start_rematch` 先清 `client_lobby_ready` 再发 REMATCH_GO。
- **主机侧 RPC 必须过握手（2026-12-01）**：`_rpc_lobby_enter/_rpc_lobby_select/_rpc_battle_ready/_rpc_action/_rpc_rematch_request` 统一要求 `handshake_done`，大厅类还要求 `not game_active`；否则 ENet 已连但未完成 HELLO 的半开连接也能改选角/发动作。新客机连接时还要清空 `client_sel/client_lobby_ready/client_battle_ready`，不能继承上一个连接的大厅状态；改联机 RPC 时先把门槛写进函数首行，再做业务校验。
- **客机 RESULT 的两件事（2026-12-01）**：比分以主机 `score` 为准（缺失/非法才按 winner 累加）；结果到达时除 `_lan_result_pending` 外还要结束当前人类阶段（`_phase_done=true; _human_active=false`），否则异常 winner（-1）会让 `_human_phase` 一直等 ACK/输入，`_run_lan_view` 无法收面板；晚到的动作 ACK 也不能再恢复输入（`_on_lan_action_ack` 同时检查 `_lan_result_pending`）。
- **快照体积有余量（2026-12-01 实测）**：随机策略 1500 局中 `Battle.snapshot()` 最大约 6.4 KB（第 16 回合），远低于协议 64 KiB；80 回合上限内不需要裁剪 log/hits/heals，但若未来加入更长日志/更多事件，先复测 `var_to_bytes(snapshot()).size()`。
- **快照恢复不能逐帧空转（2026-12-01）**：客机开局同一 revision 只尝试一次（`_lan_boot_rev`），坏快照等更新 revision 再试；连续 3 份恢复失败直接以“状态同步失败（快照无效）”收局，不能静默停留在旧状态继续显示。
- **联机视觉对称的验证方法（2026-12-01）**：只看终局结果不够；用两个真实进程跑完整场景，逐 revision 记录 `meta/data` 哈希、视图置换后的规范化状态签名（主机固定 [主机,客机]，客机取 [1,0]）、每局 `roller.finished` 次数，并对比客机 revision 是否从 1 连续；再开两个窗口抓同回合骰面/动画/战绩截图目检。探针与截图验证后删除。
- **LAN 动作队列清空时机（2026-11-30）**：必须在发布“轮到你”快照前清旧意图，不能放在 `_lan_wait_remote()` 里；动作包从协议 v2 起带 `round`，主机按当前 `round/phase` 拒绝迟到包。两端必须同版本，旧客户端在 HELLO 阶段被拒绝。
- **LAN 结束态守卫（2026-11-30）**：`_reset_peer_after_failure()`/`close_session()` 先置 `_ended` 再关 peer；客户端 `hello_ack/lobby_state/start/snapshot/action_ack/rematch_*` 均拒绝结束态消息。不要重新加未校验 `any_peer` 的 BYE RPC（已删除）。
- **LAN 超时用真实时间**：`battle_ui` 用 `Time.get_ticks_msec()` 计时，不能用 `SceneTreeTimer`/`_wait`（受 `Engine.time_scale` 影响；测试会加速动画，超时不能跟着加速）。
- **LAN 测试探针不要写成无限等待**：双进程探针必须有帧上限（现用 3000 帧/局）并在失败时 `quit(1)`；场景切换后不要访问已释放的场景节点（如 `_starting`），否则脚本异常会中断协程而进程不退出，看起来像网络挂死。2026-11-30 实际踩过。
- **`_ctx_a/_ctx_d` 不能是空字典**：`settle()` 在未 commit 的异常路径会读 `_ctx_a.flags`；`setup/round_open` 统一用 `_empty_ctx()`（含 flags/sel/values/atk_value/bonus/face_points），否则 fuzz 的“未 commit 就 settle”会脚本报错。
- **同回合 API 幂等（2026-11-25 复查）**：`commit_selection` 用 `p.sel` 非空判定“本回合已提交”，重复提交直接拒绝；`roll_phase` 用 `p.rolled` 每回合只投一次；`do_reroll`/`roll_yaocai`/`yaocai_usable` 在提交后一律拒绝；`round_close` 必须先 `settle`（`_settled` 为 true），否则返回 false。`keywords.gd` 里原先“`_basic()` 后改骰重提”的 `_t_field/_t_heal/_t_strength` 已改为一次提交到位；新增摆状态用例不要再重提同一方。`battle_ui._human_active` 仍保留为界面层第一道锁。
- **`ui_stress` 在 `_init` 里 `add_child` 后必须先 `await process_frame`**：否则第一局 `@onready` 变量还是 null，脚本错误会让场景不被释放，表现为“1 个根节点 + 几十个 Timer”的假泄漏（2026-11-25 实测踩过）。
- **共享 UI 组件（2026-11-26；选卡页按钮样式 2026-12-01 改版）**：战斗页按钮样式统一 `ButtonStyles`；选卡页 Night-Lab 样式集中 `select_ui._style_primary/_style_outline/_apply_card_style/_apply_dice_style`（不再调用 `ButtonStyles.apply`）；骰子网格+刻字统一 `DieVisuals.make_die_instance()`；玩家/敌方骰行池化统一 `_obtain_view()/_prune_views()`；预览与逐骰提示的阶段被动统一 `_phase_passives()`；提示被动三重过滤统一 `_hint_passives()`、曜彩面效果取表统一 `_yaocai_face_fx()`、就绪判断统一 `_sel_ready()`、不屈一次性过滤统一 `_fx_hint_ok()`；预期效果行用 `_active_fx()`、骰下金色用 `_die_lit_fx()`（逐骰归属）。新增同类逻辑先复用，不要复制粘贴。
- **`RichTextLabel.fit_content` 在宽度未布局时会把最小高度算成上千像素**：`_show_summary()` 与 `_sync_enemy_row()` 都踩过——必须等一帧（`await process_frame`）或先判实际宽度（如 `enemy_passive.size.x >= 100`）再用最小高度，否则面板/信息条会被撑成大黑块（2026-11-27 开局黑块即此因）。
- **`ScrollContainer.ensure_control_visible()` 要等布局完成才能定位**：效果显示弹窗打开当帧行高/视口未定，`GlossaryPanel._scroll_to()` 连续 6 帧每帧调用一次（连点/关闭用 `_scroll_seq`/`visible` 作废旧滚动协程）；官方实现按实际可见区域滚动，末行贴底完整显示，不要再手写 `scroll_vertical`。`ui_smoke` 断言末行矩形完全位于 `_scroll` 视口内。
- **状态栏力量可能是混合层**：地球 `strength_set` 写入永久层（`expire=-1`），理实积淀追加「下回合」临时层；判断「（下回合）」标记必须遍历整个 `strength` 数组，不能只看 `strength[0]`（2026-11-27 第六轮修复）。
- **起始页骰盘不要改战斗投骰参数**：`start_ui` 通过 `DiceRoll.roll(..., spread=TRAY_SPREAD=2.1)` 放大起始页镜头/摆位，并用 `TRAY_SPREAD` 同步缩放骰盘；战斗调用默认 `spread=1.0`，不要在 `dice_roll.gd` 里写死起始页尺寸。起始页固定 2 顶刊论文 + 2 六面 + 1 八面，点击区域是覆盖整个骰盘的无样式 Button（`focus_mode=NONE`），投骰期间 `mouse_filter=IGNORE` 防重入；叠在按钮上的 `Badge/Legend/Hint` 三个 Label 必须保持 `MOUSE_FILTER_IGNORE`，否则会挡住局部点击。
- **联机会话只在选卡页建立（2026-12-01 统一后）**：起始页两种模式都只切 `select.tscn`，不创建/不保留会话；好友对决只置一次性 `GameStateData.lan_prompt`，由 `select_ui._ready()` 打开浮层，再在浮层内建房/加入。已有会话（再来一局回选卡）仍由 `select_ui` 绑定并 `enter_lobby`。
- **`restore_snapshot()` 必须两阶段**：先在普通数据上校验骰面/玩家/ctx/stats/hits 的类型、id 引用和值，全部通过后才复用/创建 Die；嵌套的 `strength` 项（`n/expire` 必须 int）、`face_counts`（int→int）、`stats.fx`（字符串→int）也要校验，否则坏包会在 `strength_total`/`_summary_text` 里裸访问崩溃。旧实现边校验边改现有 Die，遇到后面的非法玩家/ctx 会留下“改了一半”的状态（2026-11-30 修复，`lan_state` 有“骰面合法+玩家/ctx 非法不污染”断言；2026-12-02 补嵌套守卫）。
- **LAN 主机 commit 分胜负不能提前 break**：`_run_lan_host()` 与 PVE 一样，即使 commit 阶段已 `winner>=0` 也要 `settle()/round_close()`；否则 `battle.round` 不 +1，战绩“总回合数 = round - 1”会少 1（首回合甚至显示 0）。阶段开始前清 `big.text`，新回合/新阶段不残留上一回合结算大字。
- **客机新回合清本地高亮**：客机的 `_sel` 只在 `_human_phase()` 清，`_apply_net_snapshot()` 收到 `kind=start/round_open` 也要清，否则对手阶段/新回合仍显示上回合已选骰金框。本地 commit 的快照已在 `_on_confirm()` 发布，`_lan_host_phase()` 不要再重复发。
- **使用曜彩不要清空已选骰**：`_need` 在阶段开始时已确定，追加曜彩骰不会改变它；`_on_yc_use()` 不再 `_sel.clear()`，命定面由随后 `refresh()` 自动补入（2026-11-28 第七轮修，`ui_smoke` 回归）。
- **效果显示是非模态面板**：确认/重投/使用曜彩/打开曜彩弹窗/进入战绩页时必须调用 `battle_ui._close_glossary()`，否则面板会盖住结算/战绩页；不要只依赖 Esc/关闭按钮（2026-11-28 第七轮修）。
- `str.replace` 不接受函数回调（Python 习惯会踩）。
- Node 未入树时 `look_at` 报错 → 用 `look_at_from_position`。
- tscn 手写时新增 ext_resource 必须同步改 `load_steps`。
- 模拟/正式共用同一 RNG 通道（Crypto），不要为复现性私加种子（用户禁止）。
- 界面视觉问题（字号、醒目度）无头测不出：改布局/字号先跑 tests/shot.gd 截图自核，再提醒用户开窗确认。
- 读 xlsx 用 Python zipfile 解 `xl/worksheets/sheetN.xml` + `xl/sharedStrings.xml`：单元格 `t="s"` 时 `<v>` 是 sharedStrings 下标，需映射回原文（直接读 `<v>` 会得到数字索引）。
- **CenterContainer 下的 ScrollContainer 最小高度为 0**：选卡页改居中列后，CharScroll 不给固定最小高会把角色网格压成 0 高（2026-11-17 截图复现）；固定最小高 330 后正常。新增居中布局里的滚动区时同样检查。
- **锚定右下的 VBox 会被长文案撑宽并向左扩展**：战斗按钮列名义宽 260px，「重投所选5颗（剩2次）」在默认 32px 字号下单行最小宽 333px，整列因此左移压住玩家信息栏（2026-11-17 探针复现）。按钮文案必须双行或缩短；`ui_smoke.gd` 已加最长文案 `combined_minimum_size.x <= 260` 回归断言。
- **信息栏默认 panel 样式 content margin 为 0**：文字会贴黑框；`battle_ui._pad_info_bar()` 复制主题样式后加左右 20/上下 8px，并设 `clip_contents=true` 防止内容越界。
- **面板最小尺寸会撑破固定 offset**：`PanelContainer` 内容最小高超过 offset 高度时会向下增长（不是裁切）。玩家条原 y936 + 长被动/状态最小高 162 = 越出 1080 下缘；现日志收为 y872–910、玩家条上移 y910，被动/状态 22px，最坏 1072 仍可见。改信息条字号/内边距后必须复测最坏组合。
- shot.gd 必须开窗跑（不加 --headless），会闪窗后自动退出，属正常；纯无显示环境跑不了。
- settle() 中改骰点数的效果（跃升/骇入）必须放在攻防值求和之前，否则伤害用旧值——骇入曾因此整体失效（2026-10-11 修复）。
- **「攻击后」类被动不能在 commit_selection 里结算**：地球的 `strength_set` 若在 commit 写入力量，settle 重算攻击值时会把它吃进本次伤害（用户 2026-11-11 裁决：攻击后必然在结算后触发）。现实现放在 `settle()` 内攻击结算之后（中毒之前），`_ctx_a.atk_value` 已更新为跃升/骇入后的最终攻击值；新增 attack_after 效果时沿用此处。
- **连击多来源已改为计数**：`apply_fx` 写 `flags.combo_count`（不是 `flags.combo`），`settle()` 按次数逐段结算、`summary.combo_n` 记实际段数；写测试/探针直接摆上下文时用 `combo_count = N`。多来源骇入仍是布尔 `hack_pending`（用户暂缓叠加），不要误改成计数。
- **`round_open()` 必须清空 `_ctx_a`/`_ctx_d`/`atk_value`/`def_value`**：攻方 commit 瞬伤致胜时防御阶段会被跳过，若不清空，settle 会读到上一回合的 bonus/攻防值（2026-11-11 修复）；新增跨阶段缓存时同样在回合开始重置。
- **AI `_trigger_bonus()` 的条件判定必须与 `eval_cond()` 口径一致**：2026-11-11 发现 `all_same` 只判「非空」，导致生命学院防御任意组合都被估成不屈 +6；改 AI 评估时逐条件对照 `eval_cond`，改完跑 sim 观察。
- `roll_yaocai()` / `do_reroll()` 现在自带入口兜底（统一过 `yaocai_usable()` / `rerolls > 0`）：新增调用点不要绕过；直接改 `p.dice`/`yc_uses` 的旧写法会绕过计数与 KO 守卫。
- **命定骰不可取消选中，且重投必带**：`battle.is_mingding(d)` 是唯一判定；`commit_selection` 强制入选、`do_reroll` 强制把命定骰加入重投并**返回实际重投集合**。调用 `do_reroll` 后要用返回值驱动动画（人类/AI 已改），不要继续用传入的 picks，否则强制加入的命定骰不会被演出（2026-11-11）。
- `battle_ui._on_confirm()` 在 commit 后立即把 `_human_active=false`：commit 可能有瞬伤，信号恢复前若再次点击会二次提交（2026-11-11 加固）；新增确认/提交类入口时同样先锁输入。
- 骇入在对手全部已选骰为 1 时会把其中一颗 1 抬到 2（不是 bug，用户 2026-11-10 裁决）；不要改成「≤2 时不变」。
- 攻/防等级可被被动无限累积（数学洞穿+1、AI学院受伤≥8 双等级+1），超过骰池上限会令 AI 组合枚举空数组越界、人类软锁——selection_count 已钳制到可用骰数（2026-10-13 修复）；今后新增「等级+N」类被动时注意此上限。
- `round_close()` **无条件** `round += 1`（终局那一回合也加），所以任何「总回合数」展示都要用 `round - 1`；2026-10-14 重写战绩页时忘了这点，把 10-13 的修复覆盖成差一 bug（10-15 修回）。
- **重写既有 UI 模块前，先读该模块在 DESIGN §10 / 本节 §8 里的历史修复记录**——战绩页两次翻车都是重写时丢了旧修复。
- 只在 `_ready`/`_refresh_static` 里求值一次的界面元素不会自动更新：凡随对局变化的文本（如攻/防等级徽章）必须存引用并挂进 `refresh()`（2026-10-15 修复）。
- **化学「升级」只提升骰型/最大面数，保留当前点数，不重投**（用户 2026-11-12 裁决确认；DESIGN §2/§9；`_t_upgrade` 断言「升级当回合保留点数」）。不要给 `upgrade_sel` 补重投逻辑。
- `eval_cond()` / `apply_fx()` 的 `match` 未命中是**静默失败**（返回 false / 什么都不做），条件或效果字符串拼错不会报错、只会"没效果"；新增被动后必须写 keywords 断言确认真的触发了。
- Godot 4.7 的 `RichTextLabel` 没有 `set_bbcode()`：赋 `.text` 并把 `bbcode_enabled = true`；可点击词用 `[url=...]` + `meta_clicked` 信号（效果显示入口即此机制）。
- 界面上「扣血」要用实际值：`Battle.hits[*].amount`、`stats.dmg_taken/dmg_dealt` 均为扣血前后差值；`s.dmg`（横幅「主伤害」）是名义伤害，溢出/不屈时与「共掉血」不同（2026-11-10 起 stats 也改为实际值）。
- 固定尺寸 + 锚定的弹窗（曜彩/效果显示/战绩面板）在视口宽度小于基准时会溢出：按 `get_viewport_rect()` 收窄后，还要同步处理**内容最小尺寸**（曜彩六面卡固定 170 最小宽度会把弹窗重新顶宽，须按列数降最小宽度或降列）；基准 1080p 尺寸不变（2026-10-25）。
- 重投 3D 演出：不要调用整轮 `roll` 显示双方骰行，用 `battle_ui._animate_roll(picks, idx, true)` 只滚本次重投的骰（约 1.3s，期间锁输入）；`dice_roll` 的 spec/mesh/material 缓存键必须区分骰型（曜彩按名称），新增骰型/改面表时同步检查，否则标签或颜色会串。
- 批量血量飘字要按目标处理：敌方信息条在屏幕顶部，向上叠会把第二笔顶出屏幕——敌方用较小字号并左右排开，我方从底部向上叠（2026-10-25 探针、2026-12-02 回血/位置收口）。
- HP 事件流用 `_hit_seen`/`_heal_seen` 游标逐条消费，不要用 `array.slice()` 每帧复制；快照恢复会重建数组，游标越界要回落到 `size()`。`heal()` 的内部调用必须传明确玩家索引（`apply_fx` 的 `holder_idx`、虹吸的攻方索引），否则两名玩家字典相等时 `players.find()` 可能命中错误目标；`restore_snapshot()` 会拒绝非法 hits/heals target/amount。
- AI 工具的 Grep 偶发漏报（字符串明明存在却 "No matches found"）：换个 pattern 或直接 Read 文件确认；ripgrep 默认不支持 look-behind（`(?<!x)` 会直接报错），需要"排除某前缀"时改为全量匹配再人工筛。
- 结算横幅有两套口径：`s.dmg`/`s.dmg2` 是结算公式算出的名义伤害（`dmg2` 为所有连击段合计，含洞穿/力场判断），`hp_before - hp_after` 才是守方实际共掉血（可含连击/荆棘自伤/中毒）；展示时不要用一个替代另一个；战绩统计、伤害/回血飘字一律用实际值（2026-11-10 改动，旧「stats 名义口径」约定已废弃）。
- 洞穿/力场/反击的边界：力场只挡非洞穿的主伤害与连击各段；洞穿取攻击值、破力场，且不满足反击的「防御值更大」条件（`settle()` 反击条件必须保留 `not summary.pierce`）；瞬伤/荆棘/中毒不吃力场（2026-11-10 修正，旧实现洞穿仍会触发反击）。
- 3D 骰面数字用每个面挂 `Label3D`：Label3D 文字面朝本地 +Z，须用「面法线当 +Z、投影 up 当 +Y」构造 Basis；`double_sided=false` 防止背面反字；数字大小按面内切圆半径算（1.35×inradius/字号）。Godot 4.7.2 没有内置正四面体/正八面体/正十二面体 Mesh（只有 `BoxMesh`），d6/曜彩用 `BoxMesh`，其余用精确正多面体顶点生成 `ArrayMesh`；自定义网格必须按 Godot 顺时针正面绕序 `[0,i+1,i]`，否则 `CULL_BACK` 显示的是内壁。数字贴面只沿法线外移 0.0015，单面且开深度测试；d4 逐面预旋转刻字，使该面作为结果面停姿时数字尽量竖直（2026-11-26）。正十二面体面法线由顶点凸包支撑面算法生成（2026-11-11）。
- KO 后边界：所有扣血/治疗/改点的循环必须逐迭代或逐效果检查 `winner`；commit 瞬伤致死后 `settle()` 仍会先跑跃升/骇入（已加 winner 守卫）；`battle_ui`/`driver` 在攻方 commit 致死后跳过阵亡方防御阶段；`damage()`/`heal()` 对 HP≤0 目标直接返回（2026-11-11）。
- **选骰界面 3D 化（2026-11-12）的必守点**：每颗骰必须独立 `SubViewport` 且 `own_world_3d=true`（共用世界会让各骰的相机/灯光/网格互相干扰，出现错位或空白）；静态骰用 `UPDATE_ONCE`（`UPDATE_ALWAYS` 会让 N 个 SubViewport 持续烧 GPU，改骰面/描边后手动重渲染一次）。
- **`refresh()` 只能增量刷新骰行**：`_sync_dice_row`/`_sync_enemy_row` 按 Die 复用 `_die_views`/`_enemy_views` 池，不要每次重建 DieView/SubViewport（会掉帧、闪白）；`_on_die`/`_sel`/命定锁定/重投接口保持不变。
- **`SubViewport.size` 必须与 cell 渲染区一致**（普通 128×108、敌方 96×96）；`SubViewportContainer.stretch=false` 时容器最小尺寸取子视口尺寸，因此尺寸设 0 会被布局压成空白。改 cell 尺寸要同步 SubViewport 与镜头。
- **静态 3D 骰的裁切**：正交 `size` 不是固定 2.0——`DieView._apply_rest()` 用 `DieVisuals.display_bounds()` 算投影包围盒（含 1.10 选中壳，敌人若被选中也不裁），把 pivot 沿镜头 right/up 移到渲染区正中，并按 `size = max(2.0, max(bbox_h, bbox_w/aspect)/0.94)` 自动放大；d8 上下尖会把 size 顶到约 2.5。改 `display_rotation`/`TIER_RADIUS`/镜头/壳层比例后必须重跑包围盒探针（读 SubViewport alpha 边界，不能只看截图猜）；`FIT_MARGIN=0.94` 同时覆盖悬停 1.04 放大余量。
- **静姿倾角按骰型而不是一个常量**：`display_rotation()` 由 `_display_tilt_for()` 按面数取倾角（d4 -28°、d6 -14°、d8 -8°、d12 -18°）；改某个骰型的倾角不要动 `_rest_rotation()` 的投骰物理停姿，也不要把 d4 的 -28° 复用到 d8——用户明确要求 d8 结果面接近正视。
- **中心选骰合计 `SelSum` 与结算共用页面中心**：由 `_active_idx`（0=我方/1=对方/-1=无人）决定显隐与蓝/红配色，只在有人选骰且非演出/结算/终局时显示；隐藏分 `_sum_anim_hidden`（投骰/重投/曜彩演出）与 `_sum_phase_hidden`（结算/终局/超时/断线）两态，动画结束只清动画标志。投骰/重投/结算前必须收起，否则会和 `Big` 结算文字重叠。敌方 `p.sel` 必须按 `p.dice` 过滤（曜彩骰移除后仍可能留在 sel），求和统一 `Battle.dice_sum()`。
- **选中描边壳是 `CULL_FRONT` 不透明反壳**：选中壳放大 1.10、命定壳放大 1.06、只渲染背面，在骰子轮廓外形成描边；骰体本身 `CULL_BACK` + `TRANSPARENCY_DISABLED`。旧实现因自定义网格绕序反了，只能 `CULL_BACK` + 半透明 additive 发光，已废弃；不要再把壳或骰体改成半透明/发光（压暗只改 RGB，alpha 保持 1）。
- **骰下提示 `RichTextLabel` 的 `mouse_filter` 不能设 `IGNORE`**（否则关键词点不到），点击 3D 骰本体由上部无边框 Button 承担，两者区域不要重叠。
- **敌方骰块在信息条框外、名字正下方**：`EnemyDiceBlock` 是 root 直系子节点（x = 敌条左 + 20）→ `EnemyDiceHead`（来源标题）+ `EnemyDice`（`GridContainer`，5 列，第 6 颗换行）+ 骰行**下方**的 `EnemyDiceTotal`（28px，仅提交后显示）。每个 DieView 用 `setup_enemy()`（96×132：3D 96×96 + 36px/13px 提示），不可点击；与玩家骰共用 `DieVisuals.display_rotation`/正交镜头（按骰型自动放大 size）/灯光/材质，只是尺寸缩小。信息条只按名字/被动/状态内容收紧，不再为骰块预留高度。块宽上限 680（不越过居中横幅文字）；改列数/尺寸必须同步 `_sync_enemy_row` 的 `block_w`/`block_h` 计算。`en.sel` 在 round_close 后仍可能含已移除的曜彩骰，展示/总计前必须按 `en.dice` 过滤。
- **状态栏必须独立成行**：`EnemyStatus/PlayerStatus` 是信息条 VBox 的第三行（被动下方），不要塞回名字/HP/HP 条所在的 HBox——长状态会把 HP 条挤窄或把文本顶出条外。1080p 下 3 行仍放得下，`shot.gd` 自检可确认。
- **逐骰提示只有一套条件口径**：`_die_fx_hints()` 用 `AIController.combinations()` 穷举「刚好 need 颗且含全部命定骰」的选择，再用 `Battle.eval_cond()` 判定；新增骰值相关条件时把 `c.t` 加进 `HINT_COND_TYPES` 即可，不要另写近似判断（曾因忽略命定强制入选误报 sum_ge）。当前白名单 `has_pair/pairs_ge/all_eq_value/all_even/all_same`；对子类只标在能凑对的骰下、选中对子即可金；网安 `sum_ge`、地球 `not_all_eq_value`（力量×50%）按用户 2026-11-27 裁决不逐骰标注。
- **`shot.gd` 现为九图**（`shot_dice_selected.png` 截人类可操作阶段的静态选中态并模拟敌方已提交；`shot_roll.png` 在真实 `_animate_roll(pick, 0)` 演出中不 await、等 24 帧抓翻滚中间帧；`shot_own_selected.png` 截我方提交后右下所选块 + 中心敌方红色骰子点数；`shot_log.png` 截完整战报面板）：脚本等到人类首个可操作阶段（进攻或防御）直接截图；若人类首次操作前已分胜负则换一局（最多 4 次）。`shot_roll.png` 补上翻滚中间帧；停骰姿态/骰子尺寸仍建议开窗或临时探针核对。
- **服务端（`server/`）实现要点（2026-11-12）**：
  - SQLite 用 WAL + 写事务 `BEGIN IMMEDIATE` + `busy_timeout=5000`，应用层遇 `locked`/`busy` 有限重试；每次调用独立短连接、不跨线程共享连接；单实例部署，别并行起第二个写进程。
  - `event_id` 幂等必须在同一写事务内完成「查重 → 写事件 → 计数 → 清理」，重复提交返回 `duplicate: true` 且不计数；每玩家只保留最近 2000 条幂等记录。
  - token 只在注册响应返回一次，服务端只存 `SHA-256(token)`（配 pepper 时 HMAC-SHA256、常数时间比较）；pepper 设置后不可更改；日志/响应不得出现 token。
  - 默认只监听 `127.0.0.1:8080`；手写 `http.server` 有边界（契约：请求体上限 8 KiB、不支持 chunked；单进程），公网/HTTPS 交给 nginx，只有前置可信反代时才开 `WARRIOR_STORE_TRUST_PROXY=1`。

## 9. 未决事项（等用户输入；当前无阻塞项，v1 可完整游玩）

1. **开窗 playtest 反馈**：2026-11-27 第二轮的 d8/d6 静姿倾角（d8 -8° 正视、d6 -14°）与页面中心选骰合计蓝圈，2026-11-26 的 3D 骰外观重做（数字贴面/全不透明/精确正多面体/选中反壳描边/d4 刻字/选骰静态视图结果面朝玩家 + 按骰型上仰）及同日第五轮（选中金边加粗、DiceTip 上提、敌方骰块移到信息条框外名字正下方、96×132、Grid 5 列）需要用户亲眼确认；2026-10-15 修的攻/防等级徽章成长、曜彩骰 3D 演出、战绩页总回合数，此前的效果显示/选卡流程/配色，2026-10-25 新增的双方 HP 进度条、非主伤害飘字与窄窗弹窗，2026-11-10 的结算横幅「主伤害/共掉血/连击」与战绩统计实际扣血，2026-11-11 的 3D 真骰型/逐面数字/放大，2026-11-12 的选骰界面 3D 化（候选骰/敌骰立体骰、描边选中、骰下提示），以及 2026-11-17 三轮的选卡页选中态/1280px 居中、战绩面板尺寸与三列表格、曜彩弹窗遮罩、主操作按钮金色启用态、日志前缀与选满就绪态、信息栏内边距/按钮列防重叠/长被动边界，都需要用户亲眼确认（视觉问题无头测不出）。2026-11-25 起优先稳定性/LAN，视觉细修按 playtest 反馈随时插入。
2. **P3 AI 强度改进（原 P2）**：2026-12-05 已完成（7 院参考策略 + 后补五院/防御 + `tests/ai.gd` 55 项），待用户实玩体验；剩余缺口见 DESIGN §11 P3。
3. **参考录屏 mp4 已不在仓库**：后续若需对照原作演出/节奏，请用户重新提供（抽帧仍在 `_frames/`）。
4. ~~scratch 清理~~ 已完成（2026-10-24：`_frames/probe_*.png` 与 `_xlsx/` 解包产物已删，`original-backup.xlsx` 保留）。
5. 历史 ⚠ 规则提案均已由用户裁决关闭（见 DESIGN §9/§10）；2026-11-10 的骇入与洞穿/反击也已完成裁决；2026-11-11 全量排查新发现 3 条口径中，地球攻击后时序、命定重投、多来源连击叠加均已裁决关闭，多来源跃升/骇入按用户指示暂缓（见第 8 条）。
6. **联机战斗数据存储（原 P3；2026-11-25 起暂缓）**：2026-10-27 暂缓、曾排在 PVP 之后；2026-11-25 用户决定云服务/战绩存储整体暂停，`server/` 保持原样、不删除、不继续投入，Ubuntu 部署验收暂停；恢复前需用户明确指示并重新裁决公网/隐私/反作弊等口径。其余历史口径与验证状态见下：**2026-11-12 用户指示先落地独立服务端**，服务端已实现（`server/`，Python 3 标准库 + SQLite、零第三方依赖、默认只监听 `127.0.0.1:8080`）。口径不变：只存每位玩家的 PVE/PVP 场次与胜场（胜率查询时计算），服务端生成唯一玩家 ID，玩家可自取昵称（可重名，展示带短 ID），PVE/PVP 分开存储与展示；不存每场对局明细，**也不统计伤害/扣血、回合数、角色/曜彩使用等任何其他数据**。**状态：本机单测 131 项（2 项 POSIX-only 跳过）与冒烟通过；2026-11-14 完成多轮健壮性复核与文档完善；待用户在 Ubuntu 24.04 VM 按 `server/README.md` 部署验收**。排行榜/公网入口/隐私保留期仍待裁决；客户端未接入（本轮不改 `game/`），PVP 与客户端接入顺序不变。详见 §11。
7. ~~骇入规则待裁决~~ 已于 2026-11-10 裁决：对手全部骰子为 1 时把其中一颗 1 抬到 2（保持现有实现，已有回归断言）；洞穿与反击同日澄清并修正（带洞穿不触发反击）。
8. **多来源跃升/骇入叠加（用户 2026-11-11 指示暂缓）**：多来源连击已于同日裁决为叠加并落地（`combo_count` 计数 + 逐段结算）；骇入现仍为布尔 `hack_pending`（信息学院被动 + 网络渗透面同场时只改 1 颗），跃升无多来源授予路径。用户表示「暂时还不会有多来源的跃升和骇入吧，这个先放一放，等以后再说」，故暂不改代码；日后重启时参考连击的计数方案。~~地球「攻击后」力量是否影响本次伤害~~ 已于同日裁决：不影响，攻击结算后生效；~~命定骰能否被重投~~ 已于同日裁决：可以，但不可取消选中、重投时必须一起重投，重投后仍须用于结算。
9. **局域网 v1 口径（2026-11-30 实现完成，待实玩验收）**：主机权威；**仅手动 IPv4/IPv6 + UDP 42420**（自动发现/42421 暂缓）；昵称 1–16 字符；连续对局会话胜负统计 + 再来一局；允许镜像；断线方判负/不重连；单步 60 秒超时；v1 不做观战/重连/跨会话持久化。实现见 `scripts/net/`、`tests/lan_state.gd`；临时双进程 loopback 已跑通并删除。待用户同机双窗 + 同 Wi-Fi 两台机确认防火墙/地址显示/终局再来一局。

## 10. 交接指引（新设备 / 新软件 / 新模型）

1. 把整个 `D:\warrior party\` 文件夹原样拷贝到新设备，或 git clone 本仓库（分支以远端当前分支为准）。注意：git 只含已跟踪文件（参考录屏 mp4 从未入库、现已不在磁盘）；`game/.godot/` 可不带（首次 import 自动重建）；`_frames/`、`_xlsx/` 为 scratch（`_xlsx/original-backup.xlsx` 必须保留）。
2. 新设备装 Godot 4.7.2 并加入 PATH（保持 exe 全名 `Godot_v4.7.2-stable_win64.exe`，见 GODOT_GUIDE.md §1）；装 Python 3.x（解析/改 xlsx 用；服务端测试另需 Python 3.10+，本机 3.13、Ubuntu 24.04 自带 3.12，零第三方依赖）；ffmpeg（仅重新抽帧时需要）。
3. 打开项目后按顺序读：`AGENTS.md`（硬规则 + 常见任务菜谱）→ 本文件（§5.1 代码索引、§5.2 字段词典、§8 坑）→ `DESIGN.md`（规则与决策日志，尤其 §5.1 合法取值、§9 已定约定、§11 待办）→ 需要细节时 `README.md`（文件清单）/ `GODOT_GUIDE.md`（引擎操作）。
4. 跑一遍 §6 验证链确认环境可用：`--import` → `keywords.gd`（应 `pass=1207 fail=0`）→ `sim.gd`（792 局，每角色 132 局胜率表）→ `ui_play.gd`（应 `UI PLAY DONE`，约 5-10s）→ `ui_smoke.gd`（应 `UI SMOKE OK`）→ `soak.gd`（应 `SOAK OK`）→ `fuzz_actions.gd`（应 `FUZZ OK`）→ `ui_stress.gd`（开窗，应 `UI STRESS OK`；默认 10 局 + 50 次往返，深度压力加 `--games=30 --cycles=100`；`--headless -- --mode=lifecycle` 只跑生命周期）；改布局再跑 shot.gd 并 Read 九张截图。
5. 继续工作的规矩：数值/规则改动必须先列方案给用户批准并同步 xlsx 与文档；每次用户反馈逐条落实后写入 DESIGN.md §10/§11；改完代码必须无头验证（keywords + sim + ui_play + ui_smoke + soak/fuzz，改布局加 shot.gd）再汇报，视觉最终由用户开窗确认；稳定性测试失败时记录动作+掷骰结果回放，**不要给 `game_rng.gd` 加种子**；不擅自 git commit。
6. 服务端（`server/`）验证（**2026-11-25 起整体暂缓，以下命令仅供将来恢复时参考**）：`cd server && python -m unittest discover -s tests -v`（131 项应 OK、2 项 POSIX-only 跳过）→ `python tools/smoke.py`（应 `SMOKE OK`）→ `python -m compileall app tests tools`（退出码 0）；只需 Python 3.10+、零第三方依赖。Ubuntu 部署/备份/恢复按 `server/README.md` 验收，接口字段见 `server/API.md`。
7. 本仓库已纳入 git（分支以仓库当前状态为准，`.gitignore` 忽略 `.godot/`、`*.exe` 等）：交接可 git clone / 整仓拷贝。git 提交与仓库状态由用户全权负责，AI 不执行、不跟踪。若使用带持久记忆的 AI 工具，其项目记忆应与本文件保持一致；冲突时以仓库内文档为准。
8. shell 注意：部分环境（如 ZCode 本机会话）Bash 工具实为 cmd.exe，Unix 管道（`| tail` 等）不可用，Godot 命令整条直跑即可；控制台中文可能乱码，需要时让脚本写 UTF-8 文件再 Read。
9. 第一次动手前建议先做一件小事验证链路（如把某处文案改一个字→跑 keywords+ui_smoke→改回），确认工具链与权限都正常，再开始正式任务。

## 11. 服务端（`server/`，2026-11-12 交付；2026-11-14 复核；2026-11-25 起暂缓）

> 用户 2026-11-12 指示先落地独立的玩家数据存储服务端；本轮不改 `game/`，Godot 客户端尚未接入。**2026-11-25 用户决定云服务/战绩存储整体暂停：`server/` 保持原样，不删除、不修改、不继续投入，Ubuntu 验收暂停。** 使用与部署入口是 `server/README.md`，接口契约是 `server/API.md`（两者冲突时先改 `API.md`）。

- **用途与数据口径**：玩家注册后获得服务端生成的 ID（`p_` + 16 位小写十六进制）与一次性 token；客户端上报自己的 PVE/PVP 胜负；查询返回场次、胜场、胜率（查询时计算）。只存 ID、昵称（可重名，展示用前 6 位短 ID）、创建/更新时间、PVE/PVP 的 `games`/`wins`；**不存对局明细，也不统计伤害/扣血、回合数、角色/曜彩使用**；PVE/PVP 分开。
- **目录**：`app/`（`config.py` 配置、`auth.py` token 哈希、`db.py` SQLite 存储、`validation.py` 校验、`errors.py`/`log.py`、`http_api.py` HTTP 路由、`ratelimit.py` 限流；入口 `app/main.py`：`make_server(config)` / `run(config)`）、`tests/`（unittest）、`deploy/`（systemd unit/timer、env 样例、`backup.py`/`restore.py`、`install-ubuntu.sh`）、`tools/smoke.py`、`README.md`、`API.md`。
- **启动与配置**：`cd server && python3 -m app`（默认 `127.0.0.1:8080`，DB `data/store.sqlite3`）；也支持 `--host/--port/--db/--log-level`，优先级命令行 > 环境变量 > 默认。生产环境由 `/etc/warrior-store.env` 配置（样例 `deploy/warrior-store.env.example`），systemd 以 `warrior-store` 用户运行，数据库默认 `/var/lib/warrior-store/store.sqlite3`。
- **API 一览**：`POST/GET /api/v1/players`（注册/批量，批量最多 50 个 ID）、`GET/PATCH/DELETE /api/v1/players/{id}`、`POST /api/v1/players/{id}/results`、`GET /healthz`。注册返回一次性 token（服务端只存 SHA-256(token)，可配 pepper 改 HMAC）；`event_id` 幂等（每玩家保留最近 2000 条）；DELETE 为自助删除；错误码/字段/限流见 `API.md`。
- **实现边界**：SQLite WAL、`BEGIN IMMEDIATE` + `busy_timeout`、短连接、参数化 SQL；单实例，限流计数在进程内存；手写 `http.server`（契约上限 8 KiB、唯一 `Content-Length`、不支持 chunked，见 `API.md` §1 与 §3）；默认只监听本机，公网/TLS 由 nginx 等外部组件负责（默认不需要）。
- **2026-11-14 复核修复**：短读拒绝、错误响应排空/`Connection: close`、JSON 解析异常统一 400、schema/健康检查 fail-fast（文件 + `user_version` + 三表）、批量查询读快照、幂等窗口 2000、胜率 `ROUND_HALF_UP`、未知方法 JSON 405/404；备份轮转按文件名时间戳并排除源库/本次文件、备份/恢复校验 schema 与三表、恢复 `--allow-running`/`--remove-wal`/符号链接拒绝、安装 staging 换入与 `is-active` 检查。文档新增审查者路径/设计取舍/数据模型/术语/FAQ。
- **验证**：`cd server && python -m unittest discover -s tests -v`（131 项 OK、2 项跳过；本机 Python 3.13 通过）→ `python tools/smoke.py`（应 `SMOKE OK`）→ `python -m compileall app tests tools`。**未验证**：Ubuntu 24.04 的 systemd 安装、备份 timer、恢复演练（本机 Windows 无 systemd），需按 `server/README.md` §11 在 VM 验收。
- **待裁决**：排行榜口径、公网入口/域名/HTTPS、隐私与数据保留期、客户端接入、反作弊/互证。本轮无任何游戏数值/规则改动。
