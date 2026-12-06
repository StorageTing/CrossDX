# CrossDX

> 本地 + 局域网的 Simai 谱面播放器，内置服务器、4 人 LAN 联机与谱面交换，不依赖公开服务器。

## 项目简介

CrossDX 是一个**本地优先**的 Simai 谱面播放器，不部署公开服务器。
单人模式下客户端和服务端逻辑仍然分离，服务端以“内置服务器”形式运行在同一个进程里；
局域网内最多 4 个实例可以发现彼此、加入房间、一起选曲和游玩，并互相交换缺失的谱面。
成绩、设置与谱面索引保存在本机，房间内数据由房主的内置服务器临时管理。
整体字段设计参考 maimaiDX 的网络逻辑，但这是独立实现，与 maimaiDX / Sega 无任何关联。

## 核心目标

- **谱面播放**：解析 Simai 谱面，提供可玩的谱面播放与判定体验。
- **内置服务器**：单人也走客户端/服务端分离，服务端在进程内运行；LAN 时切换为网络传输。
- **4 人局域网联机**：UDP 广播发现房间，房主内置服务器管理房间、选曲与结算。
- **谱面交换**：按 hash 识别谱面变体，缺少谱面时从持有者获取并校验。
- **本地存档**：成绩、设置和 Rating 保存在本机；成绩按难度变体 hash 记录。

## 功能规划

| 模块 | 状态 | 说明 |
| --- | --- | --- |
| Simai 谱面解析 | 原型完成 | 支持元数据、BPM、1-9 按键、和弦与长按子集 |
| 谱面播放器 | 原型完成 | 9 轨音符渲染、音频时钟判定、分数/连击/判定反馈 |
| 本地玩家资料 | 规划中 | 本机昵称、头像、设置，不做在线账号 |
| 成绩与记录 | 本地完成 | 结算页、Best 分数与 Rating 按 hash 存档 |
| 谱面库与检索 | 本地完成 | 启动扫描、hash 变体、曲库选择与 Best 展示 |
| 房间排行与统计 | 原型完成 | 全国对战累计分、世界计划总分与 MVP |
| 公开在线服务 | 不在范围 | 不部署公开服务器，局域网房间由房主内置服务器临时管理 |

## 架构方向

客户端选定 **Godot 4.7.2 + GDScript**，目标平台 Android 10+。服务端不是一个公开部署的站点，而是随客户端一起运行的内置服务器：

```
UI / 客户端
    │  Loopback（单人）或 ENet（LAN）
内置服务器 ServerHost
    ├─ RoomState / 选曲策略
    ├─ GameSession（判定/计分）
    ├─ ChartRepo（谱面库/交换）
    └─ LocalStore（本机存档）
```

设计原则：

- 单人走 Loopback，LAN 走 ENet；服务器逻辑只有一套。
- 客户端负责渲染与输入，权威房间状态由房主的内置服务器管理。
- 本机数据用 JSON 存在 `user://`，房间数据随房间生命周期存在内存中。
- 谱面以 hash 变体为身份，成绩和 Rating 不与标题绑定。

### 网络模型参考（来自既有 maimai 项目）

浏览 `F:/maimai` 的网络部分后，CrossDX 只借鉴其**字段组织方式**，不采用其传输层或公开服务模型：

- 字段参考：聚合根、单曲成绩、单次游玩、设置、收藏等结构。
- 用户聚合参考：`UserAll`
- 单曲成绩参考：`UserMusicDetail`
- 单次游玩参考：`UserPlaylog`（判定计数、fast/late、rating 变化）
- 设置参考：`UserOption`
- 收藏参考：`UserFavorite`

当前 `GameState` 已用本地 JSON 实现同等语义：`settings`、`progress.records`、`last_result`，这些结构可直接复用到内置服务器的房间与存档逻辑。

### 多人模式

局域网房间最多 4 人，核心状态在 `scripts/core/room_state.gd`，选曲策略在 `scripts/core/selection/`。

