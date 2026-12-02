# 本机 Godot 使用指南（GODOT_GUIDE.md）

> 适用机器：当前 Windows 电脑（用户 zyyh2）。引擎版本：Godot 4.7.2 stable。
> 项目路径：`D:\warrior party\game`
> 最后更新：2026-12-02
> - 2026-12-02 验收复查（稳定性修复，无规则/数值改动）：`dice_roll` 等待改本节点 `_process` 计时，起始页投骰中切场景不再报 `Resumed function 'roll()' after await...`；`battle_ui._animate_roll` 看门狗改真实 8 秒（`time_scale=60` 不误判超时）；`restore_snapshot` 整型严格 `TYPE_INT` 并补 strength/face_counts/stats 嵌套校验（lan_state 122）；ui_smoke 曜彩保留选骰回归先等真实 PVE 协程停在人类阶段（连续 8 次全绿）。全链 + ui_stress 0 泄漏 0 tween + shot 七图 + 双进程一局镜像（host winner=0 / client winner=1，round 10）通过；探针已删。
> - 2026-12-02 开场回退原片 + 轻度调色（纯视觉）：用户否决 VideoGen 生成动画，`INTRO_FMT` 回退 `assets/intro/`；原片挂轻度调色 shader（降霓虹饱和/提对比/压高光，不虚化不叠加）。`intro_real/` 与源视频暂保留未引用。ui_start/ui_smoke 全绿 + 开窗目检；待用户开窗验收。
> - 2026-12-02 欢迎页 Night-Lab 统一 + 开场换生成动画（纯视觉）：欢迎页删自绘霓虹竞技场改 Bg+BgDim+Atmosphere/钢质骰盘/玻璃面板/琥珀+青模式卡；开场换 VideoGen 真实骰子动画抽帧 `assets/intro_real/`（110@24fps，旧原片保留），INTRO_FMT 指向新目录。全链 + ui_stress 0 泄漏 + shot 七图 + 开窗目检通过；待用户开窗验收。ffmpeg 抽帧注意 `-start_number 0` 为输出选项。
> - 2026-12-02 视觉方向 A 落地（纯视觉）：新增 `battle_atmosphere.gd` 程序化氛围层（战斗/选卡共用，blend_add 天幕/光斑/尘粒 + 暗角呼吸，**位于 BgDim 之上**，headless 跳过）；`ambient_bg` 循环挂分级/景深 shader；BgDim 降压暗；信息条/战绩面板玻璃感（gl_compatibility 无屏幕纹理，真模糊不可用）；骰子菲涅尔边缘光；选卡底图呼吸推拉（落地 2D 冲击环曾加入，按用户同日反馈删除）。ui_smoke 增断言；全链 + ui_stress 0 泄漏 + shot 七图目检通过；待用户开窗验收。
> - 2026-12-02 第八轮复查（提效 + 稳定性，无规则/数值改动）：实测战斗页 refresh 1903µs/次（`apply_primary` 重复主题覆盖占 826µs）、选卡 `_refresh_yc` 14898µs、角色切换 37164µs、效果显示打开 1377µs；改为按「按钮+状态」缓存样式集与已套用状态后分别降到 203/91/5992/152µs。`dice_roll` tween 改绑骰子节点；`restore_snapshot` 补玩家行标量类型校验（lan_state 114）；`_rpc_hello` 补结束/开局门槛；开局/重赛清空收敛为 `_reset_round_state()`；opening/ambient_bg 补守卫。核实不采纳：size_changed lambda 自动断开、快照增量协议。`ui_smoke` 增样式状态切换断言；全链 + 双进程两局镜像通过，探针已删。
> - 2026-12-02 选卡右栏信息收口（纯 UI，无规则/数值改动）：删除 `InfoTitle`「出战确认」标题节点；`InfoLabel` 首行「已选」独立，下一行为纯白加粗角色名；推荐/当前曜彩行只把曜彩名设为纯白，标签保持弱色；无曜彩角色不重复「曜彩骰：无」。`ui_smoke` 断言无「出战确认」、前两行为「已选」「物理学院」、角色名与曜彩名带 `[color=#FFFFFF]`；`shot` 刷新。
> - 2026-12-02 选卡长院系名/角标修复 + 状态加固（纯 UI，无规则/数值改动）：超过 8 字的院系名用 16px 单行（关闭自动换行 + 裁切，名称区 184×60），避免压住「已选」角标/越出卡片；角标移到卡片底部属性条下方。`_add_stat_row()` 夹取进度比例；切场景期间忽略角色/曜彩点击；`ui_smoke` 遍历 12 张卡断言名称宽 ≤184px、角标不重叠且不越界，并断言生命科学「50%」原文保留、切场景输入锁定；`shot` 刷新。
> - 2026-12-02 选卡属性名与少年班攻击条（纯 UI，无规则/数值改动）：全部角色卡统一显示「生命值/攻击等级/防御等级」；少年班 atk=0（自由选骰）攻击条满格，数值保留 `?`。`ui_smoke` 遍历 12 张卡断言，`shot` 刷新。左上角单机/单挑去掉冗余「★=你」；联机保留星标并写「★ 是你」。
> - 2026-12-02 美术可读性精修（纯 UI，无规则/数值改动）：选卡右栏 578px；曜彩 3 列 4 行、滚动区 210px；InfoLabel 加行距/分层着色；角色卡属性标签提亮；战斗按钮禁用态、模式标签、敌方骰标题、提示/战报提亮；战绩表格行距加大。`ui_smoke`/`shot` 复核。
> - 2026-12-02 飘字/敌合计/挑战说明（纯 UI，无规则/数值改动）：伤害/回血飘字常规 52px、带来源 44px、敌方顶部 30px，寿命 1.4s；敌方信息条 y24 预留顶部空间；敌方已选合计 28px；选卡页「单挑中科大」上方增加「高难挑战 · 一命连战其余 N 个学院 AI（输一场即失败）」说明。`ui_smoke`/`gauntlet` 增加对应断言。
> - 2026-12-02 单挑中科大（单机挑战模式，无规则/数值改动）：选卡页「开始对局」上方入口；按选卡顺序跳过自己挑战全部 AI（11 场），每场重置双方满血，输一场失败、全胜通关，AI 使用推荐曜彩；`GameStateData.gauntlet_*` 跨场景保存进度并用 `gauntlet_is_valid` 校验，战斗页左上角三行显示场次/我方/敌方，战绩页「下一场/重新挑战」，状态失效时只可返回。新增 `tests/gauntlet.gd`（非法输入/脏顺序/无曜彩/三行标签/下一场/失效降级）；`ui_smoke`/`ui_start` 增加入口可见性断言。无规则/数值/服务端/git 改动。
> - 2026-12-02 血条伤害/回血飘字（无规则/数值改动）：`Battle.hits` 覆盖主伤害/连击/反击/瞬伤/荆棘/中毒；新增 `Battle.heals`，`heal(p,n,idx=-1)` 返回实际回血量并记录 `{target, amount}`（满血/阵亡/KO 后不记录），内部传明确索引；快照包含并做客机视图置换，`restore_snapshot()` 拒绝非法 target/amount。`battle_ui._flush_hp_stream()` 逐条消费 hits/heals（不复制数组）：伤害红字 `-N`（带来源）、回血蓝字 `+N`，居中在角色血条上方；敌方顶部空间不足时缩小字号并左右排开。`ui_smoke` 覆盖单机显示；`ui_lan_anim` 覆盖客机 target 置换后的本地红字/敌方蓝字。验证：keywords 1207、sim 12 行、ui_play winner=1 round=8、ui_smoke、ui_start、lan_state 108、ui_lan_anim、soak 69088 项、fuzz 482957/3008、ui_stress 142、shot 七图。
> - 2026-12-01 未投掷骰显示占位 1（无规则/数值改动）：按用户反馈，首回合防御方不再全部空白。`DieVisuals.UNROLLED_FACE_TEXT="1"`，未投掷普通骰（value=0）/曜彩骰（face<0）只显示朝向镜头的第 0 面并临时改成 1，其余面隐藏；`_label_for()` 用 `face_text` meta 保存原文字，投出后恢复全部真实刻字。核心 value/face 不变，不参与结算；tooltip 与曜彩效果仍「未投掷」。`shot.gd` 夹具给敌方已提交骰补真实点数；`ui_smoke` 断言防御方 value=0、第 0 面为 1、其余隐藏，并覆盖曜彩第 0 面非 1 的占位/恢复。验证：keywords 1207、sim 12 行、ui_play winner=1 round=3、ui_smoke、ui_start、lan_state 100、ui_lan_anim、soak 68978 项、fuzz 483162/3008、ui_stress 142、shot 七图刷新（占位 1 由 ui_smoke 断言）。
> - 2026-12-01 占位 1 后效率/信号稳定性收口（无规则/数值改动）：`DieView` 增 `_labels_rolled` 缓存（-1/0/1），只在视图重建、骰面变化或未投掷↔已投出切换时调用 `DieVisuals.apply_face_label_visibility()`，避免每次 `refresh()` 重复写 Label3D；`battle_ui._animate_roll()` 先挂 `DiceRoll.finished` one-shot 再启动 `roller.roll()`，避免错过同步信号白等 8 秒看门狗（正常结束/异常残留旧回调均断开）；`DieVisuals` 用 `FACE_TEXT_META`/`UNROLLED_FACE_INDEX` 常量；`ui_smoke` 增加同一视图“未投掷→投出→未投掷”的刻字缓存切换断言。验证：keywords 1207、sim 12 行、ui_play winner=1 round=8、ui_smoke、ui_start、lan_state 100、ui_lan_anim、soak 68968 项、fuzz 482962/3008、ui_stress 142、shot 七图。
> - 2026-12-01 中心点数标题用词修正（无规则/数值改动）：按用户反馈把中间标题统一为「我方骰子点数」/「敌方骰子点数」；`battle.tscn` 默认值、`battle_ui._set_sum_side()` 动态标题及 `ui_smoke`/`ui_lan_anim` 断言同步；UI 场景/代码/测试无旧文案。验证：keywords 1207、sim 12 行、ui_play winner=1 round=4、ui_smoke、ui_start、lan_state 100、ui_lan_anim、soak 69102 项、fuzz 482430/3008、ui_stress 142、shot 七图。
> - 2026-12-01 拖拽选骰（无规则/数值改动）：按住左键滑过多个骰子可一次选择/取消。按下只记起点，滑到另一颗才进入拖拽；起点未选→整段选择、已选→整段取消；命定骰跳过、每颗只处理一次，原地按下-松开仍为单颗 toggle；拖拽结束抑制 Button release 补发的 `pressed`（200ms）。玩家候选行 `Button.button_down/up` 接 `_on_die_button_down/_on_die_button_up`；`_input` 用 `InputEventMouseMotion.position` 命中 `_die_views.get_global_rect()`，`_process` 松手/阶段结束兜底；每滑到新骰子 `_lan_send_preview()` + `refresh()`。拖拽只在 `battle_ui` 实现一份，PVE/LAN 主机/客机共用；`ui_lan_anim` 也覆盖客机视图拖拽。验证：ui_smoke 拖拽选择/反向取消/原地点击；窗口探针真实鼠标 select/deselect/click 均 true（已删）；keywords 1207、sim 12 行、ui_play winner=1 round=9、ui_start、lan_state 100、ui_lan_anim、soak 68886 项、fuzz 482622/3008、ui_stress 142、shot 七图；双进程完整 LAN 一局 host winner=0 / client winner=1（round=17，客机 drag_used=true，镜像），探针已删。
> - 2026-12-01 选骰展示复查与效率收口（无规则/数值改动）：复查确认左上敌方所选、右下我方所选、中心当前方骰子点数（我方蓝/对方红）、未选方已提交合计贴骰块上/下均已实现。`_view_active_idx()` 统一权威 idx→视图 idx（非法值 -1，客机置换仅一处）；`_enemy_sum_now()` 统一「预览→已提交→-1」；`_sum_side` 缓存阵营，只在蓝/红切换时重套样式；中心/贴块总计文本仅在变化时赋值；快照 `start/round_open` 恢复候选行。`ui_smoke` 增加 6 颗所选块换行/不压玩家条断言。验证：keywords 1207、sim 12 行、ui_play winner=1 round=7、ui_smoke、ui_start、lan_state 100、ui_lan_anim、soak 68804 项、fuzz 482954/3008、ui_stress 142、shot 七图；双进程完整 LAN 一局 host winner=0 / client winner=1（round=8，镜像），探针已删。
> - 2026-12-01 选骰展示（无规则/数值改动）：中心改为唯一 `SelSum` 圆环，只显示当前选骰一方——我方蓝「我方骰子点数」/对方红「敌方骰子点数」，由 `_active_idx` 驱动；LAN 对手选骰优先用 `_enemy_live_ids` 实时预览，否则已提交 `players[1].sel`，都没有显示 0；移除 `EnemySelSum` 并列粉圈。敌方 `EnemyDiceTotal` 移到骰行下方（仅提交后显示）；新增右下 `PlayerDiceBlock`（合计在上、5 列 96×132、标题「我方所选」在下），右缘 1540/底缘 906 与左上敌块镜像；我方提交后候选行隐藏、所选骰子移到右下块，新回合恢复。`_active_idx` 在 PVE 阶段/提交、LAN 主机本地/远程、客机快照 `active` 视图置换时同步，纯 UI 不参与权威结算。验证：keywords 1207、sim 12 行、ui_play、ui_smoke、ui_start、lan_state 100、ui_lan_anim、soak 68876 项、fuzz 482857/3008、ui_stress 142、shot 七图（新增 `shot_own_selected.png`）；双进程完整 LAN 一局 host winner=0 / client winner=1（round=10，镜像），探针已删。
> - 2026-12-01 第三轮复查（未投掷骰刻字 / 合计隐藏两态 / 预览收口；无规则/数值改动）：`DieVisuals.face_labels_visible()/apply_face_label_visibility()` 由 `DieView` 与 `DiceRoll` 共用，未投掷普通骰（value=0）与曜彩骰（face<0）在静态行和 3D 投骰演出中都隐藏全部贴面数字（修演出中露出第 0 面刻字）。中心合计隐藏拆为 `_sum_anim_hidden`（投骰/重投/曜彩演出）与 `_sum_phase_hidden`（结算/终局/超时/断线），动画结束只清动画标志；坏 anim meta/ACK 拒绝/无动画都能恢复。LAN `SELECTION` 预览只更新合计标签、去重、发送前检查连接/回合、接收端拒绝非法 round/phase；`_on_reroll` 重投前真正隐藏合计。验证：keywords 1207、sim 12 行、ui_play、ui_smoke（两态隐藏）、ui_start、lan_state 100、ui_lan_anim、soak 68900 项、fuzz 482930/3008、ui_stress 142、shot 六图；双进程完整 LAN 一局 host winner=1 / client winner=0（round=10，预览 18/20），预览 RPC 双向探针 OK（已删）。**未投掷骰“空骰面”显示已被上方占位 1 条取代；隐藏错误第 0 面的实现保留。**
> - 2026-12-01 首回合防御方空骰面 / 双方选骰合计 / LAN v4 实时预览：`_open_round_ui()` 不再预投，各阶段 `roll_phase(idx)` 才投；未投掷骰子 value=0 时 `DieView` 隐藏贴面 Label3D（空骰面），敌方标题「敌方未投掷」。战斗页中心蓝圈（我方）+ 粉圈（敌方）并列显示选骰合计；敌方合计在提交或 LAN `SELECTION` 实时预览时显示，投骰/结算/终局隐藏。协议 v4；`LanProtocol.valid_preview_ids` 过滤预览 id。验证链 `lan_state checks=100`；双进程完整一局 host winner=1 / client winner=0（round=10，预览 18/20）。**该条空骰面显示已被上方占位 1 条取代；不预投逻辑保留。**
> - 2026-12-01 欢迎页骰子/返回/联机入口/准备倒计时：起始页 `TRAY_SPREAD=2.1`（骰子约战斗页大小）；选卡 `QuitBtn`→`BackBtn`「返回」回起始页；单机隐藏联机按钮/状态行，好友对决才显示「联机设置」/准备；主机地址按网卡列 IPv4/公网 IPv6；协议 v3 双方准备后 3 秒同步倒计时再开局。
> - 2026-12-01 欢迎页/选卡/战斗统一（选卡联机按钮/开始按钮口径已被上条取代）：开场 110 帧原片 + 白光后自动切 `start.tscn`，不再有「开始游戏」按钮/点击层/开场 BGM/循环；起始页两个入口都切同一个 `select.tscn`，好友对决只置 `GameStateData.lan_prompt` 让选卡页自动打开唯一联机浮层；选卡字体/图标放大、11 枚曜彩仍全可见；战斗页左上角状态标签单机/联机共用，结算页统一「返回选卡 / 再来一局」，PVE 也支持再来一局。
> - 第二轮代码复查（部分已被 2026-12-01 统一下一步取代）：开场 `Video` 改 `KEEP_ASPECT_COVERED`；选卡曜彩曾 42px/8px（现 44px/6px）；START 负载补数组/角色曜彩校验，联机浮层支持 Esc；`battle_skin` 已显示面板立即套皮肤。
> - 视觉合并后复查与稳定性收口：核心/联机/战斗编排未改；修复选卡 LAN 状态行换行（`_net_bar` autowrap + 最多 3 行，`YcScroll` 预留 30px，不撑破 522px 面板）、开场进入循环前 drain 原片预取、循环/战斗背景乒乓边界缓存、开场切场景失败恢复、音频退出 stop、`battle_skin` 缓存/降级；`ui_smoke` 加 autowrap 断言；`ui_smoke`/`ui_start`/`ui_play`/`lan_state`/`ui_lan_anim`/`shot`/`ui_stress` 全绿；`gameplus/` 源目录已删除（276 个源素材已全部复制到 `game/assets/`）。
> - gameplus 视觉合并：主场景改为 `opening.tscn`（110 帧原片 + 162 帧乒乓循环，点击烤入按钮切 `start.tscn`）；选卡 Night-Lab 重设计；战斗全套视觉（`bg_lab_night` 背景 + 162 帧动态环境 + 暗角 + 深色玻璃 + BGM），当前节点/布局/LAN 逻辑不变；素材 `game/assets/`（272 JPG + 3 WAV + 1 PNG），`--import` 276 步；`opening.gd`/`ambient_bg.gd`/`bgm.gd` 无头跳过视觉加载；shot 六图目检、双进程 ENet 一局镜像通过；`gameplus/` 源目录已删除。
> - 开局双方投骰（已被同日第三轮“各阶段投骰 + 占位 1”取代）：当时 PVE/LAN 在 `round_open` 后预投双方骰子，首回合防守方也能看到自己的骰面，主机敌方行同步显示客机骰子；但防御方会在投骰演出前提前露出结果（曾显示 1 点），现改为各阶段投掷、未投掷骰显示占位 1（核心 value=0）。
> - 客机重投/曜彩显示修复：客机动作等待期间 `_human_phase()` 直接消费 `_lan_anim_queue`，先播完主机下发的 3D 重投/曜彩动画再恢复输入，修复骰行一直隐藏；动画 id 缺失时也恢复骰行。临时双进程真实客机重投验证 `saw=true ok=true row=true human=true dice=5`。
> - 单机入口（历史口径）：起始页曾用 `single_player` 隐藏联机按钮；2026-12-01 上半轮曾改为按钮/状态行始终显示，随后按用户要求改为单机入口隐藏联机按钮/状态行、好友对决才显示「联机设置」，`single_player` 保持删除。
> - 联机动画同步：主机随机后把新骰值与 `anim/anim_ids/anim_idx/anim_quick` 放进快照；两端按同一批 `die.id` 播放 3D 投骰/重投/曜彩动画（主机也播放客机阶段的投骰），联机动画用 `DiceRoll.roll(..., sync=true)` 按稳定 id/点数/顺序生成同一段翻滚轨迹（无随机种子通道，单机/起始页仍用 Crypto 随机翻滚）；客机由 `_run_lan_view()` 串行队列播放并在动画/ACK 前锁输入；提交快照带 `committer`，对手提交时两端都显示 0.9 秒敌方合计；客机 `BATTLE_READY` 后再开第一轮，RESULT 到达时先播完排队动画再收面板。
> - 联机复查与稳定性收口（2026-12-01）：主机侧大厅/动作/`BATTLE_READY`/再来一局 RPC 要求 `handshake_done`；客机 RESULT 采用主机权威 score；客机开局快照同一 revision 只恢复一次、连续 3 份坏快照以“状态同步失败（快照无效）”收局；RESULT 到达结束人类阶段；新回合清残留敌方合计计时。`lan_state` 当时 85 项（现 122 项）。双进程真实 ENet 两局含再来一局逐快照 meta/data 哈希两轮 201/201、110/110 均无差异、revision 连续（163/145、63/103）、每局 3D 投骰 48/48、42/42 与 20/20、30/30 一致；开窗双实例截图核对同回合骰面/镜像战绩。主机侧投骰/曜彩/重投的动画快照已统一收敛为 `_lan_publish_anim()`（先隐藏对应骰行、带 anim meta 发布，消除 5 处重复构造）；重构后真实双进程战斗探针一局 `round=14`、动画 35/35、胜负镜像通过（探针已删）。
> - 代码优化与稳定性复查：`LanSession` 统一连接/握手看门狗（客机 20 秒未完成 HELLO_ACK、主机侧 15 秒未收到 HELLO），起始页删除本地计时器、选卡页同样受保护；`Battle._make_player_base()` 让快照恢复不再创建会被丢弃的 Die；快照层拒绝重复/跨玩家骰 id、重复选骰与选择对方骰（`lan_state` 81 项）；起始页文字标签不再拦截骰盘点击；联机战斗修敌方骰来源误标、残留排队阶段、重复 die_ids、断线后仍关回合/等演出；START 切场景期间禁止断开联机。
> - 起始界面：左侧 3D 骰盘（2 顶刊论文 + 2 六面 + 1 八面，点击重投），右侧单机/好友对决；现在两个入口都切同一个 `select.tscn`，好友对决由选卡页自动打开联机浮层（起始页不再建会话）；新增 `tests/ui_start.gd`。
> - 局域网复查修复：主机 commit 分胜负后仍 settle/round_close（战绩回合数不再少 1）、阶段前清结算大字、客机新回合清本地高亮、`restore_snapshot` 两阶段校验不污染 Die、去掉重复 commit 快照；客机按快照 meta 显示阶段横幅/结算大字；未投掷骰隐藏贴面数字；起始页加入 20 秒握手超时；`lan_state` 66 项。
> - 局域网 1v1：`tests/lan_state.gd`（快照/协议/会话 81 项）；选卡页「局域网联机」浮层；两个窗口手动 IPv4/IPv6 + UDP 42420 手测；临时双进程探针已验证 10/20 局再来一局、断线/超时，探针已删除。自动发现/42421 暂缓。
> - 局域网生命周期修复：`close_session()` 同帧重建仍保持 `/root/LanSession`（修 RPC 路径失配）；连接失败先清角色再通知 UI；联机终局「返回选卡」结束会话、「再来一局」保持连接；加载前到达的结果/断线补放，旧快照不再覆盖结果；左上角联机标签固定 330px 三行；选卡页断线后自动清理已结束会话；重赛清空旧选角、合法曜彩/重投重置超时、超时快照先发送。
> - IPv6 联机收口：支持 `[::1]` 方括号与全局 IPv6；Godot/ENet 实测无法用 `%zone` 字面量握手，`%zone` 明确拒绝；主机地址去重/过滤 loopback/APIPA、全局与链路本地分组，固定高度滚动（现 320px）避免多网卡面板溢出；IPv6 `::1` 双进程握手/START/断线判胜通过；断线后关闭 ENet；非法 `START` 清空客机半开会话，建房/加入失败会摘除空会话。
> - 联机细节复查：协议 v2（客机动作带 `round`，主机按当前 `round/phase` 拒绝迟到包）；修复主机先广播阶段快照、再清动作队列导致快速回包被吞的竞态；`reset/close` 先置 `_ended` 再关 peer，客户端各 RPC 增加结束态守卫，终局后断线保留正常战绩文案；选卡页 `_ready` 补查已结束/空 `role` 会话；移除未使用且未校验发送者的 BYE RPC；`%zone` 输入给出明确提示。双进程 v2 握手/大厅/START/动作 ACK/REMATCH_GO 通过。
> - 测试代码瘦身：`ui_play`/`ui_stress`/`shot` 共用 `tests/ui_driver.gd` 假人操作，`soak`/`fuzz_actions` 共用 `tests/test_lcg.gd`；`ui_play` 加 `time_scale=10`（约 97s → 5-10s）；`ui_stress` 默认 10 局 + 50 次往返、`time_scale=60`（约 35s；深度压力可传 `--games=30 --cycles=100`）；删除临时 `debug1.gd`。默认链与深度 30/100 均验证通过。
> - 第七轮复查（交互修正 + 数据健壮性）：使用曜彩后保留已选骰；效果显示在确认/重投/使用曜彩/打开曜彩弹窗/进入战绩页时自动关闭（`_close_glossary()`，修终局面板遮挡战绩页）；`KEYWORDS["力量"]` 补回 DESIGN §3 地球「攻击后」末句；`pool` 缺键/未知键兜底、命定截断只牺牲非命定骰、`round_le` 补阶段检查、`sum_ge` 后重算攻击值；`ui_smoke` 加回归断言；无规则/数值改动。
> - 第六轮复查微优化：修状态栏力量「（下回合）」混合层漏标（遍历 strength 任意层）；`battle_ui.refresh()` 预计算 `_hint_passives` 复用；`DieView.set_selected()` 去掉重复 `arm_render`（材质切换已补帧）；无规则/数值改动。
> - 第五轮冗余合并 + 官方滚动替换：金色常量收敛到 `GlossaryPanel.GOLD`；`ui_smoke._fake_player()` 与 `shot._fast_forward()` 合并重复样板；经用户批准，效果显示滚动改用官方 `ScrollContainer.ensure_control_visible()`（末行贴底完整显示，`ui_smoke` 断言末行完全可见）；`Geometry3D.compute_convex_mesh_points()` 只返回凸包顶点、不用于 d12 刻字分面。
> - 第四轮复查收口：核心/UI/测试复查无新增可复现 bug；信息条布局判据常量化 `INFO_LAYOUT_MIN_W`、`_fx_ctx()` 注释更新、`ui_smoke` 假玩家断言块恢复真实状态；验证链全绿。
> - 开局黑块修复：第一回合投骰期间的中部黑块来自敌方信息条被 `RichTextLabel.fit_content` 首帧最小高度撑高；`_sync_enemy_row()` 先判布局完成（`enemy_passive.size.x >= INFO_LAYOUT_MIN_W`）才按内容收紧，否则用 `ENEMY_BAR_EMPTY_MIN`，布局后的 refresh 再收紧；无规则/数值改动。
> - 提示逻辑去重（无行为变化）：`_sel_ready()`/`_hint_passives()`/`_yaocai_face_fx()`/`_fx_hint_ok()` 各单一实现，浅色提示与金色加深共用；`_die_fx_hints()` 预计算提示被动并复用求值 ctx。
> - 骰下提示两态：取消面数标注（悬停 tooltip 仍保留骰型）；普通骰只列可能效果，未选中浅色、确定会生效时金色（对子类选中对子即金且只金凑对骰，全偶数/全相同/全为某值须选满才金）；网安/工程不逐骰标注，地球只标全 6 的力量×100%+治愈，生命不屈用后不显示；`_active_fx()` 供「预期效果」行、`_die_lit_fx()` 逐骰归属；`GlossaryPanel.kw_bbcode()` 支持颜色参数；无规则/数值改动。
> - 选中骰高光：`DieVisuals.selected_material_for()`（粗糙度 0.50、镜面 0.40、自发光 +0.05）+ `DieView._apply_material()` 切换材质；未选中骰与投骰演出不变，无规则/数值改动。
> - 第三轮全量代码审查与优化：修受伤被动瞬伤漏记战绩、骇入跨回合残留、投骰计时器生命周期；统一 `FX_NAMES`/`_damage_after_defense()`/`_selection_ready()`/`_enemy_selected()`，删除死函数 `display_label_basis()`；keywords 1207；同日收尾把曜彩可用性收敛为 `yaocai_reason()` 单一来源、面号上限改取面表长度；无规则/数值改动。
> - 第二轮静姿倾角 + 中心选骰合计：`DieVisuals._display_tilt_for()` 按骰型取倾角（d4 -28°、d6 -14°、d8 -8°、d12 -18°）；`battle.tscn SelSum` 蓝圈显示双方当前选骰合计；无规则/数值改动。
> - 骰顶裁切修复：静态 3D 骰按投影包围盒居中并按骰型自动放大正交 `size`（d8 约 2.5，`FIT_MARGIN=0.94`）；八面骰主色 `#FDB26B`；无规则/数值改动。
> - 选骰 UI 第五轮：选中金边壳层 1.06→1.10、DiceTip 上提 16px（y664–692）、敌方骰块移到信息条框外名字正下方（GridContainer 5 列、第 6 颗换行、总计在来源标题行右侧）；无规则/数值改动。
> - 代码整理轮：新增 `ButtonStyles` 共享按钮样式、`DieVisuals.make_die_instance()` 共用骰体装配、`_obtain_view/_prune_views` 共用骰行池化、`_phase_passives` 共用阶段被动过滤；无规则/数值改动。
> - 同日早先：3D 骰贴面/不透明/精确多面体、对手骰行改 96×132 缩小版；同日第四轮选骰静态视图改为结果面朝玩家 + 18°/28° 上仰（正交镜头 size 2.0）。
> - 2026-11-25：稳定性两轮（soak/fuzz/ui_stress、同回合 API 幂等）与方向调整。
>
> 只跑游戏 → §2；改完代码怎么验证 → §3；报错 → §6。

