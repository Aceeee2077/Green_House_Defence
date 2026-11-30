# 架构说明 · Architecture

本文面向第一次阅读源码的贡献者，说明页面流转、战斗循环、数据流与渲染分层。

## 总览

```
main.tscn
└── game_manager.gd          页面状态机 · 输入分发 · 存档/音频持有者
    ├── arena.tscn
    │   └── arena.gd         TileMapLayer 地面 · 远景 · 布景 · 机关
    ├── ui_manager.gd        所有菜单/战斗 HUD 的原生绘制与点击热区
    │   └── battle_view.gd   战场角色、子弹、特效、HUD 的绘制
    ├── audio_manager.gd     12 声道音效池 + 音乐播放器
    └── battle.gd            单局模拟（纯 RefCounted，不依赖节点）
        ├── grid_manager     5×9 网格、防线、铁轨/陷阱格
        ├── wave_manager     波次时钟与出怪游标
        ├── resource_manager 光露/脉能掉落与拾取
        ├── plant_manager    种植、铲除、动作计时、脉能技
        ├── enemy_manager    敌人生成、寻路、攻击、特殊行为
        ├── projectile_manager 子弹推进与命中
        ├── combat_system    统一伤害、范围、治疗
        └── status_effect_system 减速/冻结/束缚/灼烧/中毒
```

`Battle` 与所有 manager 都是 `RefCounted`，不挂场景树，可被无头测试直接驱动。`game_manager` 每帧调用 `battle.advance(delta * pace)`，模拟内部固定以 `1/60` 秒步进，保证不同帧率下行为一致。

## 页面状态

`game_manager.screen` 取值：`title`、`map`、`loadout`、`battle`、`book`、`fusion`。

- `modal` 叠加在页面之上：`pause`、`settings`、`result`。
- `ui_manager._draw()` 每帧清空并重建点击热区 `zones`；鼠标点击由 `game_manager` 先交给 `ui_manager.activate()`，未命中菜单再落到战场。
- 键盘焦点使用 `step_focus()` / `activate_focus()`，作用域切换时自动重置。
- 所有菜单均以 1600×900 设计坐标绘制，由 `main.tscn` 的 `scale = 1.2` 缩放到 1920×1080 画布。

## 战斗数据流

1. `level_manager` 启动时读取 `data/*.json`，把 `a2` 形式的出怪 token 解析为 `[敌人 ID, 行号]`。
2. `game_manager.start_level()` 用当前关卡、牌组构造 `Battle`，并把网格交给 `arena.setup()`。
3. 固定步进顺序：波次 → 资源 → 植物 → 子弹 → 敌人 → 铁轨机关 → 粒子 → 胜负判定。
4. 击杀、拾取、种植都通过 `battle.fx()` 与 `battle.sound()` 通知表现层，模拟层不直接绘制或播音。
5. 胜利时 `game_manager.conclude()` 根据剩余推车计算 1–3 枚印记，写入存档。

## 根系网络

这是本作与常规车道塔防的核心差异，实现位于 `plant_manager.gd`：

- `linked(tile)` 统计正交相邻的植物数量；`network_size(tile)` 用栈求四连通分量。
- 攻击伤害乘以 `1 + 0.08 × 相邻数`，对射击、近战、范围与爆破统一生效。
- 相邻数不少于 2 时，植物每帧恢复 `2.5 × dt` 生命（不超过最大耐久）。
- 任意连通分量达到 3 株后，每 12 秒向资源池直接产出 1 点脉能（上限 5），并触发 `根系共鸣` 提示。
- `battle_view.roots()` 用同一份网格数据绘制根线，粗线与高亮表示已成网；`Battle.advance()` 的固定步进保证模拟与绘制一致。

因此最优布阵从“孤立的直线塔位”变成“保持连株、兼顾覆盖与资源”的空间规划。

## 坐标系统

- 网格常量在 `grid_manager.gd`：`ORIGIN = (247, 275)`，单元格 `119×101`，5 行 9 列。
- `Grid.center(tile)` 给出地块中心；种植、敌人行走、子弹都使用同一坐标系。
- 敌人 `x` 是沿行的世界横坐标，`y` 由行号换算；`ENTRY = 1430`，`EXIT = 184`。
- 战场瓦片 `TileMapLayer.position` 与 `Grid.center(Vector2i.ZERO)` 对齐，因此 `arena.tile_at()` 与 `Grid.at()` 等价。

## 渲染分层

| 层 | 内容 |
|---|---|
| `Horizon` | 远景图集（全景图上部），`skyline.gdshader` 处理暖色 |
| `Ground` | 9×5 可种植瓦片，外加周围装饰瓦片 |
| `Scenery` | 左右边栏布景，`y_sort_enabled` |
| `GroundFixtures` | 阻塞物、脉冲机关、可移动铁轨屏障 |
| `ui_manager` | 角色、子弹、特效、HUD、菜单（全部 `_draw`） |

角色按行绘制，后绘制行覆盖前行，形成简单的前后遮挡。绘制顺序在 `battle_view.draw_field()` 中固定。

## 素材管线

`tools/make_assets.py`（标准库）生成：

- `assets/plants/*.svg`、`assets/enemies/*.svg`：128×128 矢量角色；
- `assets/tools/`、`assets/pickups/`：工具与拾取物；
- `assets/audio/*.wav`：22050 Hz 单声道合成音乐与音效。

`tools/make_terrain.py`（Pillow）生成四套 `119×101` 瓦片图集，并用程序化图形绘制霜镜长廊的全景图。所有产物入库，生成器保证可重复构建。

## 存档

`save_manager.gd` 使用 `ConfigFile` 写入 `user://campaign.cfg`，写前保留 `.bak`。字段：

```
[campaign] frontier, medals, recipes
[sound] music, sfx
[video] fullscreen, reduced_motion
```

读取失败时回退 `.bak`，并从旧标题《苔光防线》目录迁移。

## 扩展点

- **新植物**：数据 + 生成器形状 + `plant_manager.gd` 的 `boost` 分支（如需专属脉能技）。
- **新敌人**：数据 + 生成器形状 + `enemy_manager.gd` 的 `special()` / `target()` 分支。
- **新世界**：`campaign.json` 的 `worlds` 与关卡、`terrain` 素材、`arena.gd` 的 `VERGES` 与 `battle_view` 的地面色。
- **新模式**：构造独立的关卡规则对象传给 `Battle.new()`，参考无尽模式实现。
