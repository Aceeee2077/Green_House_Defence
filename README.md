# 温室防线 · Greenhouse Defense

**一款完全原创美术的离线单机塔防游戏，使用 Godot 4.5 构建。**

An offline tower-defense game with an entirely hand-built, procedurally generated art pipeline. Plant botanical guardians, collect dew and pulse energy, fuse new species, and hold five lanes against the copper-and-iron legion.

[![License: MIT](https://img.shields.io/badge/License-MIT-7ac47a.svg)](LICENSE)
[![Version](https://img.shields.io/badge/version-1.2.0-e0a458.svg)](#)
[![Godot 4.5](https://img.shields.io/badge/Godot-4.5.2-478cbf.svg)](https://godotengine.org/)
[![Platform](https://img.shields.io/badge/Platform-Windows%20x64-4f7cac.svg)](#启动)
[![Language](https://img.shields.io/badge/UI-%E4%B8%AD%E6%96%87-e0a458.svg)](#内容)

![主菜单](docs/screenshots/01-title.png)

## 简介

《温室防线》是一款中文离线塔防游戏。玩家在五条防线上部署植物、收集光露和脉能，并用融合种子对抗遗迹里的铜铁军团。

- **零外部素材**：20 种基础植物、9 种融合植物、17 种敌人、四套地形瓦片、三首循环配乐与 13 个音效，全部由仓库内的 Python 脚本程序化绘制 / 合成，矢量源与生成器一并开源。
- **完整战役**：4 个世界、20 关，含教学、隐匿敌人、迷雾、固定阻塞地形、换位铁轨、脉冲机关和两位收官 Boss。
- **根系网络**：相邻植物自动连结。每多一株相邻植物，攻击 +8%；两株起缓慢自愈；三株以上构成根网，每 12 秒产出 1 点脉能。连株方式比分散摆塔更划算。
- **融合系统**：用两株已解锁母株登记新种子，融合植物拥有组合技能。
- **脉能技**：29 株植物各自拥有主动技能。
- **离线可玩**：场景、音频与数据全部嵌入 EXE，无需安装 Godot 或 Python。

## 启动

- **玩家** · 解压 `build/GreenhouseDefense-Windows-x64.zip` 后双击 `GreenhouseDefense.exe`。支持 Windows 10/11 x64。
- **开发** · 使用官方 [Godot 4.5.2 标准版](https://godotengine.org/download/archive/4.5.2-stable/) 导入 `project.godot`，等待资源导入后按 **F5**。
- **存档** · 关卡印记、解锁进度、融合配方与设置写入 `user://campaign.cfg`。默认 Windows 目录为 `%APPDATA%\Godot\app_userdata\温室防线\`。初次启动会读取并迁移旧版《苔光防线》的存档。

## 开始防守

| 操作 | 输入 |
|---|---|
| 选卡、种植和收集光露或脉能 | 鼠标左键，成功种植后重新选卡 |
| 选择已装备的种子 | 数字键 `1`～`8` |
| 脉能技 / 铲除 | `E` 或 `F`，再左键点击植物 |
| 取消道具或卡片 | 鼠标右键 |
| 切换 1× / 2× / 3× | 空格 |
| 暂停、继续或返回 | `Esc` |
| 界面焦点和确认 | `Tab` / `Shift+Tab`，`Enter` |

早期可以先种暖囊蕨，让弦铃草覆盖右侧有来袭提示的路线。每行的应急推车可以挡住一次突破，保留更多推车可获得更高的温室印记。点击插画按钮或按快捷键可选铲子和脉能，所选工具会在战场跟随指针。从主菜单或地图进入融合工坊，用已解锁的母株登记新种子。登记后可在符合解锁条件的关卡备战栏装备。

## 内容

- 4 个世界、20 关战役，含教学、隐匿敌人、雾、固定阻塞地形、换位铁轨、脉冲机关和两位收官 Boss。
- 每张战场由地面瓦片、独立布景和机关组成。种植与敌人行走共享地面坐标，地块提示在选中卡片或工具时出现。
- 20 种基础植物、9 种融合植物、17 种敌人。29 株植物有各自的脉能技。攻击包含单发、连射、穿透、溅射、近战、毒雾、根甲增幅与范围爆破。
- 无尽试炼（40 波）、每日挑战（固定 20 波）、三档难度与 12 项成就，进度与累计统计写入存档。
- 中文主菜单、地图、关卡、备战、战斗、暂停、结算、档案、融合工坊与设置。1920×1080 参考画布，默认 1280×720 窗口，支持全屏和 16:9 缩放。
- 三首原创循环配乐和 13 个合成音效，支持分别调节音乐与音效。
- 设置中可减少界面动效、调整难度、开关自动收集与高对比度；战斗中可切换 1×/2×/3× 速度。原画、工具、掉落物配色及主要交互状态见 [UI 设计](docs/UI-DESIGN.md)。
- 原创美术制作方式、生成提示词及引擎授权见 [原始素材与授权](docs/ORIGINALITY.md)，完整玩法与布阵思路见 [玩法说明](docs/GAMEPLAY.md) 与 [平衡说明](docs/BALANCE.md)。

| 战斗 | 备战与地图 |
|---|---|
| ![战斗](docs/screenshots/03-fight.png) | ![地图](docs/screenshots/09-yard.png) |

## 工程

| 路径 | 职责 |
|---|---|
| `main.tscn`、`scripts/game_manager.gd` | 页面流转、备战、实时输入与结算 |
| `scripts/level_manager.gd`、`data/campaign.json` | 世界、战役与波次加载 |
| `scripts/battle.gd`、`grid_manager.gd`、`wave_manager.gd` | 单局状态、步进、网格、防线和生成调度 |
| `arena.tscn`、`scripts/arena.gd` | 分层战场、瓦片地面、种植坐标与机关精灵 |
| `plant_manager.gd`、`enemy_manager.gd`、`resource_manager.gd` | 角色行为、种植规则与掉落 |
| `combat_system.gd`、`projectile_manager.gd`、`status_effect_system.gd` | 攻击判定、子弹与持续状态 |
| `fusion_system.gd`、`save_manager.gd` | 配方资格、登记和本地持久化 |
| `ui_manager.gd`、`battle_view.gd`、`audio_manager.gd` | 中文菜单、战斗绘制与动效、混音 |
| `assets/`、`tools/make_assets.py` | 游戏素材与 SVG/WAV 生成源 |
| `tests/smoke.gd` | 真实引擎回归、窗口截图与战役模拟通关 |

### 扩展内容

- **植物** · 在 `data/plants.json` 配置耐久、费用、冷却、解锁关卡与 `actions`。基础动作包括 `shot`、`produce`、`bomb`、`melee`、`aura` 和 `heal`。单株可同时有多个独立计时的动作。独有脉能技入口为 `plant_manager.gd` 的 `boost`。
- **敌人** · 在 `data/enemies.json` 配置属性并关联行为 `mode`，行为入口在 `enemy_manager.gd`。
- **关卡** · `data/campaign.json` 的每关依次为名称、战术提示、波次、初始光露、阻塞坐标。波次用 `|` 分隔。出怪 token 如 `a2` 表示配置表中的第一个敌人从第 3 行进入。阻塞坐标用零起始的 `[行, 列]`。
- **融合** · `data/fusions.json` 的 `a`、`b` 为母株 ID，`id` 为已在植物表定义的融合产物。与普通植物一样可配置动作。
- **换图** · 角色通过 ID 查找 `assets/plants/<id>.svg` 或 `assets/enemies/<id>.svg`。保留 128×128 角色画布、脚底锚点与透明背景可直接替换。远景与地图概览用 `assets/terrain/<world>.png`，可种植的地面用 `assets/terrain/tiles/<world>.png`，布景和机关在 `assets/terrain/props/`。
- **扩展模式** · `Battle.new(catalog, stage, deck, play_sound)` 接收独立关卡规则、阵容和音频回调。关卡编辑器可以生成和预览同一数据对象。

### 本地测试和发布

安装匹配的 Windows 导出模板后，在工程目录运行下列命令。引擎路径可替换成实际安装的控制台版 EXE，测试目录用于放置隔离存档和窗口截图。

```powershell
New-Item -ItemType Directory -Force '.runtime/qa','build' | Out-Null
godot --headless --editor --path . --import --quit
godot --headless --path . --script res://tests/smoke.gd
godot --path . --resolution 1280x720 --script res://tests/smoke.gd
godot --headless --path . --export-release "Windows Desktop" "build/GreenhouseDefense.exe"
```

可以用 Python 3.10+ 运行 `python tools/make_assets.py` 重建矢量角色、音效和配乐。具有 Pillow 的 Python 环境可运行 `python tools/make_terrain.py` 重建战场瓦片。所有已生成的资源随工程交付。发布文件应随附 `licenses/Godot-LICENSE.txt`、`licenses/Godot-COPYRIGHT.txt` 与资源来源说明。

## 参与贡献

欢迎提交 Issue 与 Pull Request。开始前请阅读 [贡献指南](CONTRIBUTING.md) 与 [架构说明](docs/ARCHITECTURE.md)。本项目采用 [MIT 许可证](LICENSE)。

[玩法说明](docs/GAMEPLAY.md) · [测试结果与当前范围](docs/QA.md) · [参考项目评估](docs/REFERENCE-REVIEW.md) · [路线图](docs/ROADMAP.md)
