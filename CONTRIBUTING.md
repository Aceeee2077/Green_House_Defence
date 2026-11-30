# 贡献指南 · Contributing

感谢你愿意帮助《温室防线》。本文说明环境、约定和自查清单。

## 开发环境

- Godot **4.5.2 标准版**（非 .NET），渲染后端 GL Compatibility。
- Python **3.10+** 用于重建素材；地形瓦片需要 Pillow。
- Windows 10/11 x64 是主要目标平台，其他平台未验证。

```powershell
git clone https://github.com/Aceeee2077/Green_House_Defence.git
cd Green_House_Defence
godot --headless --editor --path . --import --quit
python tools/make_assets.py        # 可选：重建 SVG / WAV
python tools/make_terrain.py       # 可选：重建地形瓦片（需要 Pillow）
python tools/verify_assets.py      # 校验数据与素材引用
```

在编辑器中按 **F5** 运行。Windows 导出模板安装后可使用 `export_presets.cfg` 中的 `Windows Desktop` 预设。

## 原创素材原则

- 所有角色、地形、图标和音频必须为本项目原创，不导入第三方游戏素材。
- 矢量角色由 `tools/make_assets.py` 生成，瓦片由 `tools/make_terrain.py` 生成。请修改生成器并重新生成，而不是手改产物。
- 新增素材需在 `docs/ORIGINALITY.md` 记录来源与生成方式。
- 不要引入来源不明或 AI 生成且无法追溯提示词的图片。

## 内容数据约定

- 植物：`data/plants.json`，`actions` 只使用 `shot`、`produce`、`bomb`、`melee`、`aura`、`heal` 等已实现的类型。
- 敌人：`data/enemies.json`，`mode` 必须有对应的行为分支。
- 关卡：`data/campaign.json`，波次字符串中的 `a2` 表示第 1 种敌人从第 3 行进入。
- 新增 ID 后运行 `python tools/verify_assets.py`，确保每个 ID 都有对应 SVG 且引用完整。

## 提交约定

使用 Conventional Commits 前缀：

| 前缀 | 用途 |
|---|---|
| `feat:` | 新玩法、新内容 |
| `fix:` | 缺陷修复 |
| `docs:` | 文档 |
| `chore:` | 构建、许可、配置 |
| `perf:` | 性能 |
| `test:` | 测试 |
| `art:` | 素材生成器与产物 |

一次提交只做一件事；提交信息用英文，正文可补充中文说明。不要提交 `.godot/`、`build/`、`.runtime/`。

## 自查清单

- [ ] `python tools/verify_assets.py` 通过
- [ ] 新增 / 修改内容后，在 Godot 编辑器中运行过对应关卡
- [ ] 中文界面无截断，1280×720 与 800×450 均可读
- [ ] 未破坏已有存档（`user://campaign.cfg`）
- [ ] 更新了 `CHANGELOG.md`（若面向玩家）

## 行为准则

参与本项目即表示同意遵守 [行为准则](CODE_OF_CONDUCT.md)。通过 Issue 讨论设计，通过 Pull Request 提交代码。