| 模式 | 规则 |
| --- | --- |
| `host_pick` 房主选曲 | 房主选 1 首，所有人打同一谱面 |
| `national_battle` 全国对战 | 每人提交 1 首，按实际人数逐首进行；4 人 = 4 首；按 Achievement% 累计排名 |
| `party_random` 世界计划多人 | 每人提交 1 首候选，服务器随机抽 1 首；所有人同谱面；合作总分 + MVP |

当前难度策略为“所有人同谱面”，UI 已显示 EASY/BASIC/ADVANCED/EXPERT/MASTER/Re:MASTER 列表，当前谱面由 `difficulty` 字段标记。

### UI 草图落地（按纸稿）

- `SongSelect`：曲绘占位 + 曲目列表 + 详情/难度面板，选中后点「开始」
- `Main`：横屏左侧常驻 sub-monitor（Achievement、判定计数、Combo、Rating），游玩区在右侧；长按按钮展开详细面板
- `Result`：Achievement、Rank、Max Combo、判定计数、玩家排名；判定矩阵/DX 分数暂为占位
- `Loading`：左侧「接下来」曲目列表 + 右侧 Loading 与下一曲信息
- `MultiplayerRoom`：模式选择、4 人列表、房主/踢出/转让占位、谱面交换、局域网主机发现

视觉风格参考 MajdataPlay / AstroDX 的街机式界面语言：深色底、细边框、低圆角、难度色条、紧凑信息层级，避免大块半透明圆角面板。统一样式在 `scripts/ui_theme.gd`。

中二对战的准备/曲间结算/最终结算界面尚未单独实现，当前全国对战计分已改为按 Achievement% 累计。

### 局域网发现

`LanService` 是常驻 autoload，启动后持续通过 UDP 广播房间信息，同时监听其他 CrossDX 实例：

- 广播端口：`45890`
- 游戏端口：`45891`
- 广播间隔：2 秒
- 载荷包含：`instance_id`、`room_id`、`room_name`、`host_name`、`mode`、`state`、`players/max_players`、`port`、`chart_count`

广播是“持续开放”的：即使当前没有房间，也会以 `state=idle` 广播；进入房间后更新为 `lobby` / `playing`。其他实例通过 `room_found` 信号收到房间。后续可加手动 IP 作为广播被路由器拦截时的兜底。

### 谱面 Hash 与 Rating

启动时 `ChartScanner` 会扫描内置索引与 `user://charts`，支持 `.smai` 和 `.txt` 两种 Simai 谱面文件：

- `chart_hash`：谱面文件 SHA-256，用于完整性校验
- `audio_hash`：音频文件 SHA-256，用于谱面交换时校验音频
- `hash`：`SHA-256(chart_hash + "|" + difficulty)`，是难度变体的身份
- 成绩与单曲 Rating 按 `hash` 存储，因此同一乐曲同名但不同 hash 的谱面不会混成绩
- 同一标题 + 同一难度下的多个 hash 会保留为多个变体，UI 可显示变体数量

无头测试：

```bash
godot --headless --path . --script res://tools/test_room_modes.gd
godot --headless --path . --script res://tools/test_chart_library.gd
```

## 快速开始（客户端原型）

需要 Godot 4.7.2 或以上版本。

```bash
# 用 Godot 打开项目目录 F:/CrossDX，按 F5 运行
# 或命令行无头校验：
godot --headless --path . --quit-after 60
```

场景流程：

```
SongSelect（曲库 / 设置）
    -> Main（游玩）
    -> Result（结算）
    -> SongSelect
```

操作：

- 在曲库点击谱面卡片进入游玩场景，点击「开始游玩」或按数字键 1-9 开始。
- 音符落到判定线时按对应数字键；触屏则点击底部对应轨道。
- 竖屏：上方显示 sub-monitor（标题/分数/连击/判定），下方为游玩区。
- 横屏：sub-monitor 默认隐藏，长按左上角「长按显示信息」临时查看。
- 按 `R` 重新开始，点击「返回曲库」可退出当前谱面。
- 曲库「设置」可调整音符速度、判定偏移、音乐音量，保存在 `user://crossdx_settings.json`。
- 最佳成绩保存在 `user://crossdx_progress.json`。

