# 开发参考 · Agent Skills

2.0 的玩法重构与 2.5D 表现参考了以下公开的 AI Agent Skills。仓库只阅读其 `SKILL.md` 指导并按本工程重写实现，没有复制或执行其中的脚本。

| 来源 | 许可证 | 使用到的条目 | 在本作中的落点 |
|---|---|---|---|
| [gamedev-skills/awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills) | Apache-2.0 | `godot-3d-essentials` | 先确认渲染器、单一当前相机、场景内光源与 `WorldEnvironment`、材质覆盖、AgX 与辉光 |
| 同上 | Apache-2.0 | `godot-gdscript` | 静态类型、`:=` 的 Variant 推断陷阱、`_init` / `_ready` 生命周期 |
| 同上 | Apache-2.0 | `godot-gdscript-headless-testing` | `SceneTree` 无头测试、失败计数与真实退出码、导入步骤 |
| 同上 | Apache-2.0 | `genres/tower-defense` | 路径式地图模型、按路线进度索敌、下一波预览、速度切换、突破扣命 |
| 同上 | Apache-2.0 | `disciplines/game-ui-ux` | HUD 层次、1080p 字号下限、焦点与弹窗、减少动效、颜色不作为唯一信号 |
| 同上 | Apache-2.0 | `disciplines/camera-systems` | 轨道相机的偏航 / 俯仰分离、俯仰夹紧、滚轮缩放夹紧 |
| 同上 | Apache-2.0 | `disciplines/game-feel` | 核心受击的 trauma² 镜头震动、命中粒子、种植 / 出怪弹入 |
| [barmoshe/claude-creative-stack](https://github.com/barmoshe/claude-creative-stack) | MIT | `shader-smith` | 草地噪声、`smoothstep` 边缘、路径流动虚线与加法混合光环 |
| 同上 | MIT | `palette-generator` | 四世界的低饱和生物亲和配色与资源 / 警示色层级 |
| 同上 | MIT | `ui-design-kit` | 组件状态、焦点可见、圆角与间距一致性 |
| [nextlevelbuilder/ui-ux-pro-max-skill](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) 2.15.0 | MIT | 设计系统与游戏检索 | 沿用 1.x 的温室深绿 / 暖金 / 奶油白配色与 UI 层级 |

## 应用要点

- 渲染器从 GL Compatibility 切到 Forward+，以便使用辉光、阴影与世界雾；相机改为透视轨道相机，俯仰限制在 21°–70°。
- 草地与路径使用空间着色器，建造网格改为只绘制**可种植格**的角标，避免把网格画到路面上。
- 战斗索敌从“同一行”改为“圆形射程 + 归一化路线进度优先”，这是 `tower-defense` 条目里最关键的改动。
- HUD 的核心耐久用绿 / 金 / 暖红三段并同时显示百分比，避免只靠颜色传达状态。
- 核心受击镜头反馈在“减少界面动效”开启时自动关闭。
- 所有验证均为 `--headless`；图形、镜头手感与真人试玩留待手动复核。

## 未采用的内容

- 未安装第三方插件、MCP 服务器或 npm 包；上述仓库仅作为只读参考。
- 未使用外部 3D 模型、贴图或付费素材；3D 场景全部由 `terrain_lab.gd` 与着色器生成。