## 1. 可执行文件

- 已加入 PATH，**必须用完整文件名调用**：`Godot_v4.7.2-stable_win64.exe`
- 不要简写成 `godot`（PATH 里没有这个别名），不要改名 exe。
- 验证安装：`Godot_v4.7.2-stable_win64.exe --version`（注意双横线；单横线 `-version` 会被当成项目名启动编辑器）。

## 2. 三种启动方式

```bash
# A. 打开项目管理器（导入/管理工程）
Godot_v4.7.2-stable_win64.exe

# B. 打开本项目的编辑器（改场景/脚本/调试）
Godot_v4.7.2-stable_win64.exe -e --path "D:\warrior party\game"

# C. 直接运行游戏（走 project.godot 的主场景 scenes/opening.tscn，开窗游玩）
Godot_v4.7.2-stable_win64.exe --path "D:\warrior party\game"
```

编辑器里按 F5 运行当前项目、F6 运行当前场景；启动先播开场过场，播完自动到起始页（左侧骰盘可点击投骰，右侧进入单机或好友对决）；好友对决进入选卡页后自动打开联机浮层。战斗界面调试建议 F5 从开场/起始页进。

## 3. 无头模式与自动化验证（本项目的标准流程）

```bash
cd "D:/warrior party/game"

# 0) 新增 class_name 脚本/视觉素材后必须先 import，刷新全局类缓存与资源导入（否则 -s 报 Identifier not declared/贴图缺失）
Godot_v4.7.2-stable_win64.exe --headless --path . --import

# 1) 关键词级断言测试：无 RNG 摆定骰面直接断言结算数值（改核心结算逻辑必跑）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/keywords.gd

# 2) 回归监控模拟：12 角色有序两两 ×6 局 = 792 局，输出胜率/平均回合（数值对齐官方版，仅监控不调参）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/sim.gd

# 3) 假人全流程：实例化战斗场景，模拟人类点击走完对局（含重投、曜彩使用；time_scale=10 约 5-10s）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/ui_play.gd

# 4) 冒烟：场景实例化 + 效果显示列表/高亮、推荐曜彩、HP 条、窄窗弹窗、各骰型面数/刻字断言
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/ui_smoke.gd

# 4a) 开场+起始页冒烟：主场景、开场自动进 Start（无按钮）、骰盘 2 顶刊+2 六面+1 八面、点击重投、好友对决自动浮层、单机同页
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/ui_start.gd
#     期望 UI START OK rolls=2

# 4a2) 单挑中科大：入口/对手顺序跳过自己/每场满血/推荐曜彩/下一场
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/gauntlet.gd
#     期望 GAUNTLET OK

# 4b) 局域网快照/协议单测：snapshot/restore 往返、Die 引用、客机视图置换、坏快照不污染
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/lan_state.gd
#     期望 LAN_STATE OK checks=122 fails=0

# 4c) 客机快照动画回归：anim 队列、骰行隐藏、等待 ACK 时重投、缺失 id 恢复、终局先播完排队动画
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/ui_lan_anim.gd
#     期望 UI LAN ANIM OK

# 4d) 稳定性：2000 局无 UI 浸泡（HP/winner/回合/骰数/sel/rerolls/stats/log 不变量）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/soak.gd
#     可用 -- --games=200 --policy=random 缩短/换策略；期望 SOAK OK games=2000 fails=0

# 4d) 稳定性：随机动作 fuzz（默认 valid；-- --mode=invalid 专测越界/乱序，修复前可能崩）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/fuzz_actions.gd
#     期望 FUZZ OK steps≥20000
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/fuzz_actions.gd -- --mode=invalid
#     期望 FUZZ OK steps=3000（默认；不再每步打印，避免无意义长跑）

# 4e) UI 压力：默认 10 局完整 UI 对局 + 50 次 select↔battle 往返 + 泄漏检查（需开窗，time_scale=60，约 35s）
Godot_v4.7.2-stable_win64.exe --path . -s res://tests/ui_stress.gd
#     深度压力：-- --games=30 --cycles=100
#     无头只跑生命周期：--headless -- --mode=lifecycle --cycles=100

# 5) 布局截图自检（注意：不加 --headless，需要显示器；会短暂开窗后自动退出；
#    输出目录 = 工程上一级 _frames/，随工程位置推导，不存在时自动创建；
#    截图前会等到人类首个可操作阶段（进攻或防御）直接截，不替玩家确认；
#    若人类首次操作前已分胜负会自动换一局（最多 4 次）；
#    战绩页会先用 time_scale=10 自动打完一局真实对局，耗时十余秒）
Godot_v4.7.2-stable_win64.exe --path . -s res://tests/shot.gd
# 产出七张：_frames/shot_selectscene.png（选卡）、shot_select.png（战斗选骰态）、
#       shot_dice_selected.png（我方选骰中 + 敌方合计在骰下）、shot_own_selected.png（我方所选块在右下 + 中心敌方红圈）、
#       shot_yc.png（曜彩弹窗态）、shot_glossary.png（效果显示）、shot_summary.png（终局战绩页，真实对局数据）
```

