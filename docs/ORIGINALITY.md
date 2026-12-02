# 《温室防线》素材来源与授权

项目玩法代码、战役与配方数据、角色设定、中文文案、界面、角色矢量、战斗动画、屏幕特效、配乐和音效均为此次工程制作。四个参考仓库仅用于架构与许可调研。发行包没有导入其源代码、场景或资源，也未使用既有游戏的角色、品牌、音乐、原始画面和 UI。

| 内容 | 文件与制作来源 |
|---|---|
| 项目标志 | `assets/emblem.svg`，项目内绘制的原创枝叶图形 |
| 战斗工具 | `assets/tools/`，为本作绘制的铲子、脉能晶体、应急推车和空底座 SVG |
| 战场拾取物 | `assets/pickups/`，为本作绘制的暖金光露和青绿脉能豆 SVG |
| 界面图标 | `assets/ui/`，为本作绘制的印记星、成就纹章、无尽沙漏、每日挑战日历与难度盾牌 |
| 20 种基础植物、9 种融合植物、17 种敌人 | `assets/plants/` 和 `assets/enemies/`，为本作绘制的 SVG。路径、形状和配色源在 `tools/make_assets.py` |
| 2.5D 战场 | `scripts/terrain_lab.gd`、`scripts/arena3d.gd`、`assets/terrain/ground3d.gdshader`、`path3d.gdshader`。全部草地、路径缎带、树木、晶簇、齿轮、温室核心、落影、光环与血条由运行时 GDScript / 着色器生成，未使用任何外部 3D 模型或贴图 |
| 四套旧版 2D 地面（1.x 归档） | `assets/terrain/tiles/`，为本作生成的瓦片图集，制作源在 `tools/make_terrain.py` |
| 旧版战场布景（1.x 归档） | `assets/terrain/props/`，为本作绘制的门窗、花盆、蘑菇、铜管、树根、冰晶玻璃房、轨道障碍和脉冲机关 SVG |
| 主菜单、地图概览与战场远景 | `assets/title.png`、`assets/terrain/court.png`、`assets/terrain/wood.png`、`assets/terrain/yard.png`，由 OpenAI 内置 ImageGen 使用此项目的文本提示创建，经挑选后入库。没有提供外部参考图。战场只使用这些场景图的远景部分 |
| 霜镜长廊远景 | `assets/terrain/rime.png`，由 `tools/make_terrain.py` 的 `panorama()` 以程序化几何与渐变绘制，不使用任何外部图像 |
| 三首循环配乐及 13 个音效 | `assets/audio/`，本作的旋律和音色由 `tools/make_assets.py` 合成 |
| 游戏引擎 | Godot 4.5.2 与其内置依赖。官方 [MIT 许可](https://github.com/godotengine/godot/blob/4.5.2-stable/LICENSE.txt) 和 [第三方版权声明](https://github.com/godotengine/godot/blob/4.5.2-stable/COPYRIGHT.txt) 随 ZIP 附在 `licenses/` |
| 中文 UI 字体 | 运行时按系统匹配可用字体，例如 Windows 的 Microsoft YaHei。发行包未打包字体文件 |

## ImageGen 提示记录

主菜单完整提示词如下。

> Create a wide 16:9 premium original 2D indie tower-defense game title screen background illustration, no text or lettering or logo. Painterly storybook gouache, clean silhouettes, richly layered soft grain, teal-blue forest with warm chartreuse luminous moss and tangerine accents. A moss-covered greenhouse gate and sweeping hills frame a seedling sanctuary in morning fog. Lower right and center-right are populated by original charming little botanical guardians: a teal bell-shaped thistle wearing a seedpod scarf carrying a glowing sling, and a squat amber pinecone guardian with crisscross bark armor. A tiny copper salvage automaton peeks from behind a far stone wall. Strong focal group on right, clear dark quiet emerald negative space across entire left 46 percent for title buttons and Chinese title added later. Small fireflies, bokeh spores, lush ferns and painterly trailing vines. Colorful premium narrative game key art, neither flat vectors nor photoreal. No reference to any existing franchise, original character silhouettes, no text.

三张战场图使用以下模板，替换其中的 `[SCENE]`。

> Original 16:9 2D indie strategy game environment background, [SCENE]. Painterly stylized storybook gouache videogame environment, subtle tactile brush grain, detailed playful original setting, sophisticated colors, rich depth. Camera fixed isometric-ish high three-quarter overview, no main subject, precisely leave the central rectangle (15% to 85% horizontally, 29% to 88% vertically) as a quiet flat clearing of muted ground for the game grid that will be layered by our engine. Paint the story in the upper background and in both edge gutters with vegetation, architecture and props. Consistent legibility and character in arena side margins. Landscape 16:9. No characters, no visible tile grid, no UI, no typography, no letters, no brand logos.

| 场景 | `[SCENE]` |
|---|---|
| 晨光庭院 | a sunny abandoned glasshouse courtyard surrounded by moss-covered low stone walls, soft warm late morning with tiny amber wildflowers and ferns, a long greenhouse with emerald-painted ironwork in the distant upper third, celadon stone irrigation channels |
| 幽暗森林 | blackberry-violet twilight ancient forest glade with fog behind deep indigo trunks, giant gnarled purple roots and glowing lilac mushrooms at the edges, a lantern bridge barely visible across the distant upper third, soft fog |
| 机械废墟 | a derelict copper railway factory reclaimed by the wilderness, ochre masonry, teal aged bronze and copper pipes, scrap gears half buried with a broken gantry in the distant upper third, soft warm amber late afternoon light |
