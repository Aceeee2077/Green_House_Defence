# 温室防线 · Greenhouse Defense

**一款完全原创美术的离线单机 2.5D 塔防游戏，使用 Godot 4.5 构建。**

An offline 2.5D tower-defense game with an entirely hand-built procedural art pipeline. Plant botanical guardians on a free-form field, hold five winding routes, and keep the greenhouse core alive against the copper-and-iron legion.

[![License: MIT](https://img.shields.io/badge/License-MIT-7ac47a.svg)](LICENSE)
[![Version](https://img.shields.io/badge/version-2.0.0-e0a458.svg)](#)
[![Godot 4.5](https://img.shields.io/badge/Godot-4.5.2-478cbf.svg)](https://godotengine.org/)
[![Platform](https://img.shields.io/badge/Platform-Windows%20x64-4f7cac.svg)](#启动)
[![Language](https://img.shields.io/badge/UI-%E4%B8%AD%E6%96%87-e0a458.svg)](#内容)

## 简介

《温室防线》把传统五车道塔防改造成**自由摆位的 2.5D 路径塔防**。战场是一块有透视、光照、阴影与雾的立体庭院；敌人沿五条会交叉、回折的路线扑向左侧的温室核心。玩家在任意空地布塔，攻击按范围自动索敌，因此可以同时覆盖多条路线。

- **2.5D 立体战场**：Godot 3D 地形、透视镜头、方向光与实时阴影、世界环境雾、辉光、程序化植被与温室核心；角色仍使用仓库内手绘矢量立绘，以面向镜头的立牌融入 3D 场景。
- **自由摆位 + 范围索敌**：种植不再受车道限制。可种格子由路线走廊自动让出，塔位、射程与根网结构一起决定覆盖。
- **五条蜿蜒路线**：敌人从不同入口汇入核心，路线会回折、交叉。入口拱门上的金色标记提示下一波压力方向。
- **共享温室核心**：突破不再消耗每行推车，而是直接削减 100 点核心耐久。核心归零即失守；结算印记由剩余核心比例决定。
- **根系网络**：正交相邻植物自动连结。每多一株相邻植物，攻击 +8%；相邻两株起缓慢自愈；三株以上构成根网，每 12 秒产出 1 点脉能。
- **融合系统**：用两株已解锁母株登记新种子，融合植物拥有组合技能。
- **完整战役**：4 个世界、20 关，含教学、隐匿敌人、迷雾、阻塞地貌、移动机关和两位收官 Boss；另有 40 波无尽、每日 20 波、三档难度与 12 项成就。
- **离线可玩**：场景、音频与数据全部嵌入 EXE，无需安装 Godot 或 Python。

## 启动

- **玩家** · 运行导出的 `GreenhouseDefense.exe`（自包含，无需安装 Godot 或 Python）。支持 Windows 10/11 x64。
- **开发** · 使用官方 [Godot 4.5.2 标准版](https://godotengine.org/download/archive/4.5.2-stable/) 导入 `project.godot`，等待资源导入后按 **F5**。渲染器使用 **Forward+**（3D 辉光、阴影与雾）。
- **存档** · 关卡印记、解锁进度、融合配方与设置写入 `user://campaign.cfg`。默认 Windows 目录为 `%APPDATA%\Godot\app_userdata\温室防线\`。初次启动会读取并迁移旧版《苔光防线》的存档。

## 开始防守

| 操作 | 输入 |
|---|---|
| 选卡、种植和收集光露或脉能 | 鼠标左键 |
| 选择已装备的种子 | 数字键 `1`～`8` |
| 脉能技 / 铲除 | `E` 或 `F`，再左键点击植物 |
| 旋转视角 | 按住鼠标中键拖动 |
| 缩放视角 | 鼠标滚轮 |
| 重置镜头 | `Home` |
| 取消道具或卡片 | 鼠标右键 |
| 切换 1× / 2× / 3× | 空格 |
| 暂停、继续或返回 | `Esc` |
| 界面焦点和确认 | `Tab` / `Shift+Tab`，`Enter` |

开局先种暖囊蕨获取光露，再在有金色来袭标记的入口方向布置弦铃草。攻击范围以悬停时的地面圆环显示；空闲地块只在选中种子卡时显示网格。相邻植物会自动连根，簇状阵型能同时获得输出、自愈与产能。敌人突破会削减共享核心，保留至少 80% 核心可获得三枚印记。

## 内容

- 4 个世界、20 关战役，含教学、隐匿敌人、雾、固定阻塞地貌、移动机关和两位收官 Boss。
- 20 种基础植物、9 种融合植物、17 种敌人。29 株植物有各自的脉能技。攻击包含单发、连射、穿透、溅射、近战、毒雾、根甲增幅与范围爆破。
- 无尽试炼（40 波）、每日挑战（固定 20 波）、三档难度与 12 项成就，进度与累计统计写入存档。
- 中文主菜单、地图、关卡、备战、战斗、暂停、结算、档案、融合工坊与设置。1920×1080 参考画布，默认 1280×720 窗口，支持全屏和 16:9 缩放。
- 三首原创循环配乐和 13 个合成音效，支持分别调节音乐与音效。
- 设置中可减少界面动效、调整难度、开关自动收集与高对比度；战斗中可切换 1×/2×/3× 速度。开启减少动效会关闭环境粒子与核心受击镜头反馈。原画、工具、掉落物配色及主要交互状态见 [UI 设计](docs/UI-DESIGN.md)。
- 原创美术制作方式、生成提示词及引擎授权见 [原始素材与授权](docs/ORIGINALITY.md)，完整玩法与布阵思路见 [玩法说明](docs/GAMEPLAY.md) 与 [平衡说明](docs/BALANCE.md)。

## 工程

| 路径 | 职责 |
|---|---|
| `main.tscn`、`scripts/game_manager.gd` | 页面流转、备战、实时输入、3D 拾取与结算 |
| `arena.tscn`、`scripts/arena3d.gd` | 3D 战场、镜头、地形、角色同步、落影、粒子、核心与机关 |
| `scripts/terrain_lab.gd` | 程序化网格、材质、贴图与植被 / 晶簇 / 齿轮布景 |
| `scripts/route_manager.gd`、`data/routes.json` | 五条路线的样条采样、长度、切线与距离查询 |
| `scripts/level_manager.gd`、`data/campaign.json` | 世界、战役与波次加载；出怪 token 的数字即路线编号 |
| `scripts/battle.gd`、`grid_manager.gd`、`wave_manager.gd` | 单局状态、步进、自由网格、核心耐久与波次调度 |
| `scripts/plant_manager.gd`、`enemy_manager.gd`、`resource_manager.gd` | 范围索敌、种植规则、沿路线推进与掉落 |
| `scripts/combat_system.gd`、`projectile_manager.gd`、`status_effect_system.gd` | 伤害判定、追踪弹与持续状态 |
| `scripts/fusion_system.gd`、`save_manager.gd` | 配方资格、登记和本地持久化 |
| `scripts/ui_manager.gd`、`battle_view.gd`、`audio_manager.gd` | 中文菜单、2D HUD、混音 |
| `assets/`、`tools/make_assets.py` | 游戏素材与 SVG/WAV 生成源 |
| `tests/mechanics.gd`、`tests/smoke.gd` | 纯逻辑回归与真实主场景的无头集成回归 |

### 扩展内容

- **路线** · `data/routes.json` 的每条路线是控制点数组，单位为米。运行时会按世界做轻微扰动并采样为折线；修改后自动更新路线走廊、入口拱门与敌人行走。
- **植物** · 在 `data/plants.json` 配置耐久、费用、冷却、解锁关卡与 `actions`。基础动作包括 `shot`、`produce`、`bomb`、`melee`、`aura` 和 `heal`，其中 `range` 以“旧像素 ÷ 40 = 米”换算；射击塔的默认射程由 `plant_manager.gd` 的 `shot_range()` 决定。
- **敌人** · 在 `data/enemies.json` 配置属性并关联行为 `mode`，行为入口在 `enemy_manager.gd`。敌人沿路线进度（米）推进，接近植物或受损时现形。
- **关卡** · `data/campaign.json` 的每关依次为名称、战术提示、波次、初始光露、阻塞坐标。波次用 `|` 分隔。出怪 token 如 `a2` 表示配置表中的第一个敌人从**路线 2**进入。阻塞坐标的旧车道行号会映射到新的 9 行自由网格并生成石块。
- **融合** · `data/fusions.json` 的 `a`、`b` 为母株 ID，`id` 为已在植物表定义的融合产物。与普通植物一样可配置动作。
- **换图** · 角色通过 ID 查找 `assets/plants/<id>.svg` 或 `assets/enemies/<id>.svg`，以 128×128 画布、脚底锚点与透明背景直接替换。3D 地形、路径与布景由 `terrain_lab.gd` 按世界配色程序化生成；地图与备战界面仍使用 `assets/terrain/<world>.png`。
- **扩展模式** · `Battle.new(catalog, stage, deck, play_sound)` 接收独立关卡规则、阵容和音频回调。关卡编辑器可以生成和预览同一数据对象。

### 本地测试和发布

安装匹配的 Windows 导出模板后，在工程目录运行下列命令。测试均为无头运行，不会打开游戏窗口；图形验收请手动按 F5 进行。

```powershell
godot --headless --path . --import --quit
godot --headless --path . --script res://tests/mechanics.gd
godot --headless --path . --script res://tests/smoke.gd
godot --headless --path . --export-release "Windows Desktop" "build/GreenhouseDefense.exe"
```

可以用 Python 3.10+ 运行 `python tools/make_assets.py` 重建矢量角色、音效和配乐。具有 Pillow 的 Python 环境可运行 `python tools/make_terrain.py` 重建地图概览图。所有已生成的资源随工程交付。发布文件应随附 `licenses/Godot-LICENSE.txt`、`licenses/Godot-COPYRIGHT.txt` 与资源来源说明。

> **2.0 状态** · 纯逻辑回归与主场景无头集成回归均通过；3D 画面、镜头手感与整局真人试玩仍需手动打开游戏复核。

## 参与贡献

欢迎提交 Issue 与 Pull Request。开始前请阅读 [贡献指南](CONTRIBUTING.md) 与 [架构说明](docs/ARCHITECTURE.md)。本项目采用 [MIT 许可证](LICENSE)。

[玩法说明](docs/GAMEPLAY.md) · [测试结果与当前范围](docs/QA.md) · [开发参考 Skills](docs/SKILLS.md) · [参考项目评估](docs/REFERENCE-REVIEW.md) · [路线图](docs/ROADMAP.md)