约定：**改完代码先跑 1)~4) 再汇报**；改起始页/联机入口加跑 4a)；改联机/快照加跑 4b)；改联机投骰/重投/曜彩演出加跑 4c)；改布局/字号/演出时加跑 5) 并 Read 截图核对；其余视觉问题需方式 C 开窗人工确认。测试共用件：`ui_play`/`ui_stress`/`shot` 的假人操作统一在 `tests/ui_driver.gd`；`soak`/`fuzz_actions` 的动作选择 LCG 统一在 `tests/test_lcg.gd`。改假人策略只改一处，避免三个测试漂移。

### 3a. 期望输出与实测耗时（对不上就是出问题了）

| 命令 | 期望 stdout | 实测耗时 | 失败时长什么样 |
|---|---|---|---|
| `--import` | 一堆导入日志，无 ERROR | 数十秒（首次）/ 数秒（增量） | 脚本语法错会在此暴露 |
| `keywords.gd` | `KEYWORDS pass=1207 fail=0` | <1s | 每条失败打印 `FAIL  <断言名>  <实际值>`；退出码 1 |
| `sim.gd` | `=== balance sim ===` + 12 行 `win N/132 = XX.X%  avg_rounds N.N` | 约 1-2s | stderr 出现 `Out of bounds get index` = AI 选骰越界（等级超池类问题） |
| `ui_play.gd` | `UI PLAY DONE winner=N round=N` | 约 5-10s（time_scale=10；逐帧驱动） | `UI PLAY TIMEOUT round=N` = 假人 60000 帧内没打完（多半是人类阶段软锁），退出码 1；`UI PLAY FAIL` = 战斗场景初始化失败 |
| `ui_smoke.gd` | `UI SMOKE OK` | <1s | 场景实例化/`_ready` 报错或首回合防御方占位 1（value=0、第 0 面可见且为 1、其余 Label3D 隐藏；曜彩占位/投出恢复）/中心单圆环（我方蓝/敌方红、数值、标题、显隐、两态 `_sum_anim_hidden`/`_sum_phase_hidden`、位置）/敌方合计在骰下/我方右下所选块（合计在上、候选行隐藏、镜像锚点、6 颗换行）/拖拽选择与反向取消/伤害红字 `-N` 与回血蓝字 `+N`（文字、颜色、居中在对应血条上方）/效果显示/推荐曜彩/HP 条/窄窗/骰型面数与刻字/选骰行（DiceRow 结构、池化、点选、命定锁定、逐骰提示精确性、敌方 96×132、敌方标题与总计、选骰提示、确认按钮、布局 offset）/使用曜彩保留选骰/战绩页关闭效果显示/伤害回血飘字 52/44/30px 与 1.4s/敌方合计 28px/挑战说明可见/11 枚曜彩 3 列 4 行且全在 210px 滚动区/12 张角色卡完整属性名（生命值/攻击等级/防御等级）/少年班攻击条满格/长院系名文字宽≤184px、角标在名称与最后一条属性之后且不越出卡片/无「出战确认」标题、「已选」单列与角色/曜彩名纯白/生命科学「50%」原文保留/切场景输入锁定等断言失败会直接中断，无 OK |
| `ui_start.gd` | `UI START OK rolls=2` | 约 1-2s | 主场景配置（opening.tscn）/开场自动进 Start（无 StartBtn）/骰盘构成（2 顶刊+2 六面+1 八面、顶刊 6 面均 99）/TRAY_SPREAD=2.1 骰子缩小断言/自动投与点击重投（真实按钮信号）/好友对决切选卡并自动打开联机浮层/单机进同一页不自动打开/「返回」回起始页；失败会中断，无 OK |
| `gauntlet.gd` | `GAUNTLET OK` | 约 1s | 单挑中科大非法角色/曜彩/空对手、脏顺序过滤、无曜彩化学、状态机、入口可见且未选角禁用、高难挑战说明随单机/联机显隐、对手顺序跳过自己、左上标签三行不换行、首场双方满血、AI 推荐曜彩、首场胜利「下一场」并真实推进到第二个对手、失败/通关「重新挑战」、状态失效降级；断言失败会中断，无 OK |
| `ui_lan_anim.gd` | `UI LAN ANIM OK frames=N` | 约 1s | 客机快照动画队列/骰行隐藏/人类阶段等待 ACK 时播放重投/缺失 id 恢复/实时选骰预览入口过滤（round/phase/id）/客机视图拖拽/客机伤害与回血飘字的 target 置换（本地红字在玩家血条上、敌方蓝字在敌方血条上）/终局先播完排队动画失败会中断，无 OK |
| `lan_state.gd` | `LAN_STATE OK checks=122 fails=0` | <1s | 快照版本/64 KiB/往返一致/Die 引用/视图置换/`hits`/`heals` 事件与客机 target 置换/非法 hits 目标与 heals 数值不污染状态/玩家行标量类型（hp/布尔标记/重投次数）与 strength/face_counts/stats 嵌套字段非法不污染/同玩家与跨玩家重复骰 id/重复选骰/选择对方骰/骰面合法但玩家/ctx/attacker/winner 非法时不污染现有 Die/昵称/IP（[::1]/拒绝 %zone）/选角（有曜彩角色必须带曜彩、化学允许空）/选骰预览 id 过滤（类型/去重/上限）/断线计分/同帧重建固定节点名/连接失败前清角色/终局后断开不计分/RESULT 比分优先采用主机 score（缺失/非法才按 winner 累加）/大厅主机掉线不判胜负/无客机不可开始/双方准备标记/客机倒计时/大厅准备状态/客机连接与主机握手看门狗；失败会打印 `LAN_STATE_FAIL` 并退出 1 |
| `soak.gd` | `SOAK OK games=2000 fails=0` | 约 5-15s | `SOAK_FAIL case=...` + 退出码 1；先看失败回合/双方角色与曜彩 |
| `fuzz_actions.gd` | `FUZZ OK steps≥20000`（valid）；invalid `FUZZ OK steps=3000` | <10s | `FUZZ FAIL step=...` 或引擎崩溃非 0 退出；invalid 含越界/错阶段/对方骰与重复提交/投掷的确定性守卫用例 |
| `ui_stress.gd` | `UI STRESS OK games=10 cycles=50 orphans=...`（深度 30/100） | 默认约 35s；深度约 1.5-2 分钟 | `UI STRESS FAIL fails=N`；场景释放报错/孤儿节点增长 |
| `shot.gd` | 无输出（只存七张图后 `quit(0)`） | 十余秒（开窗；含自动打完一局） | 闪窗即退属正常；`_frames/shot_*.png` 七张未更新说明中途报错 |

