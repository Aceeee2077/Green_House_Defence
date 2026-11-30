# 测试 · Tests

| 脚本 | 用途 |
|---|---|
| `smoke.gd` | 真实引擎回归：界面点击、种植/拾取、推车、暂停、胜负、存档迁移、图形截图与整场战役模拟 |
| `mechanics.gd` | 机制级回归：根系网络与缓存、难度修正、无尽/每日生成器、成就判定、存档往返、酸蚀/瞬移/减伤、根网产能 |

## 运行

在工程目录使用 Godot 4.5.2 控制台版：

```powershell
godot --headless --path . --script res://tests/mechanics.gd
godot --headless --path . --script res://tests/smoke.gd
godot --path . --resolution 1280x720 --script res://tests/smoke.gd
```

`smoke.gd` 会在 `.runtime/qa/` 写入隔离存档与窗口截图；带窗口的运行会覆盖 `docs/screenshots/` 中使用的截图来源。失败时脚本以退出码 1 结束。

这些测试需要本机 Godot 引擎，因此不纳入 GitHub Actions；CI 只校验数据、素材引用与生成器的可重复性。