示例谱面在 `resources/charts/demo.smai`，示例音频在 `resources/audio/demo.wav`。
音频由 `tools/generate_demo_audio.py` 生成（120 BPM，30 秒节拍）。

### 谱面格式（当前支持子集）

```
&title=Demo Beat
&artist=CrossDX
&bpm=120
1,,2,3/7,5h,
```

- `&title=` / `&artist=` / `&bpm=`：元数据
- 每个逗号分隔一个节拍；空段表示休止
- `1`-`9`：对应轨道的点击音符
- `1/5`：同一节拍的和弦
- `5h` / `5h2`：长按，后缀数字为拍数

## 文件存储与屏幕方向

`StorageService` 管理两套目录，结构保持一致：

| 模式 | 根目录 | 数据文件 | 谱面 |
| --- | --- | --- | --- |
| 已授予文件权限 | `/storage/emulated/0/Documents/CrossDX` | `Files/` | `Charts/` |
| 未授予文件权限 | `user://CrossDX` | `Files/` | `Charts/` |

设置页提供「请求文件权限」与「使用外部文档目录」开关。从未授权切换到外部目录时，如果私有目录已有数据，会弹出“是否迁移到外部目录以便管理”；确认后整目录复制，取消则保持私有目录。

游戏**强制横屏**（`window/handheld/orientation=0`）。游玩区按纸稿做成中央圆角胶囊区域，左侧为常驻 sub-monitor，输入与判定线都限定在该圆角区域内。

## 自动化构建（GitHub Actions）

工作流在 `.github/workflows/android.yml`，使用 `barichello/godot-ci:4.7` 镜像。

- 推送到 `main`、PR 或手动触发：运行项目校验与 Simai 解析器测试，然后导出 debug APK（`com.storageting.crossdx.debug`），作为 Artifact 上传。
- 推送 `v*` 标签：额外导出签名 release APK（`com.storageting.crossdx`），并创建 GitHub Release。
- `.github/workflows/nightly.yml`：每天 02:00（Asia/Shanghai）自动构建 debug APK，创建 `nightly-YYYYMMDD` prerelease。Release 说明会写入距上次 Nightly 的提交数、上次标签/日期、compare 链接和提交历史；也支持手动触发。

发布签名需要在仓库 Secrets 中配置：

| Secret | 说明 |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | release keystore 的 Base64 内容 |
| `ANDROID_KEYSTORE_ALIAS` | keystore alias |
| `ANDROID_KEYSTORE_PASSWORD` | keystore 密码 |

生成 Base64：

```bash
base64 release.keystore -w 0
```

导出预设在 `export_presets.cfg`，已开启 `INTERNET`、外部存储读写/管理权限、强制横屏、arm64-v8a 架构，包名前缀为 `com.storageting.crossdx`。

Android 导出要求 `project.godot` 中启用 `textures/vram_compression/import_etc2_astc=true`，否则 Godot 4.7 会报“ETC2/ASTC texture compression is required”。

## 路线图

1. [x] 确定客户端技术栈与项目目录结构
2. [x] 实现 Simai 谱面解析与基础播放器（第一版可玩原型）
3. [x] 完善判定统计、结算页、曲库与设置 UI
4. [x] 配置 GitHub Actions 自动导出 Android APK
5. [ ] 抽取 GameSession 与 LoopbackTransport，单人走内置服务器
6. [ ] 接入 ENet 房间、UDP 发现 UI 与谱面交换
7. [ ] 完善本地收藏、房间排行与 Rating 公式

## 声明

本项目为技术实践与 fan-made 项目，使用 Simai 谱面格式，与 Sega / maimaiDX 官方没有任何隶属或授权关系。