- 胜率逐次会变（Crypto 无种子）：只有量级突变才算信号；离群值按政策**只记录不调整**（DESIGN §11）。
- 断言总数会变：改动后把新数字同步到 CONTEXT §7、DESIGN §10/§11、AGENTS、README、本文件五处。

### 3b. 临时探针脚本规范（验证猜想用，用完即删）

```gdscript
extends SceneTree
# game/tests/probe_xxx.gd —— 无头验证某个猜想，不进验证链
func _init() -> void:
	var b := Battle.new()
	b.setup(["math", "ai"], ["", ""], GameRng.new())
	b.attacker = 0
	b.round_open()
	# ... 摆定骰面（b.players[i].dice[j].value = N）、commit_selection、settle()、print 观察值
	# 中文可能乱码，必要时写 UTF-8 文件再用 Read 看
	quit(0)   # 必须显式 quit，否则进程不退出
```

- 跑法：`Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/probe_xxx.gd`
- **验证完删掉脚本与自动生成的同名 `.gd.uid`**（两个都要删，否则 git 里留垃圾）；探针结论写进 DESIGN §10 或 CONTEXT §8，不要只留在聊天记录里。
- 探针里可以直接改 `b.players[i].xxx` 摆状态（keywords.gd 就是这么写的），但**不要**为了复现性给 RNG 加种子（用户禁止）。

