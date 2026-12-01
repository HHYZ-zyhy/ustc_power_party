# AGENTS.md — 智能体接手入口（科大战力党）

> 任何 AI 编程工具 / 智能体打开本文件夹时，先读完本文件，再按下面的文档表深入。
> 本文件是速查与硬规则；细节以仓库内文档为准（冲突时：DESIGN.md > CONTEXT.md > 本文件）。

## 项目一句话

用户自研骰子对战游戏「科大战力党」：Godot 4.7.2 + GDScript，1v1 攻防选骰比点数，借鉴《崩坏：星穹铁道》「上骰了！战力党！」，角色为科大院系。工程在 `game/`；单机 PVE 与局域网 1v1（手动 IPv4/IPv6、ENet、UDP 42420）均已实现；启动先播开场过场（`opening.tscn`：110 帧原片 + 白光，播完自动进入起始页，不做「开始游戏」按钮），起始页左侧可点击 3D 骰盘、右侧单机/好友对决入口。两种模式共用同一个选卡页：单机入口隐藏联机按钮/状态行，好友对决自动打开联机浮层；联机连接成功后双方各点「准备」，3 秒同步倒计时再进入战斗。

## 5 份文档怎么用

| 文档 | 用途 | 什么时候读 |
|---|---|---|
| `AGENTS.md`（本文件） | 硬规则、命令速查、常见任务菜谱、架构速览 | 每次接手先读 |
| `CONTEXT.md` | 背景、代码架构、§5.1 代码索引、§5.2 字段词典、§5.3 审查入口、§7 进度、§8 踩坑 | 要改代码/查字段/查历史时 |
| `DESIGN.md` | 规则权威、18 关键词、12 角色/11 曜彩、§5.1 数据驱动合法取值、§9 约定、§10 决策日志、§11 待办 | 改规则/数值/看裁决时先读 |
| `README.md` | 文件/目录用途登记表、参考素材清单、game 工程结构、提交前检查 | 找文件/新增文件/交接环境 |
| `GODOT_GUIDE.md` | 启动方式、无头验证与期望输出、截图自检、API 踩坑、排错表 | 跑命令/环境报错/写探针 |
| `server/README.md` + `server/API.md` | 服务端使用部署与冻结接口（**2026-11-25 起暂缓，恢复时再读**） | 仅恢复服务端工作时 |

## 接手清单（新智能体 5 分钟上手）

1. 按阅读顺序读完核心四份文档（本文件 + CONTEXT + DESIGN + README 必读）；改服务端时加读 `server/README.md` + `server/API.md`。
2. 跑验证链确认环境：`--import` → `keywords.gd`（应 `KEYWORDS pass=1207 fail=0`）→ `sim.gd`（12 行胜率表）→ `ui_play.gd`（应 `UI PLAY DONE`，约 5-10s）→ `ui_smoke.gd`（应 `UI SMOKE OK`）→ `ui_start.gd`（应 `UI START OK`）→ `lan_state.gd`（应 `LAN_STATE OK checks=100 fails=0`）→ `ui_lan_anim.gd`（应 `UI LAN ANIM OK`）。命令与期望输出见下。
3. 记住硬规则（尤其：数值归用户、随机走 Crypto、不用 autoload、改完必验证、不擅自 commit）。
4. 有疑问先查 DESIGN §9 已定约定 / §10 决策日志——关键裁决与修复都有记录（早期逐轮 UI 细节已压缩）；审查 2026-11-12 / 2026-11-26 代码整理轮看 CONTEXT §5.3（含审查入口与不用重复报的既有取舍）；查不到再问用户，**不要自己定规则**。
5. 动手前先看两张表：DESIGN §5.1（数据驱动被动只能用哪些字符串，`match` 未命中会静默失败）与 CONTEXT §5.1（要改某功能去哪个函数）；改核心逻辑再查 CONTEXT §5.2（玩家状态字段词典）。
6. 待办清单在 DESIGN §11（分 P1~P4，含验收口径与"谁拍板"）。P1 稳定性、P2 局域网 1v1 已完成实现与自动验证，**待用户双窗/两台机实玩验收**；下一步 **P3 AI 强度改进是用户明确要求"届时提醒"的**——用户提起可玩性/难度时主动提；P4 美术待后续。

## 硬规则（违反即破坏用户信任）

- **数值所有权归用户**：`参考素材/角色，骰子参数.xlsx` 是唯一数值依据。改任何数值/角色/曜彩参数 = 先列方案给用户批准，批准后同步改 xlsx 与 `game/scripts/core/gamedata.gd`。
- **不做平衡调整**：机制与数值对齐米哈游官方版本（用户 2026-10-11 确认），离群值仅记录不处理。已知离群（2026-11-11 复核）：信息 83.3%、核科学 75.0%、工程 76.5% 偏高，数学 14.4% 偏低（管理 67.4% 仍在历史区间；Crypto 无种子，逐次波动数个百分点属正常）。
- **随机数必须走 Crypto**（`Crypto.new().generate_random_bytes`，Godot 4.7 方法名；禁止加种子通道）。
- **不要用 autoload**：`-s` 无头模式不注册 autoload；跨场景状态用静态类 `GameStateData`。
- **exe 全名调用**：`Godot_v4.7.2-stable_win64.exe`（在 PATH 中；不要简写、不要改名）。
- **改完代码必须无头验证再汇报**；无法验证时明说，不得暗示成功。
- **用户反馈逐条落实**，并追加到 `DESIGN.md` §10（决策日志）与 §11（进度）；用户用中文交流，界面文案全中文。
- 界面介绍文字（角色/曜彩）必须与 Excel 原文一致（gamedata.gd 的 intro 字段），不得简写。
- 参考素材（`参考素材/` 全部内容——xlsx、构思 txt、原作截图/效果/曜彩骰定义）只读；scratch 目录 `_frames/`、`_xlsx/` 已清理至最小：`_xlsx/original-backup.xlsx` 永久保留勿删，`_frames/ex*_*.jpg` 是唯一动态参考勿删，其余临时产物用完即删。
- **git 由用户全权负责**：AI 不执行 git 操作、不跟踪不汇报仓库状态；不擅自改 `.gitignore`；`~$*.xlsx`（Excel 锁文件）未被忽略，提交时别带上。
- **不擅自改 xlsx**：默认只读解析（Python zipfile）；确需写入先取得批准并备份。
- **外部结论一律复核**：第三方审计报告、网络抓取资料先对代码与 xlsx 核实再采信（2026-10-15 一份审计报告声称"已有裁决"，查证无实据）。
- **规则空白报裁决**：文档没定义的情形列方案给用户拍板，批准后改代码并回写 DESIGN §9/§10。
- **服务端数据口径归用户**：`server/` 只存 PVE/PVP 场次与胜场；新增统计字段或修改接口必须先裁决，并先改 `server/API.md`；保持零第三方依赖；不改 `game/`（客户端接入另议）。
- **云服务/战绩存储暂停（2026-11-25 用户决定）**：`server/` 保持原样，不删除、不修改、不继续投入，Ubuntu 验收暂停；恢复前需用户明确指示。
- **稳定性测试不得引入 RNG 种子**：`GameRng` 只有 Crypto；soak/fuzz 复现靠记录动作 + 掷骰结果/快照回放，禁止改 `game_rng.gd` 加 seed。
- **联机权威固定**：主机跑 `Battle` + Crypto，客机只发 `use_yaocai/reroll/commit` 意图；客机不跑权威结算、不自己生成随机结果；所有客机输入由主机用 `Battle` 现有入口校验。
- **联机范围（2026-11-30 用户要求）**：仅局域网、手动输入 IPv4/IPv6 地址 + UDP 42420；自动发现/42421 本轮暂缓（不要实现 `LanDiscovery`）；允许双方同角色/同曜彩；断线方判负、直接结束、不重连；单步 60 秒无动作判当前操作方负；输入昵称并显示“主机/客机”。
- **联机共享代码必须两端一致**：`scripts/net/lan_protocol.gd` / `lan_session.gd` 与 `battle.gd` 快照字段改动后，必须同时验证主机/客机；RPC 节点路径固定 `/root/LanSession`，不要改用 autoload。

## 命令速查（cwd 任意；本机 cmd/Git Bash 均可，勿加 Unix 管道）

