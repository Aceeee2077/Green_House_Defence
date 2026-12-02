# 测试 · Tests

| 脚本 | 用途 |
|---|---|
| `mechanics.gd` | 纯逻辑回归：路线采样与核心汇合、自由网格与路线走廊、范围索敌与追踪弹、核心突破/失守、根系网络与自愈、难度、无尽/每日、成就、存档、减伤/酸蚀/瞬移 |
| `smoke.gd` | 真实主场景的无头集成回归：3D 战场构建、环境与光源、角色/拾取物/特效同步、镜头地面拾取、HUD 点击保护、胜负结算、重试、世界切换 |

## 运行

在工程目录使用 Godot 4.5.2 控制台版。两个脚本都不打开游戏窗口。

```powershell
godot --headless --path . --import --quit
godot --headless --path . --script res://tests/mechanics.gd
godot --headless --path . --script res://tests/smoke.gd
```

`smoke.gd` 在 `.runtime/qa/` 写入隔离存档，结束后清理；失败时以退出码 1 结束。它不写截图，也不启动窗口。3D 画面、镜头手感与真人试玩需要手动按 F5 复核。

这些测试需要本机 Godot 引擎，因此不纳入 GitHub Actions；CI 只校验数据、素材引用与生成器的可重复性。