Shell 注意：上述命令在 cmd 与 Git Bash 下均可直接运行（命令本身不含管道）；但**不要给它们追加 Unix 管道/重定向**（如 `| tail`、`2>/dev/null`）——部分 AI 工具的 Bash 工具实为 cmd.exe，会报"'tail' 不是内部或外部命令"。要看完整输出就整条直跑。

### 3c. 局域网手测（两个窗口 / 两台机）

1. 两个客户端启动后开场自动到起始页，右侧点「好友对决」→ 选卡页自动打开联机浮层；一端“作为主机”，另一端输入主机显示的 IPv4/IPv6 地址 + 昵称加入。两端必须使用同一版本（协议 v4）；旧版本会在连接时提示“协议版本不一致”。
2. 一端填昵称后点「作为主机」；状态栏显示 `等待客机…（UDP 42420）`，地址区按网卡列出本机 IPv4、公网 IPv6（2000::/3）、VPN/ULA 与链路本地 IPv6（多网卡时可滚动）；顶部固定显示本机双窗测试地址。
3. 另一端填昵称、输入主机地址（IPv4 如 `192.168.1.10`，IPv6 如 `::1` 或局域网全局地址；可带 `[ ]`），点「加入主机」。**不要使用 `fe80::…%12` 这类带 `%zone` 的地址**：Godot/ENet 无法用该格式完成握手，UI 会直接提示改用全局 IPv6。
4. 联机成功后双方进入选卡页，各自选角色/曜彩（允许同角色/同曜彩）；选角合法后右侧按钮为「准备」，双方各点一次后中央显示 3 秒同步倒计时（3/2/1/开始！），随后自动进入战斗；准备期间选角锁定，可点「取消准备」撤销。
5. 进入战斗后，主机跑权威 Battle/Crypto，客机只发意图；60 秒轮到谁无动作判谁负；任一方断线直接结束并断线方判负；断线后关闭 ENet，不保留监听。
6. 战斗内中心圆环只显示当前选骰方的骰子点数（我方蓝/对方红），对手正在选骰时通过 `SELECTION` 预览实时同步；首回合未轮到的防御方骰行显示占位 1（核心 value=0，tooltip“未投掷”），轮到自己阶段才播放投骰并显示真实点数。
7. 终局「再来一局」：双方确认后保持同一连接回选卡，比分保留；点「返回选卡（结束联机）」会关闭本次会话，另一方收到断开后也回选卡，需要重新建房/加入。
8. 防火墙首次监听会弹窗，必须允许 UDP 42420；跨机测试建议先 ping/确认同网段，IPv6 需双方都有可路由全局地址。链路日志失败时先看是否 `ENet host` 创建失败（端口占用）或 `连接失败`（地址/防火墙）。


## 4. 工程结构约定

- 场景放 `scenes/`（.tscn），逻辑放 `scripts/core/`（纯逻辑）与 `scripts/ui/`（界面），局域网会话/协议放 `scripts/net/`，测试放 `tests/`（`-s` 可执行的 SceneTree 脚本）。战斗页按钮样式统一走 `scripts/ui/button_styles.gd`（`ButtonStyles`）；选卡页 Night-Lab 样式在 `select_ui.gd` 的 `_style_primary/_style_outline/_apply_card_style/_apply_dice_style`，不要再复制到战斗页。视觉素材放 `assets/`（intro/audio/ui），新增后先 `--import`；`gameplus/` 源目录已删除，不要重新引用。
- 跨场景共享数据用静态类 `GameStateData`（`scripts/core/game_state.gd`）。**不要用 autoload**：`-s` 无头模式不注册 autoload，会导致编译期 Identifier not found。
- 每个 `.gd` 旁的 `.gd.uid` 与工程内 `.godot/` 均为引擎生成物：不要手改；`.godot/` 可安全删除（下次 import/运行自动重建）。
- 全局 GUI 主题 `theme.tres`（默认字号 32）在 project.godot 的 `[gui] theme/custom` 挂载；调字号改这里，不要逐控件改。
- 分辨率适配：project.godot `[display]` 设基准 1920×1080、`stretch/mode="canvas_items"`、`stretch/aspect="expand"`；界面坐标按 1080p 设计，其他窗口尺寸自动等比缩放。注意 aspect=expand 下窗口变窄时**视口宽度仍为 1920、高度扩展**；若日后改为缩短宽度（或其他拉伸设置），界面里的固定尺寸弹窗需依赖各自的 `_fit_*` 方法按视口收窄（曜彩/效果显示/战绩面板已实现）。