```bash
cd "D:/warrior party/game"
Godot_v4.7.2-stable_win64.exe --headless --path . --import        # 新增 class_name/素材后必跑（视觉素材首次 276 步，数十秒）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/keywords.gd # 期望 KEYWORDS pass=1207 fail=0（<1s；改核心结算必跑）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/sim.gd      # 期望 12 行胜率表、stderr 无 Out of bounds（约 1-2s）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/ui_play.gd  # 期望 UI PLAY DONE winner=N round=N（time_scale=10，约 5-10s）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/ui_smoke.gd # 期望 UI SMOKE OK（<1s）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/ui_start.gd # 期望 UI START OK（开场→起始页/骰盘/点击重投/浮层/单机入口，约 2-3s）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/lan_state.gd # 期望 LAN_STATE OK checks=100 fails=0（快照/视图置换/协议/结果比分/准备倒计时/选骰预览过滤）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/ui_lan_anim.gd # 期望 UI LAN ANIM OK（客机动画队列/骰行隐藏/等待 ACK 时重投/缺失 id 恢复/客机视图拖拽/终局先播完排队动画）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/soak.gd      # 期望 SOAK OK games=2000 fails=0（约 5-15s）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/fuzz_actions.gd # 期望 FUZZ OK steps≥20000（默认 valid）
Godot_v4.7.2-stable_win64.exe --headless --path . -s res://tests/fuzz_actions.gd -- --mode=invalid # 期望 FUZZ OK steps=3000（默认，约 1s）
Godot_v4.7.2-stable_win64.exe --path . -s res://tests/ui_stress.gd    # 开窗压力测试（默认 10 局+50 往返、time_scale=60，约 35s；深度 -- --games=30 --cycles=100）；--headless -- --mode=lifecycle 只跑生命周期
Godot_v4.7.2-stable_win64.exe --path . -s res://tests/shot.gd     # 布局截图自检（开窗，输出 _frames/shot_*.png 七张，含选中态 shot_dice_selected.png、我方所选块 shot_own_selected.png）
Godot_v4.7.2-stable_win64.exe --path "D:\warrior party\game"      # 开窗游玩
# 局域网手测：两个窗口各开一次；起始页 →「好友对决」→ 选卡页自动打开联机浮层 → 一端“作为主机”，另一端输入主机显示的 IPv4/公网 IPv6 地址 + 昵称加入。
# 联机成功后双方选角/曜彩，各点右侧「准备」→ 页面同步 3 秒倒计时 → 自动进入战斗；战斗终局「再来一局」保持同一连接回选卡，「返回选卡」结束本次联机。

# 服务端（server/，Python 3.10+，零第三方依赖；**2026-11-25 起暂缓，以下命令仅供恢复时参考**；本机用 python，Ubuntu 用 python3）
cd "D:/warrior party/server"
python -m unittest discover -s tests -v      # 服务端单测（现 131 项，2 项 POSIX-only 跳过，应 OK）
python tools/smoke.py                        # HTTP 冒烟（应 SMOKE OK）
python -m compileall app tests tools         # 语法编译检查（退出码 0）
python -m app --db data/store.sqlite3 --port 8080  # 本机启动（默认 127.0.0.1:8080，Ctrl+C 停止）
```

标准流程：改代码 → import（如新增 class_name）→ keywords + sim + ui_play + ui_smoke + ui_start（改起始页/联机入口时）+ lan_state（改联机/核心快照时）+ ui_lan_anim（改联机投骰演出时）→ 稳定性阶段加跑 soak/fuzz（+ ui_stress）→ 改布局/字号加跑 shot.gd 并 Read 七张截图核对 → 联机改动再用两个进程/窗口贯通一局 → 汇报并提醒用户开窗确认视觉。服务端（**2026-11-25 起暂缓**）：单测 + 冒烟 + compileall；Ubuntu 部署/备份按 `server/README.md` §11 验收。

## 常见任务怎么做（菜谱）

| 任务 | 步骤 |
|---|---|
| 改角色/曜彩**数值** | 列方案给用户批准 → （用户或经批准后 AI）改 xlsx → 改 `gamedata.gd` → 改 DESIGN §4/§6 → 若 keywords 里有写死该数值的断言一并改 → 跑全链 → 把 sim 胜率变化贴给用户（**不调参**） |
| 改**规则/时序** | 先改 DESIGN（§1/§3/§9）→ 改 `battle.gd`（注意 §5.1 合法取值、结算顺序：改骰点的效果必须在求和前）→ keywords 加/改断言 → 全链 → §10 记一条 |
| 加**新关键词/效果** | `gamedata.gd KEYWORDS` 加定义（照 DESIGN §3 原文）→ `battle.gd apply_fx()` 加 `op` 分支（必要时 `eval_cond()` 加条件）→ `battle_ui.gd _fx_text()/_fx_name()` 加中文名 → 效果显示自动收录 → keywords 加断言 → 全链 |
| 加**新角色/新曜彩** | 用户先给 xlsx 数据 → `gamedata.gd` 加条目（intro 照录原文）→ 选卡界面自动列出（`select_ui.gd` 遍历 `GameData.CHARACTERS/YAOCAI`）→ 若新被动用骰值相关条件，把 `c.t` 加进 `battle_ui.HINT_COND_TYPES`（当前白名单 `has_pair`/`pairs_ge`/`all_eq_value`/`all_even`/`all_same`；对子类只标在能凑对的骰下、选中对子即可金；网安 `sum_ge` 与地球 50% 力量按用户裁决不标）→ keywords 加断言 → sim 局数会变（每角色 132 局、总 792 局是按 12 角色算的）→ 文档同步。**注意选卡默认状态**：初始不选中（`GameStateData` 为空），选中角色后自动带出 `yc_reco` 推荐；直接跑 battle.tscn 的兜底组合写在 `battle_ui._ready()`（physics/网络渗透），删改角色时一并检查 |
| 改**界面布局/字号** | 改 `battle.tscn` / `battle_ui.gd`（候选骰外观在 `die_view.gd`；坐标见 CONTEXT §5 布局段）→ 跑 shot.gd → Read 七张 png 核对 → 请用户开窗确认 |
| 改**起始页/联机入口** | `scenes/start.tscn` + `scripts/ui/start_ui.gd`（左侧骰盘复用 `DiceRoll.roll(..., spread)`/`DieVisuals`，固定 2 顶刊论文 + 2 六面 + 1 八面；`TRAY_SPREAD=2.1` 让骰子约战斗页大小；右侧单机/好友对决）→ 两种模式都切同一个 `select.tscn`；单机入口隐藏联机按钮/状态行，好友对决只置 `GameStateData.lan_prompt=true` 并由 select_ui 自动打开唯一联机浮层，起始页不再建会话；地址文案统一 `LanUi.host_addresses_text()`；联机按钮为准备、双方准备后 3 秒倒计时；选卡页左上角「返回」回起始页；跑 ui_start + 双进程准备/倒计时探针（验证后删）→ 开窗目检 |
| 改**开场/视觉皮肤** | `scenes/opening.tscn` + `scripts/ui/opening.gd`（110 帧原片 + 白光，播完自动切 `start.tscn`，无按钮；loop_*.jpg 只供战斗页 ambient_bg.gd）；战斗视觉在 `battle.tscn`（`Bg`/`Ambient`/`Vignette`/玻璃面板）+ `scripts/ui/ambient_bg.gd`（循环帧顶部区域，24fps 乒乓）+ `battle_skin.gd`（战绩面板深色玻璃）+ `bgm.gd`；选卡视觉在 `scenes/select.tscn` 与 `select_ui.gd` 的 `_make_char_card/_apply_card_style/_apply_dice_style/_style_primary/_style_outline`。素材在 `game/assets/{intro,audio,ui}`，新增素材后先 `--import`；改开场/选卡/布局跑 ui_start + ui_smoke + shot.gd 并 Read 截图；无头测试跳过纹理/音频（`ambient_bg.gd`/`bgm.gd`/`opening.gd` 的 headless guard），不要删 |
| 改**联机协议/流程** | 先读 `scripts/net/lan_protocol.gd` / `lan_session.gd` 与 DESIGN §10/§11；主机/客机 RPC 必须两端同名、节点路径 `/root/LanSession`；改快照字段同步 `battle.gd snapshot/restore_snapshot` 与 `tests/lan_state.gd`；大厅准备/倒计时改动要同时验证 READY、双方准备、3 秒倒计时、取消/断线/再来一局；战斗内 `SELECTION` 预览只作 UI（带 round/phase、id 过滤），不得参与权威结算；跑 lan_state + 两个进程贯通一局 + 完整 PVE 链；不引入 autoload/种子 |
| 查**某个数值为什么是这个** | Grep `battle.gd` 对应函数（索引见 CONTEXT §5.1）→ 对照 DESIGN §1/§3/§9 与 §10 决策日志 |
| 写**临时探针**验证猜想 | 新建 `game/tests/probe_*.gd`（`extends SceneTree`，末尾 `quit(0)`）→ 无头跑 → **验证完删掉脚本与同名 `.gd.uid`**（规范见 GODOT_GUIDE §3b） |
| 改**服务端接口/部署/备份** | **2026-11-25 起暂缓，恢复前不做**；恢复时：接口先改 `server/API.md`，部署先改 `server/README.md` → 改 `server/app/` 或 `server/deploy/` → `cd server` 跑 `python -m unittest discover -s tests -v`（131 项）+ `python tools/smoke.py` + `python -m compileall app tests tools` → Ubuntu 按 `server/README.md` §11 验收；不碰 `game/` |

## 架构速览

- **纯逻辑层** `game/scripts/core/`：
  - `die`（sides/value/yaocai/face，升级链 d4→d6→d8→d12）、`game_rng`（仅 Crypto）、`game_state`（静态跨场景）。
  - `gamedata`：12 角色 + 11 曜彩面表/使用条件 + 18 关键词 + `SIDES_TEXT`；数值照 xlsx 录入。
  - `battle`：分步回合 API + 结算时序 + `hits` 逐笔掉血 + 每回合幂等守卫；`eval_cond/pairs_count/dice_sum/pool_count` 为静态纯函数，结算/AI/界面共用。
  - `ai`：贪心选骰/重投/曜彩；条件判定直接调用 `Battle.eval_cond`；`combinations()` 也供逐骰提示。
  - `driver`：同步编排（无头模拟）。
