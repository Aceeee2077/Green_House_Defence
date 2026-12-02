# 参考仓库评估

采用 **Godot 4.5.2 + GDScript + Forward+**。2.0 起战场改为自由摆位的 2.5D 路径塔防，工程的角色、关卡、UI、3D 地形、美术和音频均为本作制作。参考仓库仅用于了解场景组织、数据分离和发布边界，未沿用其玩法结构。

| 仓库 | 架构与资源组织 | 许可及采用决定 |
|---|---|---|
| [ChowJing/PvZ](https://github.com/ChowJing/PvZ) | Godot 4.5，使用全局场景注册、事件总线、卡片数据及音频管理器。角色、子弹、战斗和界面各有场景，另有动画文件与 shader。自定义关卡读 Godot Resource，菜单包含图鉴、花园与商店。多用户存档同时保存全局状态和多轮现场。 | 根目录为 MIT，项目说明披露同时包含原作资源和上游衍生实现。采用独立代码和美术可避免把本作绑定到上游依赖、资源和角色定义。 [说明](https://github.com/ChowJing/PvZ/blob/main/README.md) · [许可证](https://github.com/ChowJing/PvZ/blob/main/LICENSE) |
| [bathIncense/GoPVZ](https://github.com/bathIncense/GoPVZ) | Godot 4.5.1，角色和子弹各自分包。种植规则、碰撞和地形作为组件与 Resource，动画由原游戏动画转换器与 AnimationPlayer 工具处理。Theme 与图鉴资料在 data，关卡为 ResourceLevelData。MainGameDate 提供运行时管理器数据，已查文件无法确认完整磁盘存档机制。仓库说明原游戏资源目录已移出公开源码。 | hsk-dream 上游的自定义非商用许可，动画转换器及编辑器插件为额外依赖。可参考数据与表现分离的原则。 [开发说明](https://github.com/bathIncense/GoPVZ/blob/main/docs/%E5%BC%80%E5%8F%91%E7%9B%B8%E5%85%B3.md) · [许可证](https://github.com/bathIncense/GoPVZ/blob/main/LICENSE) |
| [game-a11y/PvZ-Godot](https://github.com/game-a11y/PvZ-Godot) | 与 GoPVZ 同属 hsk-dream 上游分支。工程 Autoload 包含场景注册、事件总线、卡片与音频管理器。关卡 Resource 的背景、BGM、出怪模式和卡槽使用枚举，直接引用原游戏资源路径。项目启用 REANIM 转换和 AnimationPlayer 编辑工具。所查分支未确认独立存档实现。 | 自定义非商用许可，公开源码依赖另行提供的素材。池塘、屋顶与原作模式的强耦合增加替换成本。 [关卡脚本](https://github.com/game-a11y/PvZ-Godot/blob/main/scripts/resources/level/level_data.gd) · [许可证](https://github.com/game-a11y/PvZ-Godot/blob/main/LICENSE) |
| [Gzh0821/pvzge_web](https://github.com/Gzh0821/pvzge_web/blob/master/README.md) | Cocos/Web 重写。公开可查目录带编译脚本、Web 启动入口、Cocos runtime 和资源包，按 README 用 Git LFS 下载大资源，可用 Docker 交付。可访问的构建目录不足以可靠分离实体行为、动画状态、关卡和本地存档的源码边界。 | 仓库公开可读版本的 LICENSE 为 Apache-2.0，不能据此认定原游戏角色或素材已获许可。Web 构建及引擎迁移成本高。 [构建目录](https://github.com/Gzh0821/pvzge_web/tree/master/docs) · [许可证](https://raw.githubusercontent.com/Gzh0821/pvzge_web/master/LICENSE) |

本作使用独立的战斗仿真，把角色行为、状态和波次与绘图、音频、存档分开。关卡、角色和融合的数据可文本编辑，Windows 包只包含本作资源和 Godot 运行时。