## 5. 本项目用到的引擎 API 注意点（踩坑记录）

- 随机数：`Crypto.new().generate_random_bytes(n)`。Godot 4.7 **没有** `Crypto.get_random_bytes`，也**没有** `CryptoRandomNumberGenerator` 类。项目要求所有随机走 Crypto（公平性），禁止加种子通道。
- 节点未入树时调用 `look_at()` 会报错 → 用 `look_at_from_position(pos, target)`。
- GDScript：字典取值用 `.get(key, default)` 防缺键崩溃；`var x := dict.field` 因 Variant 无法推断类型，需写 `var x: int = dict.field`。
- 手写 .tscn 时新增 `[ext_resource]` 必须同步把头部 `load_steps` 加 1。
- `String.replace()` 不接受函数回调（与 Python 不同）。
- 协程：控制器/编排函数里 `await` 信号或 timer；AI 同步路径走 `driver.gd`，人类异步路径走 `battle_ui.gd`，二者共用 `battle.gd` 分步 API。
- 局域网用官方 `ENetMultiplayerPeer`（`create_server(42420,1)` / `create_client(addr,42420)`）；主机 `set_bind_ip("*")` 同时听 IPv4/IPv6。`LanSession` 必须挂 `/root/LanSession` 才能在 `change_scene_to_file` 后保留 peer；RPC 节点路径两端一致，不用 autoload。SceneTree 测试里新建 session 后先等一帧再 host/join（`multiplayer` API 才就绪）。60 秒超时用 `Time.get_ticks_msec()`，不要用受 `time_scale` 影响的 Timer。协议 v4 的动作包含 `round`，大厅新增 READY/倒计时 RPC，战斗内新增 SELECTION 实时选骰预览（仅 UI，不参与结算）；主机要在发布“轮到你”快照**之前**清旧动作队列，不能在 `_lan_wait_remote()` 开头清，否则快速回包会被吞；`_reset_peer_after_failure()`/`close_session()` 先置 `_ended` 再关 peer；不要恢复未校验发送者的 BYE RPC。
- `-s` 无头脚本里等帧只能用 `await process_frame`（SceneTree 脚本没有别的帧回调）；`ui_play.gd` / `shot.gd` 都是这么驱动的，所以慢是逐帧造成的，不是卡死。
- `RichTextLabel` **没有** `set_bbcode()`：赋 `.text` 并设 `bbcode_enabled = true`；可点击词写 `[url=关键词]文字[/url]` 再连 `meta_clicked` 信号（局内效果显示入口就是这个机制，见 `glossary.gd kw_bbcode()`）。
- `RichTextLabel` 的 `fit_content` 只调高度、不提供最小宽度；直接放进 `GridContainer` 会被挤成一字一列。网格/卡片布局要给单元格设 `custom_minimum_size`（2026-10-25 曜彩六面表 bug 的根因）。
- **`RichTextLabel.fit_content` 在首帧宽度未布局时会把最小高度算成上千像素**：`_show_summary()` 先 `await process_frame`、`_sync_enemy_row()` 先判 `enemy_passive.size.x >= 100`，之后才用最小高度，否则信息条/面板会被撑成大黑块（2026-11-27 开局黑块根因）。
- `ScrollContainer.ensure_control_visible(control)` 必须在布局完成后调用：效果显示弹窗打开当帧行高/视口尚未确定，`GlossaryPanel._scroll_to()` 连续 6 帧每帧调用一次；官方实现按实际可见区域滚动，底部行贴底完整显示（不再手写 `scroll_vertical` 与夹取残行）。`ui_smoke` 断言末行矩形完全位于 `_scroll` 视口内；改滚动逻辑后跑 shot 目检 `shot_glossary.png`。
- `GameStateData` 初始为空（首次启动未选角/未选曜彩）；直接运行 `battle.tscn` 时 `battle_ui._ready()` 会回退到 physics/网络渗透，正常流程由 `select_ui._on_start()` 写入。测试脚本直接实例化战斗场景时建议显式设置 GameStateData（`ui_play.gd`/`shot.gd` 已这样做）。
- 场景唯一名：`@onready var x = %CharsGrid` 依赖 tscn 里该节点的 `unique_name_in_owner = true`；手写/复制节点时漏设会在运行时报 "Node not found"。
- `battle.gd` 的 `eval_cond()` / `apply_fx()` 用 `match` 分派字符串，**未命中静默失败**（条件返回 false、效果什么都不做，不报错）：新增条件/效果后必须写 keywords 断言确认真的触发了。
- 化学「升级」只提升骰型/最大面数，**保留当前点数、不重投**（用户 2026-11-12 裁决确认；DESIGN §2/§9；`_t_upgrade` 断言锁定）。旧文档曾写“按新面数重投”，不要据此给 `upgrade_sel` 补重投逻辑。
- AI 的 `_trigger_bonus()` 直接调用 `Battle.eval_cond()`（2026-11-12 起不再维护第二套条件判定）；历史教训：旧实现 `all_same` 只判「组合非空」，生命学院防御任意组合都被估成不屈 +6。改 AI 评估后跑 sim 看胜率变化（只记录不调参）。
- 逐骰提示 `_die_fx_hints()` 用 `AIController.combinations()` 穷举「刚好 need 颗且含全部命定骰」的选择，再用 `Battle.eval_cond()` 判定；`HINT_COND_TYPES` 只放骰值相关 `c.t`（当前 `has_pair`/`pairs_ge`/`all_eq_value`/`all_even`/`all_same`；对子类只在能凑对的骰下标注且选中对子即可金；网安 `sum_ge`、地球 50% 力量按 2026-11-27 裁决不标）。2026-11-12 修复了旧近似判断在命定骰强制入选时误报网安 `sum_ge` 的问题；浅色/金色两套显示共用 `_hint_passives()`，不要另写过滤。
- 状态栏 `EnemyStatus/PlayerStatus` 是信息条 VBox 的独立第三行，不要塞回名字/HP/HP 条所在的 HBox（长状态会挤窄 HP 条或顶出条外）。
- **新测试不要用 `assert`**：release 构建会剥离断言，失败时可能仍 `quit(0)`；稳定性测试统一 `_check` 计数 + `quit(1)`（`keywords.gd` 是正确范例）。
- **`SceneTreeTimer` 不属于场景**：旧版 `battle_ui._wait()` 用它，场景切换后计时器仍会 timeout，协程可能在已释放节点上恢复；现改为帧驱动（`await process_frame` + `get_process_delta_time()`，每轮检查 `is_inside_tree()`）。`dice_roll.roll()` 的 2.3s 演出计时在 2026-11-27 第三轮曾改为 `await process_frame`，但 2026-12-02 验收复查实测起始页投骰中切场景仍报 `Resumed function 'roll()' after await...`；现改为**本节点 `_process` 累计 elapsed**（节点释放即停），`_wait_token` 保留防重入。
- **异步流程必须在每个 await 后检查 `is_inside_tree()`/token**：2026-11-25 已给 `battle_ui` 主协程、投骰看门狗、`dice_roll` 加重入/存活守卫，但新增 await 点仍要自己检查；`game/scripts` 关键入口用 `push_error`/`is_inside_tree`，不用 assert。
- **同回合 API 幂等（2026-11-25）**：`Battle.commit_selection` 成功后 `p.sel` 非空，重复提交直接拒绝；`roll_phase` 用 `p.rolled` 每回合只投一次；提交后 `do_reroll`/`roll_yaocai`/`yaocai_usable` 一律拒绝；`round_close` 必须先 `settle`。写测试/摆状态时不要对同一方重复提交（keywords 的 `_t_field/_t_heal/_t_strength` 已改为一次提交到位）。
- **浸泡测试复现不靠种子**：`GameRng` 是 Crypto、禁止加 seed；失败时记录双方角色/曜彩、动作序列与掷骰结果/快照，用回放复现。
- 界面文本若只在 `_ready()` 或一次性构建函数里赋值，之后不会自动更新：凡随对局变化的（HP、等级徽章、状态栏）都要挂进 `refresh()`（2026-10-15 徽章 bug 的根因）。
- `round_close()` 末尾无条件 `round += 1`（终局那回合也加）：展示"总回合数"要用 `round - 1`。
- `ProgressBar` 用 `background`/`fill` 两个 StyleBoxFlat 主题覆盖上色；`show_percentage=false` 只留条。它放进 HBox 时要给 `custom_minimum_size` 才不会压扁（HP 条 180×16）。
- 固定尺寸弹窗做窄窗适配时，除了按 `get_viewport_rect()` 改 offset，还要处理**内容最小尺寸**：`GridContainer` 里的卡片有 170 最小宽度时，弹窗 offset 再小也会被内容顶宽；须同步降列/降卡片最小宽度（2026-10-25 曜彩弹窗）。
- 血量飘字用 `Battle.hits[*].amount`（实际扣血）与 `Battle.heals[*].amount`（实际回血）；`stats.dmg_taken/dmg_dealt` 自 2026-11-10 也按实际扣血累计，`s.dmg`（横幅「主伤害」）才是名义伤害（含溢出/不屈）；同批多笔按目标处理：我方底部向上叠，敌方顶部字号缩小并左右排开，避免出屏/盖住血条。
- 洞穿/力场/反击边界：力场只挡非洞穿的主伤害与连击各段；洞穿取攻击值、破力场且不触发反击（`settle()` 反击条件必须保留 `not summary.pierce`）；瞬伤/荆棘/中毒不吃力场（2026-11-10 修正）。
- 骇入目标最大骰为 1 点时也变为 2 点（全 1 时抬一颗，用户 2026-11-10 裁决，不是 bug）；不要改成「≤2 时不变」。
- 3D 骰体装配统一走 `DieVisuals.make_die_instance(d, spec)`（网格 + 材质 + 逐面 Label3D），`die_view` 与 `dice_roll` 不要再各自遍历 faces 挂数字，避免漏挂或材质不一致。
- 3D 骰的逐面数字不建议用 billboard（数字会脱离骰面）：每个面挂 `Label3D`，用「面法线 = 本地 +Z、投影 up = +Y」构造 Basis，`double_sided=false`；字高按该面内切圆半径算（约 1.35×inradius / font_size），只沿法线外移 0.0015，开深度测试。Godot 4.7.2 没有内置正四面体/正八面体/正十二面体 Mesh（`ClassDB` 只有 `BoxMesh` 等），d6/曜彩用 `BoxMesh`，其余用精确正多面体顶点生成 `ArrayMesh`；自定义网格按 Godot 顺时针正面绕序 `[0,i+1,i]`，否则 `CULL_BACK` 显示内壁。静态选骰视图用 `DieVisuals.display_rotation()`：结果面法线对准镜头，再按骰型绕屏幕水平轴上仰（`_display_tilt_for()`：d4 -28°、d6 -14°、d8 -8°、d12 -18°，负号使正面翻起、露出底面/侧面），正交镜头基础 `size=2.0`、按 `display_bounds()` 自动放大；三角面由 `_triangle_top_yaw()` 转到顶点朝上，刻字由 `align_display_labels()` 反算。投骰演出仍用 `_rest_rotation()` 的物理停姿。正十二面体面法线用顶点凸包支撑面算法生成（2026-11-11；2026-11-26 重做贴面/不透明/角度；2026-11-27 第二轮按骰型拆倾角）。
- KO 后边界：所有扣血/治疗/改点循环必须逐迭代或逐效果检查 `winner`；commit 瞬伤致死后 `settle()` 的跃升/骇入也不得再改点；`damage()`/`heal()` 对 HP≤0 目标直接返回；UI/driver 在攻方 commit 致死后跳过阵亡方防御阶段（2026-11-11）。
- 「攻击后」类被动（`attack_after`）必须放在 `settle()` 内攻击结算之后（主伤害/连击/反击之后、中毒之前）：放在 `commit_selection()` 会先写入力量，被 settle 重算攻击值时吃进本次伤害（地球曾因此虚增；用户 2026-11-11 裁决改为结算后生效）。`settle()` 里先用最终 `atk_value` 更新 `_ctx_a.atk_value` 再 `eval_cond`/`apply_fx`。
- 多来源连击已改计数（用户 2026-11-11 裁决）：`apply_fx` 写 `flags.combo_count`，`settle()` 逐段结算，`summary.combo_n` 为实际段数、`dmg2` 为各段合计；写测试/探针直接摆上下文时不要再用 `flags.combo = true`。多来源骇入仍是布尔 `hack_pending`（用户暂缓叠加），不要误改。
- 命定骰允许被重投（用户 2026-11-11 裁决）：UI 自动入选后重投会换面，`commit_selection()` 的 `_enforce_mingding` 必须保证重投后仍占选骰名额；命运签约六面全部带命定，重投不改变命定属性。
- 回合上下文缓存（`_ctx_a/_ctx_d/atk_value/def_value`）必须在 `round_open()` 清空：防御阶段可能因攻方 commit 瞬伤被跳过，残留的上一回合 bonus 会被 `settle()` 误用（2026-11-11 修复）。
- `roll_yaocai()` 现在内部走 `yaocai_usable()`、`do_reroll()` 检查 `rerolls > 0`：写测试/探针时不要绕过入口直接改 `yc_uses`/`rerolls`，否则会绕过次数与 KO 守卫。
- `do_reroll(idx, dice)` 现在**返回实际重投集合**：命定曜彩骰不能被取消选中，任何重投都会把它强制加入（用户 2026-11-11 澄清）；人类/AI 的 3D 演出必须用返回值，不要再用传入的 picks。`battle.is_mingding(d)` 是命定判定的唯一入口（UI 的 `_is_mingding` 已转调它）。
- 重投 3D 动画走 `battle_ui._animate_roll(picks, idx, true)`：只把本次重投的骰子放进 RollView（quick 约 1.3s），不要用整轮 `roll` 显示双方全部骰行；演出期间锁输入。`dice_roll` 的 spec/mesh/material 缓存键要区分骰型/曜彩名，新增骰型或改面表时同步检查。
- 投骰 3D 演出只在 `RollView` 显示期间存在，`shot.gd` 的七个静态截图抓不到翻滚瞬间（`shot_dice_selected.png` 只截静态选中态）；要验证骰子尺寸/刻字/停骰，开窗游玩看，或写临时探针（SubViewport 760×360 复刻 RollView，截图后连同 `.uid` 一起删）。
- 选骰界面 3D（2026-11-12）：每个 DieView 内是独立的 `SubViewport`，必须 `own_world_3d = true`、`transparent_bg = true`、`UPDATE_ONCE`；共用一个 World3D 会让各骰的相机/灯光/网格互相干扰（骰子错位或空白）。
- 静态骰只渲染一次：`battle_ui.refresh()` 走 `_sync_dice_row` / `_sync_enemy_row` 按 Die 复用 `_die_views` / `_enemy_views`（创建/清理统一走 `_obtain_view()` / `_prune_views()`），**不要重建 SubViewport**；改骰面/选中描边后手动触发一次重渲染，别改成 `UPDATE_ALWAYS`（N 个 SubViewport 会持续烧 GPU）。
- `SubViewport.size` 必须与渲染区一致（普通 128×108、敌方 96×96）：`SubViewportContainer.stretch = false` 时容器最小尺寸取子视口尺寸，视口 size 为 0 就会被布局压成空白。
- 静态骰的正交 `size` 不是固定 2.0：`DieView._apply_rest()` 用 `DieVisuals.display_bounds()` 算旋转后骰体（含 1.10 选中壳）的投影包围盒，把 pivot 沿镜头 right/up 移到渲染区正中，并按 `size = max(2.0, max(bbox_h, bbox_w/aspect)/0.94)` 自动放大。d8 的上下尖会把 size 顶到约 2.5；d4/d8/d12 若不这么做，顶尖/边角会被 SubViewport 裁掉（2026-11-27 修）。改 `display_rotation`/`TIER_RADIUS`/镜头/壳层比例后，用临时探针读 SubViewport alpha 边界验证（`edge=false`），不要只看截图猜。
- 无头模式的 `get_viewport_rect().size` 不一定是 1920×1080（本机 `-s` 实测为 1920×1920），不要用「视口中心」断言锚点控件的位置；按设计高度 540 或直接校验 offset。中心 `SelSum` 的 `ui_smoke` 断言即因此用 `540 + offset_bottom <= DiceTip.offset_top`。
- 选中描边是放大不透明反壳：壳材质 `cull_mode = CULL_FRONT`（只渲染背面，轮廓外形成描边）、`TRANSPARENCY_DISABLED`，骰体本身 `CULL_BACK` + `TRANSPARENCY_DISABLED`；普通选中金色壳层 `SEL_SHELL_SCALE = 1.10`（2026-11-26 第五轮由 1.06 加粗）、命定粉色 `LOCK_SHELL_SCALE = 1.06`。旧实现因自定义网格绕序反了，只能 `CULL_BACK` + additive 发光，已废弃（2026-11-26）。
- 选中材质切换已负责补帧：`DieView.set_selected()` 只改 `_selected` 并走 `_apply_outline → _apply_material`，不要再额外 `arm_render()`（会重复触发 `UPDATE_ONCE`）；`set_locked()` 在未选中时只变壳层可见性，仍需显式补帧。
- 骰下提示 `RichTextLabel` 的 `mouse_filter` 不能设 `IGNORE`（否则关键词 meta 点不到）；3D 骰本体的点击由 cell 上部无边框 Button 处理，两块区域不要重叠。
- 敌方骰块在信息条框外、名字正下方：`EnemyDiceBlock` 是 root 直系子节点（x = 敌条左 + 20）→ `EnemyDiceHead`（来源标题）+ `EnemyDice`（`GridContainer`，5 列、h 6/v 4，第 6 颗换行）+ 骰行**下方**的 `EnemyDiceTotal`（28px，仅提交后显示）。每颗用 `DieView.setup_enemy()`（cell 96×132 = 3D 96×96 + 36px/13px 提示），不可点击；与玩家骰共用 `DieVisuals.display_rotation()`/正交镜头/灯光/材质，只是尺寸缩小。信息条只按名字/被动/状态内容收紧，不再为骰块预留高度；块宽上限 680，避免压到居中横幅。`en.sel` 在 round_close 后可能含已移除的曜彩骰，展示/求总计前必须按 `en.dice` 过滤。
- `DieView.set_die()` 只在骰面（value/face）变化时 `_arm_render()`，选中/锁定变化各自触发；`refresh()` 不应无条件重渲染所有 SubViewport。隐藏后重新显示的敌方骰单独补一帧。