- **联机层** `game/scripts/net/`：
  - `lan_protocol`：协议 v4（动作包含 `round`；大厅 READY + 3 秒倒计时；战斗内 `SELECTION` 实时选骰预览；旧客机握手拒绝）、固定 UDP 42420、昵称 1–16、IPv4/IPv6 校验、动作类型、预览 id 过滤、64 KiB 包上限。
  - `lan_session`：ENet 官方实现；Node 挂 `/root/LanSession`（非 autoload）跨场景存活；静态 `current`；主机/客机握手（客机 20 秒未完成 HELLO_ACK、主机侧 15 秒未收到 HELLO 即断开释放客机位）、大厅选角、START、客机战斗场景就绪（`BATTLE_READY`）、动作意图、快照 revision、RESULT、断线判负、再来一局；`client_lobby_ready` 防 START 抢在客机选卡页就绪前到达；主机侧大厅/动作/`BATTLE_READY`/再来一局 RPC 均要求 `handshake_done`（半开连接不能推进状态）；RESULT 携带主机权威 `score`，客机优先采用、旧包才按 winner 累加。
  - 主机权威：主机 `battle_ui._run_lan_host()` 跑回合；客机 `_run_lan_view()` 只收快照；快照视图置换使客机本地玩家永远在 `players[0]`；Die 用稳定 `id`，`Battle.snapshot()/restore_snapshot()` 重建引用；快照 meta 的 `anim/anim_ids/anim_idx/anim_quick` 让两端按同一批骰子播放投骰/重投/曜彩动画（客机 `_lan_anim_queue` 串行播放）；主机等客机 `BATTLE_READY` 后才开第一轮；客机收到 RESULT 时先播完已排队动画再收面板。
- **UI 层** `game/scripts/ui/`：
  - `opening`：主场景 `scenes/opening.tscn`（`project.godot` 的 `run/main_scene`）。播放 `assets/intro/intro_*.jpg` 110 帧原片，4.54s 白光峰值时自动淡黑切 `start.tscn`；没有「开始游戏」按钮/透明点击层，也不在开场加载 162 帧循环（循环帧只供战斗页 ambient_bg.gd）。无头模式跳过纹理/音轨但保留时间轴，ui_start 仍验证自动转场。
  - `start_ui`：起始页 `scenes/start.tscn`。左侧骰盘复用 `DiceRoll`/`DieVisuals`，固定 2 颗「顶刊论文」曜彩骰 + 2 颗普通六面 + 1 颗普通八面，进入自动投一次、点击骰盘重投（`TRAY_SPREAD=2.1` 放大起始页镜头/摆位，屏幕骰子约战斗页 128×150 大小；战斗默认 1.0）；右侧「单机游戏」「好友对决」；两种模式都切同一个选卡页，好友对决只置 `GameStateData.lan_prompt=true`，由 select_ui 自动打开唯一联机浮层；起始页不建立 `LanSession`、不播 BGM，联机会话统一在选卡页创建。
  - `lan_ui`：起始页/选卡页共用主机地址文案（`LanUi.host_addresses_text()`，去重/过滤 loopback/APIPA、IPv4/全局 IPv6/链路本地分组），纯展示无 RPC。
  - `ambient_bg`：战斗页 162 帧循环背景（`assets/intro/loop_*.jpg` 顶部 515px，24fps 乒乓，线程预取 ±12 帧；无头跳过）；`bgm`：WAV 全曲循环 + 播放（无头跳过）；`battle_skin`：战绩面板显示时覆盖 Night-Lab 深色玻璃样式。
  - `select_ui` / `battle_ui`：选卡与战斗编排（人类=玩家 0 异步）。`select_ui` 为 Night-Lab 重设计：运行时生成 4 列角色卡（院系色条/徽章/生命攻击防御条）与 2 列曜彩按钮；单机入口隐藏联机按钮/状态行、按钮为「开始对局」，好友对决进入联机模式后才显示「联机设置」与准备状态；唯一的「局域网联机」模态浮层负责昵称/IP/主机/加入/状态/本机地址（好友对决进入时自动打开，Esc 关闭）；联机选卡按钮为「准备 / 取消准备 / 准备完成」，双方准备后中央显示 3 秒同步倒计时再开局；左上角「返回」回起始页，不再直接退出。`battle_ui` 含 HP 条、掉血飘字、状态栏、选骰提示、敌方骰块、战绩页、LAN 主机/客机分支与 60 秒超时、终局「再来一局」。
  - `button_styles`：战斗页按钮样式（`ButtonStyles.apply()` / `apply_primary()` / `TEXT_DIS`）；选卡页 Night-Lab 样式在 `select_ui` 的 `_style_primary/_style_outline/_apply_card_style/_apply_dice_style`，不要再复制到战斗页。
  - `die_visuals`：3D 骰几何/材质/贴面刻字/停骰姿态/灯光静态缓存；`make_die_instance()` 统一装配网格+逐面数字。
  - `die_view`：单个骰子的静态 3D 视图（无边框 Button + SubViewport；普通 128×150、敌方 96×132）；选中金边放大 1.10、命定粉边 1.06 的不透明反壳描边；双方共用同一停骰姿态；`_apply_rest()` 按投影包围盒居中并按骰型自动放大正交 size（d8 约 2.5），避免顶尖被裁。
  - `dice_roll`：3D 真骰型投骰演出（重投 1.3s 短版；`roll(..., spread)` 可选放大镜头与摆位，战斗不传保持 1.0）。
  - `glossary`：效果显示弹窗（全量可滚动、高亮定位、窄窗收窄；滚动定位用官方 `ScrollContainer.ensure_control_visible()`；确认/重投/使用曜彩/打开曜彩弹窗/进入战绩页自动关闭）。
  - 骰行池化：`battle_ui._obtain_view()/_prune_views()` 统一创建/复用/清理，`_sync_dice_row()/_sync_enemy_row()` 增量刷新。
- **服务端** `server/`（**2026-11-25 起暂缓**）：Python 3 标准库 + SQLite、零第三方依赖、HTTP JSON `/api/v1`、默认 `127.0.0.1:8080`；只存 PVE/PVP 场次与胜场；`server/README.md` + `server/API.md`。
- **回合编排**：`round_open()` → 每方在自己的阶段 `roll_phase(idx)`（不再预投；未投掷的普通骰核心 value=0、曜彩骰 face<0，界面统一显示占位「1」）→ 该阶段曜彩/重投 → `commit_selection` → `settle()` → `round_close()`（末尾无条件 `round += 1`）。中心只显示当前选骰一方的骰子点数（我方蓝/对方红）；对方已提交合计在敌方骰块下方，我方提交后所选骰子移到右下块、合计在上方。LAN 在对手选骰过程中用 `SELECTION` 预览同步实时合计。
- **结算时序**：跃升/骇入先改点（先跃升后骇入）→ 重算攻防值 → 瞬伤已即时 → 荆棘 → 主伤害/连击/洞穿/反击 → 攻击后被动 → 中毒；**一方 KO 后所有效果停止**；HP 钳制 ≥0，无平局。
- **布局（1080p 基准）**：敌条 x360 起、y16 起，只放名字/HP/曜彩/被动/状态并按内容收紧；敌方骰块在框外、名字正下方 x380、cell 96×132（每行 5 颗、第 6 颗换行、来源标题行右侧「总计 N」）；横幅+预期效果居中 / 投骰演出 / DiceTip y664–692 / DiceRow x±700、y720–870（128×150）/ 日志 y872–910 / 玩家条 y910–1064 / 按钮列 260px / 曜彩弹窗右上。Night-Lab 视觉另加左侧 `RailEChip`/`RoundChip`/`RailPChip` 与顶栏 `EnemyTag`/`PlayerTag`/`Version`，`RoundLabel` 仍在 `RoundChip` 内且保留 `%RoundLabel`；背景 `Bg`/`Ambient`/`Vignette` 只做视觉、不参与交互布局。选卡页改为 4 列角色卡（296×226，x44..1283）+ 右侧 562px 曜彩/出战确认面板（x −606..−44），联机浮层居中 640px。详见 `CONTEXT.md` §5。

## 当前状态（2026-12-01）

**现在能玩**：开场过场（自动跳转）→ 起始页（可点击 3D 骰盘、单机/好友对决入口）→ 两种模式共用选卡页（单机隐藏联机入口；好友对决自动打开联机浮层）→ 单机 PVE / 局域网 1v1 战斗与统一战绩页；局域网为手动 IPv4/IPv6 + UDP 42420，主机显示各网卡 IPv4/公网 IPv6，主机权威、客机意图、双方准备后 3 秒同步倒计时、断线判负、60 秒超时、会话比分；12 角色 / 11 曜彩；Night-Lab 视觉（选卡重设计、战斗动态背景/玻璃面板/BGM）；3D 投骰、未投掷骰显示占位 1、选骰与敌方骰（支持按住左键拖拽多选/取消）；中心当前方骰子点数（我方蓝/对方红）+ 左上/右下所选骰块（LAN 实时）；选卡页「返回」回起始页。

