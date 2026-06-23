# 陀螺大作战

## 开发注意

- 禁止调用 `godot --headless` 或任何 Godot headless 检查命令。本项目当前环境下该命令会导致 Godot 崩溃；除非后续明确确认环境问题已修复，否则不要重复尝试。
- 广告统一走 `AdManager` Autoload（`scripts/managers/AdManager.gd`）。当前是 mock 激励广告，默认立即成功；接入微信/抖音广告 SDK 时只替换这个单例里的实现。
- 关卡配置因素索引见 `docs/level_design.md`；`data/levels.json` 中 1-30 为固定推进关，31 关后使用 40 关循环池。