- **`add_theme_*_override` 是 UI 刷新的主要开销（2026-12-02 实测）**：每次调用触发主题传播；战斗页 refresh 中 `ButtonStyles.apply_primary` 单项约 826µs、选卡 `_refresh_yc` 约 14.9ms。随 refresh/状态信号反复调用的样式函数必须按「按钮+状态」缓存并在状态未变时 return（`ButtonStyles._applied`、`select_ui._style_sets/_style_applied`、`battle_ui._tip_state/_preview_lit`、`glossary._row_lit`）；新建 StyleBox 也按状态键缓存。改样式后写临时探针计时对比，别只看截图。
- **手动 `add_child` 的场景不是 `current_scene`（2026-12-02 探针踩坑）**：`change_scene_to_file` 只释放 `current_scene`；探针/测试里 `root.add_child(实例)` 的节点不会被释放，会残留并继续接收信号（联机探针曾把残留旧选卡页误认成再来一局的新页，`_starting=true` 使准备早退）。探针自己回收旧节点，或改用 `change_scene_to_packed`。
- **捕获 self 的 lambda 连接随实例释放自动断开（Godot 4.7 核实，非 bug）**：`get_viewport().size_changed.connect(func(): ...)` 在节点释放后连接数归零、emit 无错误；不要为它补 `_exit_tree` 断开。
- **tween 绑到被动画的节点**：`dice_roll` 用 `mi.create_tween()` 而非 `create_tween()`（后者绑 DiceRoll）：旧骰 `queue_free` 时 tween 随之 kill，避免重入/看门狗路径残留指向已释放节点的 tween。