**当前优先级**：**P2 局域网 1v1（实现完成，待用户双窗/两台机实玩验收）→ P3 AI 强化 → P4 美术（Night-Lab 视觉已合入，待用户验收）**；云服务/战绩存储暂停（`server/` 原样保留）。

**最近完成**
- **2026-12-01 首回合防御方未投掷骰显示占位 1（无规则/数值改动）**：按用户反馈“防御方骰子显示还是全部空白，应该改为一点”，未投掷骰不再显示空骰面。`DieVisuals` 新增 `UNROLLED_FACE_TEXT="1"`；未投掷普通骰（value=0）与曜彩骰（face<0）只显示朝向镜头的第 0 面 Label3D 并把文字临时改为「1」，其余面刻字隐藏；`_label_for()` 用 `face_text` meta 保存原面文字，投出后 `apply_face_label_visibility()` 恢复全部真实刻字。核心 `Die.value/face` 不变（仍为 0/-1），不参与结算；tooltip/曜彩面效果仍显示「未投掷」。`shot.gd` 的敌方已提交截图夹具补真实点数，避免「总计 0」与骰面不一致。`ui_smoke` 断言防御方 value=0、第 0 面可见且为 1、其余面隐藏，并覆盖曜彩骰第 0 面非 1 时的占位/投出恢复。验证：keywords 1207；sim 12 行；ui_play winner=1 round=3；ui_smoke；ui_start；lan_state 100；ui_lan_anim；soak 2000 局 0 失败（68978 项）；fuzz valid 20006 步 0 失败（483162 项）；fuzz invalid 3000 步 0 失败（3008 项）；ui_stress 142 项 0 失败 0 泄漏；shot 七图（`shot_dice_selected.png` 敌方总计 3；占位 1 由 ui_smoke 断言，截图先手随机）。无规则/数值/服务端/git 改动；本条取代同日早先“未投掷保持空骰面”的显示口径。
- **2026-12-01 占位 1 后效率/信号稳定性收口（无规则/数值改动）**：①`die_view.gd` 新增 `_labels_rolled` 缓存（-1 未知/0 未投掷/1 真实刻字），只在视图重建、骰面变化或“未投掷↔已投出”切换时调用 `DieVisuals.apply_face_label_visibility()`，避免每次 `refresh()` 重复写 Label3D/文本；②`battle_ui._animate_roll()` 先挂 `DiceRoll.finished` one-shot 再 `roller.roll()`，即使演出异常或未来同步 emit 也不会错过信号白等 8 秒看门狗；正常结束仍统一断开；异常路径残留的旧回调也先断开防串台；③`die_visuals.gd` 用 `FACE_TEXT_META`/`UNROLLED_FACE_INDEX` 常量替代 `face_text`/索引 0 魔法值；`ui_smoke` 增加同一视图“未投掷→投出→未投掷”的刻字缓存切换断言。验证：keywords 1207；sim 12 行；ui_play winner=1 round=8；ui_smoke；ui_start；lan_state 100；ui_lan_anim；soak 2000 局 0 失败（68968 项）；fuzz valid 20006 步 0 失败（482962 项）；fuzz invalid 3000 步 0 失败（3008 项）；ui_stress 142 项 0 失败 0 泄漏；shot 七图刷新。无规则/数值/服务端/git 改动。
- **2026-12-01 中心点数标题用词修正（无规则/数值改动）**：用户指出画面中间应显示「我方骰子点数」。`battle.tscn` 的 `SelSumTitle` 默认值、`battle_ui._set_sum_side()` 的动态标题、`ui_smoke`/`ui_lan_anim` 断言统一从旧文案「我方/敌方投资点数」改为「我方/敌方骰子点数」；UI 场景/代码/测试检索已无该旧文案（文档仅保留本条说明）。验证：keywords 1207；sim 12 行；ui_play winner=1 round=4；ui_smoke；ui_start；lan_state 100；ui_lan_anim；soak 2000 局 0 失败（69102 项）；fuzz valid 20001 步 0 失败（482430 项）；fuzz invalid 3000 步 0 失败（3008 项）；ui_stress 142 项 0 失败 0 泄漏；shot 七图刷新（中心显示「我方骰子点数」）。无规则/数值/服务端/git 改动。
- **2026-12-01 拖拽选骰（无规则/数值改动）**：按住左键滑过多个骰子可一次选择/取消。按下只记起点，滑到另一颗才进入拖拽；起点未选→整段选择、已选→整段取消；命定骰跳过，每颗只处理一次；原地按下-松开仍是原单颗 toggle。玩家候选行 `Button.button_down/up` 接 `_on_die_button_down/_on_die_button_up`，拖拽用全局 `_input` 的 `InputEventMouseMotion.position` 命中 `_die_views.get_global_rect()`，`_process` 在松手/阶段结束兜底；拖拽结束抑制 release 时 Button 补发的 `pressed`（200ms），避免起点二次反转。每滑到新骰子 `_lan_send_preview()` + `refresh()`，LAN 两端实时合计同步。拖拽只在 `battle_ui` 实现一份，PVE/LAN 主机/客机共用；`ui_lan_anim` 也覆盖客机视图拖拽。验证：ui_smoke 拖拽选择/反向取消/原地点击；窗口探针真实鼠标 select/deselect/click 均 true（已删）；keywords 1207；sim 12 行；ui_play winner=1 round=9；ui_start；lan_state 100；ui_lan_anim；soak 2000 局 0 失败（68886 项）；fuzz valid 20003 步 0 失败（482622 项）；fuzz invalid 3000 步 0 失败（3008 项）；ui_stress 142 项 0 失败 0 泄漏；shot 七图；双进程完整 LAN 一局 host winner=0 / client winner=1（round=17，客机 drag_used=true，镜像），探针已删。无规则/数值/服务端/git 改动。
- **2026-12-01 选骰展示复查与效率收口（无规则/数值改动）**：复查确认三条显示要求均已实现（左上敌方所选、右下我方所选、中心当前方骰子点数蓝/红、未选方已提交合计贴骰块上/下）。收口：`_view_active_idx()` 统一权威 idx→视图 idx（非法值 -1，客机置换仅一处）；`_enemy_sum_now()` 统一「预览→已提交→-1」；`_sum_side` 缓存中心阵营，只在蓝/红切换时重套样式；中心/贴块总计文本仅在变化时赋值；快照 `start/round_open` 恢复候选行。`ui_smoke` 增加 6 颗所选块换行/不压玩家条断言。验证：keywords 1207；sim 12 行；ui_play winner=1 round=7；ui_smoke；ui_start；lan_state 100；ui_lan_anim；soak 2000 局 0 失败（68804 项）；fuzz valid 20001 步 0 失败（482954 项）；fuzz invalid 3000 步 0 失败（3008 项）；ui_stress 142 项 0 失败 0 泄漏；shot 七图；双进程完整 LAN 一局 host winner=0 / client winner=1（round=8，镜像），探针已删。无规则/数值/服务端/git 改动。
- **2026-12-01 选骰展示：中心当前方骰子点数 + 左上/右下所选骰块（无规则/数值改动）**：中心改为唯一 `SelSum` 圆环，只显示当前选骰一方——我方蓝「我方骰子点数」/对方红「敌方骰子点数」，由 `_active_idx` 驱动；LAN 对手选骰优先用 `_enemy_live_ids` 实时预览，否则用已提交 `players[1].sel`，都没有显示 0；移除 `EnemySelSum` 并列粉圈。敌方 `EnemyDiceTotal` 移到骰行下方（仅提交后显示）；新增右下 `PlayerDiceBlock`（合计在上、5 列 96×132、标题「我方所选」在下），右缘 1540/底缘 906 与左上敌块镜像；我方提交后候选行隐藏、所选骰子移到右下块，新回合恢复候选行。`_own_selected()` 过滤已移除曜彩骰并按值排序；`_active_idx` 在 PVE 阶段/提交、LAN 主机本地/远程、客机快照 `active` 视图置换时同步，纯 UI 不参与权威结算。验证：keywords 1207；sim 12 行；ui_play；ui_smoke（单中心蓝/红/隐藏、贴块布局）；ui_start；lan_state 100；ui_lan_anim；soak 2000 局 0 失败（68876 项）；fuzz valid 20007 步 0 失败（482857 项）；fuzz invalid 3000 步 0 失败（3008 项）；ui_stress 142 项 0 失败 0 泄漏；shot 七图（新增 `shot_own_selected.png`）；双进程完整 LAN 一局 host winner=0 / client winner=1（round=10，镜像），探针已删。无规则/数值/服务端/git 改动。
- **2026-12-01 第三轮复查（未投掷骰刻字 / 合计隐藏两态 / 预览收口；无规则/数值改动）**：①3D 投骰演出中未投掷的曜彩骰原来会露出第 0 面刻字（可能恰好是 1 点）；新增 `DieVisuals.face_labels_visible()/apply_face_label_visibility()`，`DieView` 与 `DiceRoll` 共用，空骰面在静态行和演出中都隐藏数字。②中心合计隐藏拆成 `_sum_anim_hidden`（投骰/重投/曜彩演出）与 `_sum_phase_hidden`（结算/终局/超时/断线），动画结束只清动画标志，不会把结算/终局合计错误恢复；坏 anim meta 不再永久隐藏；ACK 拒绝/无动画时恢复。③LAN `SELECTION` 预览收口：只更新合计标签而非整页 `refresh()`（避免提前消费掉血飘字）、重复预览去重、发送前检查连接/回合、接收端拒绝非法回合/阶段；`_on_reroll` 重投前真正隐藏合计。验证：keywords 1207；sim 12 行；ui_play；ui_smoke（新增两态隐藏断言）；ui_start；lan_state 100；ui_lan_anim（预览过滤）；soak 2000 局 0 失败（68900 项）；fuzz valid 20003 步 0 失败（482930 项）；fuzz invalid 3000 步 0 失败（3008 项）；ui_stress 142 项 0 失败 0 泄漏；shot 六图；双进程完整 LAN 一局 host winner=1 / client winner=0（round=10，预览 18/20）；预览 RPC 双向探针均 OK（已删）。无规则/数值/服务端/git 改动。**未投掷骰“空骰面”显示口径已被上方占位 1 条取代；隐藏错误第 0 面的实现保留。**
- **2026-12-01 第一回合防御方空骰面 + 双方选骰合计 + LAN 实时预览（无规则/数值改动）**：①`battle_ui._open_round_ui()` 不再预投双方，只在各阶段 `roll_phase(idx)` 时投掷；首回合防御方在未投出前保持空骰面（`DieView` 隐藏全部贴面 Label3D），敌方标题显示「敌方未投掷」，第 2 回合起未重投仍显示「敌方上回合」。②战斗页中心新增敌方合计（粉色圆环 `EnemySelSum/EnemySelSumValue`）与我方蓝圈并列；我方合计随 `_sel` 实时更新，敌方合计在对手提交（`_en_committed`）或 LAN 实时预览（`_enemy_live_ids`）时显示，投骰/结算/终局隐藏；`_update_sel_sum()` 统一口径，移除 0.9 秒短时 `_enemy_sum_shown`。③协议升 v4：新增 `SELECTION` 实时选骰预览 RPC（`send_selection_preview/selection_preview_received`，带 round/phase，`LanProtocol.valid_preview_ids` 过滤 id），主机/客机在对手选骰过程中都能看到实时合计；提交后由快照 `players[1].sel` 持续显示，不参与权威结算。④`_yaocai_face_fx` 对 face<0 返回空，未投掷曜彩骰提示「未投掷」而不是第 0 面效果。验证：keywords 1207；sim 12 行；ui_play；ui_smoke（空骰面/双合计/预览）；ui_start；lan_state 100；ui_lan_anim；soak 2000 局 0 失败（68850 项）；fuzz valid 20008 步 0 失败（483140 项）；fuzz invalid 3000 步 0 失败（3008 项）；ui_stress 142 项 0 失败 0 泄漏；shot 六图刷新。双进程完整 LAN 一局 host winner=1 / client winner=0（round=10，镜像），两端各收到 18/20 个实时预览包；临时探针/截图已删。无规则/数值/服务端/git 改动。**该条空骰面显示已被上方占位 1 条取代；不预投逻辑保留。**
- **2026-12-01 欢迎页骰子缩小 / 返回按钮 / 联机入口收口 / 主机地址与准备倒计时（无规则、数值改动）**：①起始页 `TRAY_SPREAD` 1.35→2.1，骰子屏幕尺寸从约 180–200px 降到约 120–150px，接近战斗页候选骰；骰盘视觉尺寸基本不变。②选卡页左上角 `QuitBtn`（退出）改为 `BackBtn`（返回），`_on_back()` 先结束当前 `LanSession` 再切 `start.tscn`，不再 `get_tree().quit()`；底部提示同步。③单机入口不再显示联机按钮/状态行，右侧按钮为「开始对局」；好友对决进入后 `_lan_mode=true` 才显示「联机设置」/准备状态，未连接时点准备会重新打开联机浮层而不会落回 PVE。④主机地址改用 `IP.get_local_interfaces()`，按网卡列出 IPv4 与公网 IPv6（2000::/3），VPN/ULA 与链路本地单列；多网卡多个值全部显示，地址滚动区 220→320px。⑤联机大厅协议升 v3：新增 `READY` 与倒计时 RPC，`host_click_ready/client_click_ready/countdown_active`；双方选角合法后各点「准备」，主机在 `client_lobby_ready` 且双方准备后启动 3 秒真实时间倒计时（`ignore_time_scale`），客机同步显示「3/2/1/开始！」；本地点准备即锁定选角（取消准备后可改选），倒计时期间不可取消；选角变化会撤销倒计时，断线/重赛/开局都会清空准备状态；`host_start()` 必须双方已准备；`_clear_ready_state()` 统一清准备标记，`LanUi` 兼容 `Array`/`PackedStringArray`，`LanProtocol.valid_selection` 要求有曜彩角色必须带曜彩（空曜彩只允许 yc=0 角色），`lan_state` 增至 97 项。验证：`keywords 1207`、sim 12 行、`ui_play`、`ui_smoke`、`ui_start`（含返回回到起始页）、`lan_state 97`、`ui_lan_anim`、`ui_stress 142`、`shot` 全绿；双进程探针倒计时 host/client 均约 3202ms 后进入 Battle，完整 LAN 一局 host winner=0 / client winner=1（round=9）；临时探针/截图/日志已删。无规则/数值/服务端/git 改动。
- **2026-12-01 欢迎页/选卡/战斗统一（无规则/数值改动；联机按钮/开始按钮口径已被上条取代）**：①选卡页字体/图标放大——角色卡徽章 46→54、字 22→30，角色名 17→20，生命/攻击/防御标签 13→15、数值 18→22，曜彩按钮 17→20 且 44px 高/6px 行距（11 枚仍全可见），右侧标题/说明/出战信息/开始按钮与顶栏字号同步放大。②开场不再做「开始游戏」按钮：保留 110 帧原片 + 白光过场，播完自动切 `start.tscn`；opening 不再加载 162 帧循环、不再显示烤入按钮/BGM，循环帧只供战斗 ambient。③单机/联机统一：起始页不再建会话/维护 LAN 浮层，「单机游戏」和「好友对决」都切同一个 `select.tscn`，好友对决只置 `GameStateData.lan_prompt` 让选卡页自动打开唯一联机浮层（当时选卡页始终显示联机按钮/状态行、按钮恒为「开始对局」；该口径已被上条“单机隐藏联机入口 + 联机准备/倒计时”取代）；战斗页左上角状态标签两种模式共用（PVE 显示单机/我方/敌方，LAN 显示主机/客机昵称），结算页按钮统一为「返回选卡 / 再来一局」，PVE 也支持再来一局；抽出 `_open_round_ui()/_settle_round_ui()` 供 PVE 与 LAN 主机共用回合开始/结算大字。验证：ui_start/ui_smoke/ui_play/lan_state/ui_lan_anim 全绿；双进程起始页→好友对决→选卡→开局并自动打到第 12 回合终局（host winner=0 / client winner=1，统一结算页「返回选卡/再来一局」）；PVE 再来一局探针重开 Battle；探针已删。
- **2026-12-01 第二轮代码复查（无规则/数值/联机逻辑改动；开场点击层已被后续自动跳转取代）**：开场 `Video` 由 `KEEP_ASPECT_CENTERED` 改为 `KEEP_ASPECT_COVERED`，与 `_update_overlay()` 的 cover 点击层公式一致；`_update_overlay()` 缓存视口尺寸，只在窗口尺寸变化时重算。选卡页曜彩行高 48→42、行距 10→8，11 个曜彩 6 行共 292px 全部落在 300px `YcScroll` 内（截图核对，`ui_smoke` 加“全部可见”断言）；联机 START 负载增加数组类型/本地角色曜彩校验并抽出 `_lan_start_failed()`，联机浮层支持 Esc 关闭；`battle_skin` 对已显示的 SummaryView 立即套皮肤并校验节点有效性。验证：`ui_start`/`ui_smoke`/`ui_play`/`lan_state`/`ui_lan_anim`/`ui_stress`/`shot` 全绿；临时双进程选卡页开局探针 host（physics/网络渗透）与 client（math/重复试验）两端均进入 Battle、players=2，探针已删。
- **2026-12-01 视觉合并后复查与稳定性收口（无规则/数值/联机逻辑改动）**：确认核心/结算/AI/`lan_*`/`battle_ui.gd`/`start.tscn`/`start_ui.gd` 未在合并中修改；战斗场景 44 个 `%` 节点与功能节点 offset/size/text/visible/mouse_filter 与合并前一致；选卡状态机函数不变。修复/收口：选卡联机状态行 `_net_bar` 增加 `AUTOWRAP_WORD_SMART` + 最多 3 行（超出省略），右侧 `YcScroll` 330→300 预留 30px（1080p 实测 3 行状态 body_min=792 与内高 792 恰好不溢出）；开场 `_enter_loop` 先取回原片在途线程预取再清空（避免泄漏），并确认乒乓 0/161 是两端不是相邻帧，缓存继续用 `absi`（不采用环形距离，避免多留约 30% 帧）；开场切换起始页失败时恢复画面/按钮而不是黑屏；`opening.gd`/`bgm.gd` 离开场景树显式 stop 音轨；`battle_skin` 缓存 StyleBox 并对缺失节点降级；`ui_smoke` 增加 `_net_bar.autowrap_mode` 断言。验证：`ui_smoke`/`ui_start`/`ui_play`/`lan_state`/`ui_lan_anim`/`shot`/`ui_stress` 全绿（ui_stress 142 项 0 失败 0 泄漏），窗口模式开场 110→162 帧切换/点击切 Start、普通 `quit()` 无资源泄漏。`gameplus/` 已在合并验证后按用户要求删除（276 个源素材文件全部已复制到 `game/assets/`）。
- **2026-12-01 gameplus 视觉合并（无规则/数值/联机逻辑改动）**：按用户四项决定合入 `gameplus/` 的 Night-Lab 视觉——开场（110 帧原片 + 162 帧乒乓循环）→ 现有起始页（后续改为自动跳转/无按钮）；选卡页采用重设计视觉并**保留当时联机/单机逻辑**（当时曾用 `single_player` 隐藏联机按钮；后续已删除该标记）；战斗页采用全套视觉（`bg_lab_night` 背景、162 帧动态环境背景、暗角、深色玻璃信息条/按钮/弹窗、战斗 BGM），当前所有节点、布局、LAN 主机/客机/动画快照逻辑不变；起始页保持现有 3D 骰盘与入口。素材复制到 `game/assets/`（272 张 JPG + 3 个 WAV + 1 张 PNG，`--import` 276 步）；新增 `opening.gd`/`ambient_bg.gd`/`battle_skin.gd`/`bgm.gd` 与 `opening.tscn`；主场景改为 `opening.tscn`（历史：当时点击切 `start.tscn`；现自动跳转）；`select_ui` 在现有逻辑上增加角色卡/曜彩按钮/主次按钮的 Night-Lab 样式与 `%QuitBtn`/`%PickCount`；`ui_start` 改为从开场真实点击进入起始页再跑原有断言。无头模式跳过开场/环境/背景音乐的纹理与播放（避免 dummy 渲染/音频泄漏），窗口模式正常。验证：`ui_smoke`/`ui_start`/`ui_play`/`lan_state`/`ui_lan_anim`/`soak`/`fuzz`/`ui_stress` 全绿；shot 六图目检；真实双进程 ENet 一局 `host winner=0 round=11` / `client winner=1 round=11`（镜像、score [1,0]），另走新版选卡页→联机大厅→战斗一局 `host winner=0 round=6` / `client winner=1 round=6`；临时探针与额外截图已删。合并验证后已按用户要求删除 `gameplus/` 源目录；运行时只用 `game/`。
- **2026-12-01 联机模块复查与稳定性收口（无规则/数值改动；起始页 LAN 浮层后续已移到选卡页）**：主机侧 `_rpc_lobby_enter/_rpc_lobby_select/_rpc_battle_ready/_rpc_action/_rpc_rematch_request` 统一要求 `handshake_done`（大厅类还要求未开局），半开/异常连接不能推进选角或对局；客机 `_rpc_result` 优先采用主机 RESULT 的权威 `score`（旧包无 score 才按 winner 累加），会话比分不再可能因漏结果而长期偏移；客机开局快照只尝试恢复一次（同一 revision 不逐帧重校验），连续 3 份快照恢复失败会以“状态同步失败（快照无效）”明确收局；客机 RESULT 到达时同时结束当前人类阶段，避免异常 winner 下卡在 `_human_phase`；新回合快照会取消上一回合残留的“敌方选骰合计”计时。双进程真实 ENet（start→select→battle 全场景）跑两局含再来一局：逐快照 `meta/data` 哈希两轮 201/201、110/110 均无差异、客机 revision 连续无缺（163/145、63/103）、每局实际 3D 投骰次数 48/48、42/42 与 20/20、30/30 完全一致、视图置换后的 Battle 状态签名逐快照一致、主机返回选卡后客机战绩页保留且“再来一局”隐藏；另开两个真实窗口抓取投骰中/双方骰行/结算/战绩页截图核对，双方同桌骰面与镜像胜负一致。临时探针与截图已删除。主机侧投骰/曜彩/重投的动画快照已统一收敛为 `_lan_publish_anim()`（先隐藏对应骰行、带 anim meta 发布，消除 5 处重复构造）；重构后真实双进程战斗探针一局 `round=14`、动画 35/35、胜负镜像通过（探针已删）。
- **2026-12-01 开局双方投骰显示修复（无规则/数值改动；已被同日第三轮“各阶段投骰 + 空骰面”取代）**：首回合防守方原来要等自己阶段才 `roll_phase`，所以客机自己的骰面为空、主机敌方行也没有客机骰子；当时改为 PVE/LAN 在 `round_open()` 后预投双方骰子，各阶段仍播放一次投骰演出（幂等）。双进程分别强制主机先手/客机先手验证通过，完整自动对局 `HOST_PLAY winner=1 round=9` / `CLIENT_PLAY winner=0 round=9`。**该预投做法会让首回合防御方在投骰演出前提前露出结果（曾显示 1 点），2026-12-01 第三轮已改为各阶段投掷、未投骰显示占位 1（核心 value=0）。**
- **2026-11-30 客机重投/曜彩显示修复（无规则/数值改动）**：客机发出重投/曜彩后，`_run_lan_view()` 正 await `_human_phase()`，主机的动画快照只会排队而无法播放，骰行一直保持隐藏；现 `_human_phase()` 等待循环直接消费 `_lan_anim_queue`，先播完 3D 演出再恢复输入；动画 id 缺失时也会恢复骰行/输入。`ui_lan_anim` 增加对应断言；临时双进程真实对局强制客机重投验证 `saw=true ok=true row=true human=true dice=5`，探针已删除。
- **2026-11-30 单机入口收口（无规则/数值改动；历史口径）**：当时用 `GameStateData.single_player` 隐藏「局域网联机」按钮；2026-12-01 上半轮曾改为按钮/状态行始终显示，随后按用户要求改为**单机入口隐藏联机按钮/状态行、好友对决才显示联机设置**，`single_player` 仍保持删除。
- **2026-11-30 联机动画同步（无规则/数值改动）**：主机在 `roll_phase/roll_yaocai/do_reroll` 后先把新骰值与 `anim/anim_ids/anim_idx/anim_quick` 放进快照，再播放 3D 演出；客机 `_apply_net_snapshot()` 隐藏对应骰行、把动画排入 `_lan_anim_queue`，由 `_run_lan_view()` 串行播放同一批 `die.id` 的投骰/重投/曜彩动画；主机自己也会播放客机阶段的投骰动画，不再只看到静态点数。联机动画用 `DiceRoll.roll(..., sync=true)` 按稳定 id/点数/顺序生成同一段翻滚轨迹（仅演出，无随机种子通道；单机/起始页仍用 Crypto 随机翻滚）。客机动作等主机快照/ACK 后恢复输入；提交快照增加 `committer`，对手提交时两端都显示 0.9 秒“敌方选骰合计”。另加客机战斗场景就绪握手：客机 UI 完成后发 `BATTLE_READY`，主机收到才开始第一轮，避免客机场景未挂好时丢掉开场动画；客机收到 RESULT 时若仍有排队动画，先播完再收战绩面板（断线/异常仍立即停止）。临时双进程真实对局探针两端逐段核对 `round/phase/die ids` 一致（16/16、5/5 两局），验证后删除。
- **2026-11-30 代码优化与稳定性复查（无规则/数值改动）**：`Battle` 抽出 `_make_player_base()`，`restore_snapshot()` 不再为每份快照创建一批立即丢弃的 Die，并新增同玩家/跨玩家重复骰 id、重复选骰、选择对方骰的拒绝（`lan_state` 81 项）；`LanSession` 统一连接/握手看门狗（客机 20 秒未完成 HELLO_ACK、主机侧 15 秒未收到 HELLO），起始页删除本地计时器、选卡页也获得同样超时，沉默连接不再永久占住客机位；`start_ui` 修图例/提示文字拦截骰盘点击、12 个刻度共用网格/材质、失败处理去重；`battle_ui` 修客机先手时主机把本回合敌方骰标成“上回合”、`active<0` 时清理排队阶段、拒绝重复 die_ids、动作队列上限 64、断线后不再 round_close/等满演出；`select_ui` 在 START 切场景期间禁止“断开联机”。
- **2026-11-30 局域网复查修复（起始页之后，无规则/数值改动）**：修多个已复现问题——主机 `_run_lan_host()` 在 commit 阶段分出胜负时提前 break，导致 `battle.round` 不 +1、战绩“总回合数”少 1（首回合显示 0），现与 PVE 一致继续 `settle()/round_close()`，并补 `def_skipped/ended_early/settled_ko` 注记；每阶段前清 `big.text`，不再残留上一回合结算大字；客机 `_apply_net_snapshot()` 在 `meta.kind=start/round_open` 清 `_sel`，新回合不再保留上回合已选金框；`Battle.restore_snapshot()` 改两阶段校验，坏快照不再先改现有 Die 再失败（`lan_state` 增至 66 项，含“骰面合法但玩家/ctx/attacker/winner 非法不污染”断言）；去掉 `_on_confirm()` 已发布 commit 后 `_lan_host_phase()` 的重复快照。临时 LAN 主机探针验证两回合正常打完 + 第二回合 commit 分胜负：`round=3`、战绩“总回合数 2”、新回合大字已清（探针已删）；另修客机阶段横幅/结算大字缺失、未投掷骰误显示第 1 面数字、起始页 ENet 已连但 HELLO 未完成的 20 秒握手超时。
- **2026-11-30 起始界面（无规则/数值改动）**：新增主场景 `scenes/start.tscn` + `scripts/ui/start_ui.gd`；左侧 3D 骰盘复用 `DiceRoll`/`DieVisuals`，固定 **2 颗顶刊论文曜彩骰 + 2 颗普通六面 + 1 颗普通八面**，进入自动投一次、点击骰盘重投（`DiceRoll.roll` 新增可选 `spread`，起始页镜头/摆位放大，战斗默认 1.0 不受影响）；右侧「单机游戏」（→ 选卡）与「好友对决」（昵称/IP/作为主机/加入，连接成功保留 `LanSession` 切选卡，双方选角均合法即就绪、主机开始）；主机地址文案抽到 `scripts/ui/lan_ui.gd LanUi.host_addresses_text()` 共用；新增 `tests/ui_start.gd`（`UI START OK`）与双进程起始页握手/选角探针（已删）。`project.godot` 主场景改为 `start.tscn`。
- **2026-11-30 局域网 1v1（M1–M4，无规则/数值改动）**：新增 `scripts/net/lan_protocol.gd`、`lan_session.gd`；ENet 官方 `ENetMultiplayerPeer`，手动 IPv4/IPv6 + UDP 42420（`set_bind_ip("*")` 双栈）；选卡页 LAN 浮层、昵称/主机客机标识、双方选角同步、主机开始；主机跑 Battle/Crypto，客机只发意图并渲染快照；`Die.id` + `Battle.snapshot()/restore_snapshot()` + 客机视图置换；断线判负、60 秒真实时间超时（不受 `time_scale` 影响）、会话比分、双方确认再来一局。临时双进程探针已验证 IPv4/IPv6、断线/超时、20 局 loopback（比分一致），探针已删除；永久快照单测 `tests/lan_state.gd`（现 81 项）保留。自动发现/42421 按用户口径暂缓，仅手动 IP。
- **2026-11-30 联机复查修复**：新增客机意图 `action_ack`（提交等 ACK，拒绝恢复输入，不再卡到超时）；修正主机掉线判负方向（主机掉线=客机胜）、大厅客机断线清空状态/不记分/禁用开始；结果后断线禁用再来一局；选卡页加“断开联机”并修复已完成 session 无法重新开局；动作包大小/`die_ids` 类型/空选提交校验。`lan_state` 54 项；双进程 ACK+两局再来一局、主/客断线、IPv6、大厅断线均通过。
- **2026-11-30 联机生命周期修复（无规则/数值改动）**：`close_session()` 先立即从 `/root` 摘除再 `queue_free()`，同一帧重新建房仍是 `/root/LanSession`（修复新节点被改名 `@Node@2`、两端 RPC 节点路径失配）；连接失败/协议拒绝先清 `role/peer` 再通知 UI，并恢复选卡页单机开始按钮；联机终局「返回选卡」明确为结束本次会话（「再来一局」才保持连接），避免一方回选卡、另一方等待；战斗场景加载前已到达的 RESULT/断线在 UI 就绪后补放，LAN 判定改用 `start_payload` 而非 `game_active`，防止误开 PVE；旧快照的 `winner` 不再覆盖后到的超时/断线结果；左上角主机/客机标签固定 330px 三行（★=你），长昵称不压敌方信息条；主机浮层重开恢复地址提示；选卡页收到断线/结束信号后自动清掉已结束会话；大厅主机掉线只结束联机不判胜负；无客机时 `can_host_start()` 为假；重赛回选卡清空上一局选角并把 `finished` 暂置 false，必须收到双方新一局选角后才可开始，避免用旧 `client_sel` 开局；已完成但仍在线/重赛中的会话不再被“作为主机/加入主机”误关；60 秒无动作计时在合法曜彩/重投后重置，超时快照先发送再置 `force_end`；`lan_state` 增至 54 项。
- **2026-11-30 IPv6 联机收口（无规则/数值改动）**：`LanProtocol` 支持 `[::1]` 方括号输入；实测 Godot/ENet 对 `::1%1` 这类作用域字面量不能建连，因此明确拒绝 `%zone`，避免 UI 宣称不可用格式；主机地址提示去重、过滤 `127.*`/`169.254.*`，全局 IPv6 与链路本地分开，地址区改为 220px 滚动（多网卡时面板 1016px→约 567px，不再超出 1080p）；链路本地单列并提示优先用全局 IPv6；动作包发送前做 64 KiB 预检；断线判负后统一关闭 ENet，不保留监听/不接受新客机；客机收到版本/开局数据非法的 `START` 会清空半开会话，选卡页建房/加入失败会摘除空会话节点并清空地址提示。IPv6 `::1` 双进程握手/START/断线判胜通过；`lan_state` 54 项；PVE 链全绿。
- **2026-11-30 联机细节复查（无规则/数值改动）**：协议升 **v2**，客机动作包带 `round`，主机按当前 `round/phase` 拒绝迟到意图；修复动作队列竞态——原实现先广播“轮到你”快照、再在 `_lan_wait_remote()` 清空队列，快速回包可能被吞掉导致 60 秒超时，现改为阶段开始前清空；`_reset_peer_after_failure()`/`close_session()` 先置 `_ended` 再关 peer，避免关闭过程中重入断线判负；选卡页 `_ready` 补查已结束/空 `role` 会话，START 场景加载失败会结束会话；客户端各 RPC 增加结束态守卫，晚到快照不再覆盖终局，终局后断线保留正常战绩文案；移除未使用且未校验发送者的 BYE RPC（防止绕过断线判负）；`%zone` 输入给出明确提示。双进程 v2 握手/大厅/START/动作 ACK/再来一局通过；`lan_state` 54 项；PVE 链全绿。
- **2026-11-28 测试代码瘦身（无规则/数值改动）**：`ui_play`/`ui_stress`/`shot` 共用 `tests/ui_driver.gd` 假人操作；`soak`/`fuzz_actions` 共用 `tests/test_lcg.gd`；删除无断言的临时 `tests/debug1.gd`。`ui_play` 加 `time_scale=10`（约 97s → 5–10s）；`ui_stress` 默认改为 10 局 + 50 次往返、`time_scale=60`（约 35s），保留 `--games=30 --cycles=100` 深度压力入口。默认链与深度 30/100 均 0 失败，shot 六图目检正常。
- **2026-11-28 第七轮复查（交互修正 + 数据健壮性）**：独立只读审计核心/UI/测试，未发现当前数据可复现的核心玩法 bug；修 2 个交互问题——使用曜彩后不再清空已选骰（`_need` 不因追加曜彩骰变化，命定面仍由 `refresh()` 自动补入），效果显示在确认/重投/使用曜彩/打开曜彩弹窗/进入战绩页时自动关闭（`_close_glossary()`，修终局面板盖住战绩页）。补回 `GameData.KEYWORDS["力量"]` 漏掉的地球 attack_after 时序末句（照录 DESIGN §3，`ui_smoke` 断言）。数据健壮性：`_make_player`/`pool_count`/`select_ui._pool_text` 对 pool 缺键/未知键兜底；`_enforce_mingding` 只牺牲非命定骰；`yaocai_reason` 的 round_le 补 phase 检查；`commit_selection` 的 sum_ge 效果后重算 atk_value。无规则/数值改动。
- **2026-11-27 第六轮复查与微优化**：全量复查核心/UI/测试未发现新的可复现 bug；修状态栏力量标注只看第一层——地球永久力量与理实积淀「下回合」临时力量混合时会漏标，现改为任一层为本回合临时层即标注，`ui_smoke` 加混合层断言；`refresh()` 每帧只计算一次 `_hint_passives()`，经 `_sync_dice_row(..., hint_pas)` 传给逐骰金色判定复用（`_die_lit_fx` 保留自取默认）；`DieView.set_selected()` 去掉与材质切换重复的 `arm_render()`（选中仍由 `_apply_material()` 补一帧）。无规则/数值改动。
- **2026-11-27 第五轮冗余合并 + 官方滚动替换**：金色常量收敛到 `GlossaryPanel.GOLD`（`kw_bbcode()` 默认色与 `battle_ui.HINT_FX_LIT` 共用）；`ui_smoke._fake_player()` 合并 7 段假玩家构造；`shot._fast_forward()` 合并两段快进等待。经用户批准，效果显示 `_scroll_to()` 改用官方 `ScrollContainer.ensure_control_visible()`（去掉手写 `scroll_vertical`，底部行贴底完整显示），`ui_smoke` 增断言末行完全可见；`Geometry3D.compute_convex_mesh_points()` 只返回凸包顶点、不用于 d12 刻字分面。无规则/数值改动。
- **2026-11-27 第四轮复查收口**：核心结算/AI/数据层与近期 UI 改动复查，未发现新的可复现 bug；信息条布局判据常量化 `INFO_LAYOUT_MIN_W`（原魔法数 100），`_fx_ctx()` 注释更新，`ui_smoke` 假玩家断言块恢复真实 `_phase/_need/_sel`（不再用空选污染后续断言）；验证链全绿。无规则/数值改动。
- **2026-11-27 开局黑块修复**：第一回合投骰期间屏幕中部的大黑块不是 `RollView`，而是敌方信息条首帧被撑高到 845px——`_round_ui()` 首次 `refresh()` 早于布局，`EnemyPassive`/`EnemyStatus`（`RichTextLabel.fit_content`）在宽度未定时把最小高度算成上千像素，`_sync_enemy_row()` 据此定高。现先判 `enemy_passive.size.x >= 100`（布局完成）才按内容收紧，否则用 `ENEMY_BAR_EMPTY_MIN`；布局后的 refresh 再收紧。无规则/数值改动。
- **2026-11-27 提示逻辑去重**：`_sel_ready()`（就绪判断唯一实现，`_die_lit_fx` 不再隐式读全局 `_sel`）、`_hint_passives()`（阶段被动 → 白名单 → 效果词三重过滤唯一，浅色/金色共用）、`_yaocai_face_fx()`（曜彩面效果取表唯一）、`_fx_hint_ok()`（不屈一次性过滤）；`_die_fx_hints()` 预计算提示被动并复用求值 ctx；`_fx_hint_item()` 形参改名 `lit`。无行为/规则/数值改动。
- **2026-11-27 骰下提示两态**：取消骰子面数标注（六面/四面等不再显示在骰下，仅保留在悬停 tooltip）；普通骰只列「可能效果」，未选中为浅灰蓝（`HINT_FX_DIM`），**确定会生效**时转金色（`HINT_FX_LIT`）——对子类（`has_pair`/`pairs_ge`）选中对子即金且只金凑对的骰，`all_even`/`all_same`/`all_eq_value` 须选满 `_need` 才金。逐骰归属由 `_die_lit_fx()` 判定；`_active_fx()` 只供预期效果行（含连击×N）。按用户逐角色验收：网安 `sum_ge`、工程 `round_end`、地球 50% 力量不逐骰标注（地球只标全 6 的力量×100%+治愈），生命 `unyielding_once` 用后不显示。`GlossaryPanel.kw_bbcode()` 支持颜色参数（默认金色）。无规则/数值改动。
- **2026-11-27 选中骰高光**：`DieVisuals.selected_material_for()` 为基础材质按骰型+基色单独缓存选中变体（`roughness 0.65→0.50`、`metallic_specular 0.2→0.40`、自发光 `+0.05`）；`DieView._apply_material()` 选中/取消时只切换 `material_override` 并补一帧渲染，不重建网格、不动金边/命定壳层；未选中骰与投骰演出不受影响，骰体仍完全不透明。无规则/数值改动。
- **2026-11-27 第三轮：全量代码审查与优化**：修受伤被动瞬伤漏记战绩（`_eval_on_damaged` 统一走 `apply_fx`）、骇入跨回合残留（`round_open` 重置 `hack_pending`）、投骰计时器生命周期（`dice_roll` 帧驱动 + `_animate_roll` 守卫）；统一 `FX_NAMES`/`_damage_after_defense()`/`_selection_ready()`/`_enemy_selected()`，复用 `_face_basis()` 并删除 `display_label_basis()`；keywords 增至 1207。同日收尾：曜彩可用性收敛为 `yaocai_reason()` 单一来源（`yaocai_usable()` 只判空），`Die.roll()`/`is_mingding()`/commit 面号守卫改取曜彩面表长度。无规则/数值改动。
- **2026-11-27 第二轮：静姿倾角 + 中心选骰合计**：`DieVisuals._display_tilt_for()` 按骰型选倾角（d4 -28°、d6 -14°、d8 -8°、d12 -18°），d8 结果面已接近正视玩家；`battle.tscn` 新增页面中心 `SelSum` 蓝圈，`battle_ui._update_sel_sum()` 玩家阶段实时显示 `Battle.dice_sum(_sel)`、敌方提交选骰后显示其合计 0.9s，投骰/重投/结算期间隐藏。无规则/数值改动。
- **2026-11-27 骰顶裁切修复 + 八面骰配色**：静态 3D 骰按投影包围盒（含 1.10 选中壳）居中，并按骰型自动放大正交 `size`（基础 2.0，d8 约 2.5、`FIT_MARGIN=0.94`），修 d4/d8/d12 顶尖/边角被 SubViewport 裁切；八面骰主色改为 `#FDB26B`。无规则/数值改动。
- **2026-11-26 代码整理轮**：抽出 `ButtonStyles`（选卡/战斗共用按钮样式）、`DieVisuals.make_die_instance()`（骰体+逐面刻字共用）、`battle_ui._obtain_view()/_prune_views()`（双方骰行池化共用）、`_phase_passives()`（阶段被动过滤共用）；`select_ui`/`battle_ui`/`die_view`/`dice_roll` 接入。无规则/数值改动。
- **2026-11-26 3D 骰外观**：数字贴面（法线外 0.0015、单面/深度测试）、骰体全不透明、d6/曜彩官方 `BoxMesh`、d4/d8/d12 精确正多面体、`CULL_FRONT` 不透明反壳描边、d4 刻字扶正。
- **2026-11-26 同日第二轮/第四轮/第五轮**：选骰静态视图按参考截图改为「结果面正对玩家 + 绕屏幕水平轴 18° 上仰（d4/d8 三角面 28°）」露出底面/侧面，使用正交镜头（size 2.0）；d4/d8 三角面额外转到顶点朝上；同时降低材质高光（roughness 0.65、metallic 0、metallic_specular 0.2）。第五轮按用户反馈：选中金边壳层 1.06→1.10 加粗；DiceTip 上提 16px；敌方骰块移出敌方信息条，放到框外名字正下方（Grid 5 列、第 6 颗换行、来源标题+总计一行、与玩家骰共用同一 `display_rotation`/镜头/灯光/材质）。倾角已于 2026-11-27 第二轮按骰型拆为 d4 -28°、d6 -14°、d8 -8°、d12 -18°。
- **2026-11-25 稳定性两轮**：`soak`/`fuzz_actions`/`ui_stress` 落地；Battle 入口/索引/归属/幂等守卫、`battle_ui` 异步生命周期、`GameStateData.sanitize`、`select_ui` 防重入、`dice_roll` 重入令牌。
- **2026-11-17 界面打磨三轮**：选卡选中态与 1280px 居中、战绩面板自适应+三列表格、曜彩弹窗遮罩、主操作按钮金色启用态、选满提示、日志前缀、Esc 关闭、信息栏内边距、按钮列 260px、长被动边界。
- 更早历史见 `DESIGN.md` §10。

