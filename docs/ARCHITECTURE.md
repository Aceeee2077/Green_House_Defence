# 架构说明 · Architecture

本文面向第一次阅读源码的贡献者，说明页面流转、战斗循环、3D 表现与模拟的边界。

## 总览

```
main.tscn (Node)
└── game_manager.gd              页面状态机 · 输入分发 · 3D 拾取 · 存档/音频持有者
    ├── arena.tscn (Node3D)
    │   └── arena3d.gd           镜头 · 地形 · 路线 · 布景 · 核心 · 角色/子弹/拾取物同步
    │       └── terrain_lab.gd   程序化网格、材质、贴图与植被造型
    ├── ui_manager.gd (Node2D)   所有菜单与 2D HUD 的原生绘制和点击热区
    │   └── battle_view.gd       战斗 HUD：资源、核心、牌组、波次预览、提示
    ├── audio_manager.gd         12 声道音效池 + 音乐播放器
    └── battle.gd                单局模拟（纯 RefCounted，不依赖节点）
        ├── route_manager        五条路线的样条采样、长度、切线与距离
        ├── grid_manager         15×9 自由网格、路线走廊、阻塞格
        ├── wave_manager         波次时钟、出怪游标与下一波预览
        ├── resource_manager     光露/脉能掉落与拾取
        ├── plant_manager        种植、铲除、范围索敌、动作计时、脉能技
        ├── enemy_manager        沿路线推进、攻击、特殊行为、核心突破
        ├── projectile_manager   追踪弹、穿透、溅射与重定向
        ├── combat_system        统一伤害、范围、治疗
        └── status_effect_system 减速/冻结/束缚/灼烧/中毒/击退
```

`Battle` 与所有 manager 都是 `RefCounted`，不挂场景树，可被无头测试直接驱动。`game_manager` 每帧调用 `battle.advance(delta * pace)`，模拟内部固定以 `1/60` 秒步进。渲染层只读取模拟状态，不反向写入。

## 页面状态

`game_manager.screen` 取值：`title`、`map`、`loadout`、`battle`、`book`、`fusion`。

- `modal` 叠加在页面之上：`pause`、`settings`、`result`。
- `ui_manager._draw()` 每帧清空并重建点击热区 `zones`；鼠标点击由 `game_manager` 先交给 `ui_manager.activate()`，未命中菜单、且不落在 HUD 面板上，才进入 3D 拾取。
- 键盘焦点使用 `step_focus()` / `activate_focus()`，作用域切换时自动重置。
- 菜单与 HUD 均以 1600×900 设计坐标绘制；`ui_manager` 节点缩放 `1.2` 到 1920×1080 画布。3D 战场直接渲染在视口中，位于 2D 画布之下。

## 坐标系统

- **模拟坐标**是地面平面上的 `Vector2(x, z)`，单位米。`Grid.center(tile)`、路线位置、植物、敌人、子弹与掉落物都使用同一坐标系。
- **3D 坐标**由 `Vector3(point.x, height, point.y)` 映射；`point.y` 是地面纵深，不是高度。
- `Grid.ORIGIN = (-11.2, -7.2)`，单元格 `1.6×1.6`，15 列 × 9 行。核心位于 `(-10.8, 0)`。
- `data/routes.json` 的路线控制点也是模拟坐标；`RouteManager` 用 Catmull-Rom 采样为约 0.45 米间距的折线，并缓存累计长度。敌人位置是“路线号 + 进度（米）”。
- 鼠标拾取：`Camera3D.project_ray_origin/normal` 与 `y=0` 平面求交，得到模拟坐标；再交给 `Grid.at()`。

## 战斗数据流

1. `level_manager` 启动时读取 `data/*.json`，把 `a2` 形式的出怪 token 解析为 `[敌人 ID, 路线号]`。
2. `game_manager.start_level()` 用当前关卡、牌组构造 `Battle`。`Battle` 创建 `RouteManager` 与带路线走廊的自由网格。
3. `arena.setup(world, grid, routes, battle)` 构建或复用世界地形、路线、入口拱门、核心与机关，并清空上一局角色节点。
4. 固定步进顺序：波次 → 资源 → 植物 → 子弹 → 敌人 → 铁轨/机关 → 粒子 → 胜负判定。
5. `arena.sync(battle, selection, interactive, reduced_motion, high_contrast)` 每帧同步角色、血条、子弹、拾取物、特效、根线与种子预览。
6. 击杀、拾取、种植通过 `battle.fx()` 与 `battle.sound()` 通知表现层；模拟层不直接绘制或播音。
7. 敌人到达路线末端调用 `battle.breach()` 扣除核心耐久；核心归零即失败。胜利时按剩余核心比例计算 1–3 枚印记。

## 自由摆位与范围索敌

这是 2.0 与旧版五车道玩法的核心差异，实现位于 `route_manager.gd`、`grid_manager.gd` 与 `plant_manager.gd`：

