# CrossDX

> 可联网的 Simai 谱面播放器，参考 maimaiDX 的网络逻辑实现在线数据保存。

## 项目简介

CrossDX 的目标是做一个**能播放 Simai 谱面、并通过网络保存用户数据**的播放器。
本地谱面播放只是起点；账号、成绩、收藏、设置、谱面进度等数据都会放在服务端，
让不同设备之间可以同步。整体交互与数据模型会参考 maimaiDX 的网络逻辑，
但这是一个独立实现，与 maimaiDX / Sega 无任何关联。

## 核心目标

- **谱面播放**：解析 Simai 谱面，提供可玩的谱面播放与判定体验。
- **联网存档**：成绩、游玩记录、收藏、个人设置等数据云端保存，多设备同步。
- **参考 maimaiDX 网络逻辑**：借鉴其账号、曲目/难度、成绩上传与排名等数据组织方式，使用自研服务端实现。
- **可扩展的谱面库**：支持导入、检索和管理 Simai 谱面，为后续社区化功能留出空间。

## 功能规划

| 模块 | 状态 | 说明 |
| --- | --- | --- |
| Simai 谱面解析 | 原型完成 | 支持元数据、BPM、1-9 按键、和弦与长按子集 |
| 谱面播放器 | 原型完成 | 9 轨音符渲染、音频时钟判定、分数/连击/判定反馈 |
| 账号与用户数据 | 规划中 | 登录、个人资料、设置同步 |
| 成绩与记录 | 本地版完成 | 结算页、Best 分数本地存档，后续接服务端上传 |
| 谱面库与检索 | 本地版完成 | 曲库索引、谱面选择、Best 展示，后续接服务端检索 |
| 排行与统计 | 规划中 | 参考 maimaiDX 的成绩排名逻辑 |

## 架构方向

客户端已选定 **Godot 4.7.2 + GDScript**，目标平台 Android 10+。服务端技术栈待定，整体按以下分层设计：

```
客户端（谱面播放 / UI）
    │  HTTPS API
服务端（账号 / 成绩 / 谱面库 / 存档）
    │
数据库（用户、曲目、成绩、谱面元数据）
```

设计原则：

- 客户端只负责渲染与交互，权威数据以服务端为准。
- 谱面文件与用户数据分离存储，便于后续 CDN 或对象存储接入。
- 成绩上传接口要做幂等处理，避免重复提交造成数据重复。

### 网络模型参考（来自既有 maimai 项目）

浏览 `F:/maimai` 的网络部分后，CrossDX 先按以下思路预留数据结构：

- 传输层参考：`HTTP POST + JSON`、`Bearer token`、每个接口一个独立请求对象、失败自动重试。
- 用户聚合参考：`UserAll`
- 单曲成绩参考：`UserMusicDetail`
- 单次游玩参考：`UserPlaylog`（判定计数、fast/late、rating 变化）
- 设置参考：`UserOption`
- 收藏参考：`UserFavorite`

当前 `GameState` 已用本地 JSON 实现同等语义：`settings`、`progress.records`、`last_result`，后续可直接映射到服务端接口。

### 多人模式

局域网房间最多 4 人，核心状态在 `scripts/core/room_state.gd`，选曲策略在 `scripts/core/selection/`。

| 模式 | 规则 |
| --- | --- |
| `host_pick` 房主选曲 | 房主选 1 首，所有人打同一谱面 |
| `national_battle` 全国对战 | 每人提交 1 首，按实际人数逐首进行；4 人 = 4 首；每首按名次给分，累计排名 |
| `party_random` 世界计划多人 | 每人提交 1 首候选，服务器随机抽 1 首；所有人同谱面；合作总分 + MVP |

当前难度策略为“所有人同谱面”，多难度谱面接入后再开放各自选难度。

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

## 自动化构建（GitHub Actions）

工作流在 `.github/workflows/android.yml`，使用 `barichello/godot-ci:4.7` 镜像。

- 推送到 `main`、PR 或手动触发：运行项目校验与 Simai 解析器测试，然后导出 debug APK（`com.storageting.crossdx.debug`），作为 Artifact 上传。
- 推送 `v*` 标签：额外导出签名 release APK（`com.storageting.crossdx`），并创建 GitHub Release。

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

导出预设在 `export_presets.cfg`，已开启 `INTERNET` 权限、传感器方向、arm64-v8a 架构，包名前缀为 `com.storageting.crossdx`。

Android 导出要求 `project.godot` 中启用 `textures/vram_compression/import_etc2_astc=true`，否则 Godot 4.7 会报“ETC2/ASTC texture compression is required”。

## 路线图

1. [x] 确定客户端技术栈与项目目录结构
2. [x] 实现 Simai 谱面解析与基础播放器（第一版可玩原型）
3. [x] 完善判定统计、结算页、曲库与设置 UI
4. [x] 配置 GitHub Actions 自动导出 Android APK
5. [ ] 搭建服务端与用户数据模型
6. [ ] 接入成绩上传与云端存档
7. [ ] 谱面库、收藏与排行榜

## 声明

本项目为技术实践与 fan-made 项目，使用 Simai 谱面格式，与 Sega / maimaiDX 官方没有任何隶属或授权关系。