**验证基线（2026-12-01 拖拽选骰 + 未投掷占位 1 + 效率收口）**：keywords `pass=1207 fail=0`；sim 12 行；ui_play `UI PLAY DONE`（winner/round 随 Crypto 变化）；ui_smoke `UI SMOKE OK`（首回合防御方占位 1/曜彩占位与投出恢复/单中心蓝红切换/敌方合计在骰下/我方右下所选块含 6 颗换行/拖拽选择与反向取消/两态隐藏/实时预览/单机选卡隐藏联机入口/BackBtn=返回/11 枚曜彩全可见）；ui_start `UI START OK rolls=2`；lan_state `LAN_STATE OK checks=100 fails=0`（选骰预览过滤）；ui_lan_anim `UI LAN ANIM OK`（含预览入口过滤/客机视图拖拽）；ui_stress 默认 10 局 + 50 次往返 142 项 0 失败 0 泄漏（约 35s）；shot 七图更新（新增 `shot_own_selected.png`；占位 1 由 ui_smoke 断言，截图先手随机）。窗口模式临时探针用真实鼠标事件验证拖拽选择/取消/原地点击均通过（探针已删）；双进程临时探针：完整 LAN 一局 host `winner=0 round=17` / client `winner=1 round=17`（客机 drag_used=true，镜像），探针已删。随机测试检查项数逐次小幅波动属正常（Crypto 无种子）；本轮复跑 soak 2000 局 0 失败（69102 项检查）、fuzz valid 20001 步 0 失败（482430 项）、fuzz invalid 3000 步 0 失败（3008 项）。无规则/数值/服务端/git 改动。

**已裁决口径**：等级上限=普通骰数；受伤被动仅防御正式结算逐次且 KO 后不触发；跃升先于骇入；KO 后所有效果停止；地球攻击后不参与本次伤害；命定可重投/不可取消/重投必带；多来源连击叠加；升级不重投（只改骰型、保留点数）。

**暂缓/缺口**：多来源跃升/骇入（用户 2026-11-11 指示放一放）；`poison`/`round_start`/`toughness` 无授予/未实现；自动发现/42421 暂缓（仅手动 IP）；LAN v1 仅局域网信任模型（无账号/PIN），不做观战/重连/跨会话持久化；P3 AI 强化开工前必须先提醒用户；P4 美术已合入 Night-Lab 视觉（开场/选卡/战斗皮肤/BGM），待用户验收；`gameplus/` 源目录已删除，唯一运行时素材在 `game/assets/`。用户实玩验收新骰角度/敌方骰块/选中金边/骰顶裁切修复/八面骰配色/静姿倾角/中心当前方骰子点数与左上/右下所选骰块/开场动画/选卡重设计/战斗背景与 BGM/局域网双窗与两台机/整体手感仍待反馈。