- `Grid._init()` 遍历 15×9 地块，把路线中心线 1.15 米内的格子标记为不可种植；旧关卡的阻塞坐标映射到新网格并生成石块。
- 植物动作不再按行筛选敌人。`plant_manager.targets()` 以植物中心为圆心、射程为半径收集敌人，并按路线进度从高到低排序（优先攻击最接近核心的目标）。
- 射击动作默认射程 5.1–6.4 米；近战、光环、治疗等动作的 `range` 以 `旧像素 ÷ 40` 换算为米。
- 子弹追踪目标；穿透弹命中后自动寻找 3 米内的下一个目标；溅射按命中点做范围伤害。
- 敌人只攻击 2.2 米内的植物（远程 5.6 米），不再与车道绑定。

## 根系网络

- `linked(tile)` 统计正交相邻的植物数量；`network_size(tile)` 用栈求四连通分量。
- 攻击伤害乘以 `1 + 0.08 × 相邻数`，对射击、近战、范围与爆破统一生效。
- 相邻数不少于 1 时（两株贴邻即可），植物每帧恢复 `2.5 × dt` 生命。
- 任意连通分量达到 3 株后，每 12 秒向资源池直接产出 1 点脉能（上限 5）。
- `arena3d._sync_roots()` 用同一份网格数据生成 3D 根线；只含相邻边的网格在植物集合变化时重建。

## 3D 渲染分层

| 节点 | 内容 |
|---|---|
| `WorldEnvironment` | 程序化天空、环境光、AgX 色调映射、辉光、世界雾 |
| `DirectionalLight3D` | 暖色 / 冷色主光，实时阴影 |
| `scenery_root` | 地面、五条路径缎带、入口拱门、边界植被 / 晶簇 / 齿轮 |
| `fixtures_root` | 阻塞石块、移动铁轨信标、脉冲机关 |
| `core_root` | 温室核心（石台、树冠、悬浮灯球、点光源）；树冠发光随核心耐久变化 |
| `units_root` | 角色 `Sprite3D` 立牌、地面落影、植株土环、3D 血条 |
| `shots_root` | 发光弹丸 |
| `drops_root` | 光露 / 脉能立牌与地面光环 |
| `fx_root` | 贴地扩散光环 |
| `roots_mesh` | 根系连线的合并网格 |
| `ghost_root` | 悬停植物预览与射程圆环 |
| `GPUParticles3D` | 环境花粉 / 萤火 |

角色使用面向镜头的 `Sprite3D`，因此保留既有手绘矢量美术，同时获得透视、遮挡、光照与地面落影。地形、路径、布景、核心与特效全部由 `terrain_lab.gd` 与着色器在运行时生成，不依赖外部 3D 素材。

## 镜头与输入

- 透视镜头绕 `(-1, 0.35, 0)` 轨道旋转，初始仰角约 42°、距离 22 米。
- 中键拖动改变偏航 / 俯仰，俯仰限制在 21°–70°；滚轮把距离限制在 9–30 米；`Home` 重置。
- 核心被突破时注入 `trauma`，用衰减的正弦偏移推动 `Camera3D.h_offset/v_offset`；减少动效设置会关闭该反馈。
- 左键先命中 2D HUD 热区，再落到 3D 地面；HUD 空白面板也会拦截点击，避免误种。

## 素材管线

- `tools/make_assets.py`（标准库）生成植物、敌人、工具、拾取物 SVG 与 WAV 音频。
- `tools/make_terrain.py`（Pillow）生成地图 / 备战界面使用的世界概览图。
- 3D 地形、路径缎带、植被、晶簇、齿轮、核心、落影、光环与血条均由 `terrain_lab.gd` / `arena3d.gd` 程序化生成。
- `assets/terrain/ground3d.gdshader` 与 `path3d.gdshader` 负责草地色块、建造网格与流动路径光。

## 存档

`save_manager.gd` 使用 `ConfigFile` 写入 `user://campaign.cfg`，写前保留 `.bak`。字段：

```
[campaign] frontier, medals, recipes, endless_best, achievements, stats, daily_date, daily_best
[sound] music, sfx
[video] fullscreen, reduced_motion, high_contrast
[game] difficulty, auto_collect
```

读取失败时回退 `.bak`，并从旧标题《苔光防线》目录迁移。

## 扩展点

- **新路线**：修改 `data/routes.json`。路线数量可以增加，但出怪 token 的数字需与路线号对应。
- **新植物**：数据 + 生成器形状 + `plant_manager.gd` 的 `boost` 分支（如需专属脉能技）。
- **新敌人**：数据 + 生成器形状 + `enemy_manager.gd` 的 `special()` / `target()` 分支。
- **新世界**：`campaign.json` 的 `worlds` 与关卡、`terrain` 概览素材、`arena3d.gd` 的 `PALETTES` 配色与布景类型。
- **新模式**：构造独立的关卡规则对象传给 `Battle.new()`，参考无尽模式实现。