- **加光/氛围层要在压暗层之上（2026-12-02）**：`Atmosphere` 用 `render_mode blend_add` 只加光；插在 `BgDim` 之下会被压暗吃掉大半，观感几乎无变化。顺序 Bg → Ambient → BgDim → Atmosphere → Vignette。canvas shader 用 `TIME` 驱动动画可免每帧脚本开销；新视觉脚本必须带 headless guard（dummy 渲染不编译 canvas shader）。
- **gl_compatibility 无屏幕纹理（2026-12-02）**：`hint_screen_texture`/BackBufferCopy 真模糊不可用（本机 Intel Arc 走 Compatibility）；玻璃感用半透 bg + 亮描边 + 软阴影近似，不要为模糊换渲染器。
- **shot.gd 偶发 `Can't save PNG at path`（2026-12-02 多次复现）**：Windows 对刚写过/刚被读图工具打开的 png 瞬时占用（索引/杀毒/句柄），重跑一次即成功；核对 `_frames/shot_*.png` 七张时间戳全部更新后再 Read 目检，不是代码 bug。

## 6. 常见故障排查

| 症状 | 原因与处理 |
|---|---|
| `-s` 脚本报 `Identifier "X" not declared` | 新 class_name 未进缓存 → 跑 `--headless --path . --import` |
| 运行报 `Identifier "GameState" not found` | 误用 autoload → 改用静态类 GameStateData |
| 编辑器打开项目卡导入 | 首次 import 需几十秒，属正常；`game/` 之外的参考件（`参考素材/` 下的 xlsx/png，以及曾经的 mp4）不会被导入 |
| 窗口黑屏/渲染异常 | project.godot 已设 gl_compatibility（Intel Arc 核显兼容）；如仍异常改 `[rendering] renderer/rendering_method` |
| 测试进程不退出 | SceneTree 脚本末尾必须 `quit(0)`；若 assert/运行时错误发生在 quit 之前（如 ui_smoke 断言失败），进程会挂住，需手动结束 Godot 进程 |
| `ui_play.gd` 一分钟没动静 | 正常：它逐帧驱动一整局（约 60s）；真出问题会打印 `UI PLAY TIMEOUT round=N` 并以退出码 1 结束 |
| `keywords.gd` 出现 `fail=N` | 每条失败会打印 `FAIL <断言名> <实际值>`；先对照 DESIGN §1/§3/§9 判断是"代码错了"还是"断言随新裁决该改"，别默认改断言 |
| `sim.gd` stderr 有 `Out of bounds get index` | AI 选骰组合为空——通常是攻/防等级超过骰池上限（`selection_count` 钳制被绕过），见 DESIGN §10 2026-10-13 条目 |
| 跑 shot.gd 时闪出一个窗口又关闭 | 正常：截图脚本需开窗渲染，截完自动 quit；无显示器环境（纯 headless 服务器）跑不了它 |
| shot.gd 截图是黑的/空的 | 未真正开窗（加了 `--headless`）或等待帧数不够；确认 `_frames/shot_*.png` 修改时间已更新再 Read |
| 选骰区 3D 骰空白/不显示 | 每颗骰的 SubViewport 是否 `own_world_3d=true`、`transparent_bg=true`、`UPDATE_ONCE`，且 `SubViewport.size` 与渲染区一致（普通 128×108、敌方 96×96）；`stretch=false` 时容器最小尺寸取子视口尺寸，size 为 0 会被压成空白 |
| 点击骰子无反应 | 点击目标是 cell 上部无边框 Button（3D 区域），不是骰下提示；确认无透明层/提示控件遮挡、Button `mouse_filter=STOP`，且池化后信号绑定在当前 DieView 上 |
| 选中的骰子变成纯色块/描边盖住骰面 | 先确认自定义网格绕序为 Godot 顺时针正面 `[0,i+1,i]`；描边壳材质应为 `CULL_FRONT` + `TRANSPARENCY_DISABLED`（1.06 倍反壳），骰体为 `CULL_BACK` + `TRANSPARENCY_DISABLED`。若壳误用 `CULL_BACK` 会与骰体重合；若绕序反了，`CULL_BACK` 显示的是内壁 |
| 敌方 96×132 缩小骰看不清 | 敌方行带 36px/13px 提示，但仍比玩家小；调整 `ENEMY_DIE_SIZE`/`ENEMY_SIZE` 与镜头距离，别照搬玩家 128×108 的尺寸。静态选骰为结果面正对镜头 + 按骰型上仰（d4 -28°/d6 -14°/d8 -8°/d12 -18°，正交镜头）；投骰演出仍用物理停姿，两者不要混用 |
| 开场动画黑屏/不进起始页 | 先 `--import` 导入 `game/assets/intro` 的 272 张 JPG；`opening.tscn` 是主场景；4.54s 白光后自动切 `start.tscn`（没有开始按钮）。无头模式跳过帧纹理但保留时间轴，ui_start 可验证自动跳转 |
| 选卡/战斗没有背景或 BGM | 确认 `game/assets/ui/bg_lab_night.png`、`game/assets/audio/*.wav` 已导入；`ambient_bg.gd`/`bgm.gd` 在 headless 下主动跳过，开窗才加载/播放 |
| `ui_smoke`/`ui_stress` 退出报 AudioStreamWAV/playback 泄漏 | 不要删 `opening.gd`/`ambient_bg.gd`/`bgm.gd` 的 `DisplayServer.get_name()=="headless"` guard；dummy 渲染/音频下加载纹理或播放会泄漏 |
| 战斗场景少 `%RoundLabel`/节点为空 | Night-Lab `battle.tscn` 把 `RoundLabel` 放进了 `RoundChip/RoundHBox/RoundVBox`，必须保留 `unique_name_in_owner=true`；当前 44 个 `%` 节点与 `$EnemyBar/$PlayerBar` 一个不能少 |
| 选卡右侧面板挤出屏幕/LAN 按钮压到面板外 | 右面板 578px、内容列 4×296+3×17=1235；`InfoLabel` 最小 130、`YcScroll` 210（曜彩按钮 3 列、44px + 行距 6，11 枚 4 行 194px 全部可见）、`StartBtn` 74、LAN 按钮 52；选中角色 + 三行联机状态时改字号/尺寸后跑 shot.gd 目检 1080p |
| 开场画面比例/黑边 | `opening.tscn` 的 `Video.stretch_mode` 用 `KEEP_ASPECT_COVERED`（6）铺满窗口；开场已无点击层，`ui_start` 断言没有 StartBtn 且能自动进 Start |
| 替换 xlsx 报 `WinError 5` | 用户 Excel 正开着该表（`参考素材/` 下有 `~$角色，骰子参数.xlsx` 锁文件）→ 请用户先关 Excel |

## 7. 与外部工具的边界

- 写 xlsx（数值表，位于 `参考素材/角色，骰子参数.xlsx`）用 Python 3.13 的 zipfile 改内部 XML；**写之前确认 Excel 已关闭**（存在 `参考素材/~$角色，骰子参数.xlsx` 锁文件时替换报 WinError 5）。读 xlsx 时注意：单元格 `t="s"` 的 `<v>` 是 sharedStrings 下标，需映射回原文。（`_xlsx/` 解包产物已清理，需要时重新解包即可。）
- 抽视频帧用 ffmpeg：`"/d/App files/ffmpeg-n9.0-win64-gpl-9.0/bin/ffmpeg.exe"`（Git Bash 路径；2026-12-02 核实已升级 n9.0，旧 n8.1.2 路径失效）。image2 序列默认从 1 起序；要 0 起序把 `-start_number 0` 放在**输出文件前**（输出选项）。
- GitHub 访问经 Watt Toolkit（Steam++）代理，直连 IP 不通。
- git：仓库已跟踪（分支以仓库当前状态为准）。**git 由用户全权负责**：AI 不执行 git 操作、不跟踪不汇报仓库状态；不擅自改 `.gitignore`。注意 `.gitignore` 未忽略 Excel 锁文件 `~$*.xlsx`，提交时留意别带上。
- AI 工具自身的坑（与 Godot 无关但会浪费时间）：控制台打印中文可能乱码（GBK 控制台）→ 让脚本写 UTF-8 文件再用 Read 看；搜索工具偶发漏报（明明存在却 "No matches"）→ 换 pattern 或直接 Read 文件确认；ripgrep 默认不支持 look-behind（`(?<!x)` 会报错）。
