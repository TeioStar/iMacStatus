# iMacStatus v1.1.0 交付报告

验收日期：2026-12-05（Asia/Shanghai）
验收分支：`closeout/test-acceptance-docs`
代码基线：`641f430`（`v1.1.0`，与 `origin/main` 一致）

## 验收范围与限制

工作区没有 `DELIVERY_CHECKLIST.md`，本报告按任务要求逐项记录 Popover、菜单、图表、
设置、开机自启动、进程监控、视觉适配、性能和长稳结果。

应用从当前工作区的 `.build/release/iMacStatus` 启动，启动日志为
`iMacStatus 已启动`。启动后截图可见状态栏中的 CPU、内存、网络、磁盘和功耗指标，
但当前 Orca Computer Use 对这个无窗口菜单栏进程仍返回 `permission_denied`；
虽然 `orca computer permissions` 返回 Accessibility 和截图权限为 `granted`，系统设置中
“设备控制和数据访问”也确认 `Orca Computer Use` 与 `Codex Computer Use` 均为 `on`，
`get-app-state` 仍不能读取任何应用。直接用 `osascript` 访问菜单栏同样返回
“osascript 不允许辅助访问”(-1719)。当前 CUA 能操作有窗口的系统设置，但无法把裸 Swift
菜单栏进程注册为可操作目标，因此无法可靠执行或观察需要菜单栏点击、弹出菜单或设置窗口
的动作；以下项目没有把代码静态证据写成真机 GUI 通过。

本次补验的屏幕证据：

- [初始状态栏（09:55）](.artifacts/gui-evidence/00-initial.png)：CPU、内存、网络、磁盘、
  功耗五个状态项均可见。
- [深色模式（10:03）](.artifacts/gui-evidence/05-system-dark-mode.png)：系统外观切换为
  深色后，状态栏指标仍可见且可读；Popover/图表仍因菜单栏目标阻塞而未能打开。
- [恢复自动外观（10:03）](.artifacts/gui-evidence/06-light-restored.png)：验收结束后已将
  系统外观恢复为“自动”。

初始截图到深色模式截图之间，状态栏读数发生了实际变化（例如 CPU `12.8%`→`12.0%`、
内存 `12.51 GB`→`13.15 GB`、网络速率与功耗也变化），这只能证明后台状态栏刷新在运行，
不能替代“打开时菜单动态更新”或图表滚动的 GUI 验收。

## 真机验收清单

| 项目 | 结果 | 实际证据或阻塞 |
| --- | --- | --- |
| Popover 左键打开（CPU/内存/网络/磁盘/功耗） | 仍阻塞 | 五个状态项在[初始截图](.artifacts/gui-evidence/00-initial.png)均可见；无法读取菜单栏 Accessibility，未能逐项左键打开并截图观察 |
| Popover 右键菜单 | 仍阻塞 | `StatusBarItem` 已实现右键菜单，但 Orca `get-app-state` 与 `osascript` 均被拒绝，未能打开菜单并截图 |
| ESC 关闭 Popover | 仍阻塞 | 因 Popover 无法打开，无法发送 ESC 后观察关闭结果；代码中的 transient 行为不作为真机通过证据 |
| 菜单动态更新（打开时数据刷新） | 仍阻塞 | 后台状态栏读数在两张截图间变化，但未能打开右键菜单并在刷新间隔后读取菜单内容 |
| 设置持久化（刷新间隔/显示模式） | 仍阻塞 | `Settings` 的 `UserDefaults` 静态实现仍在；未能通过设置窗口修改、重启应用并截图核对 |
| 开机自启动 | 仍阻塞 | `LaunchAtLogin` 静态实现仍在；未能通过设置窗口切换开关并读取系统登录项状态 |
| 图表 60 秒滚动更新 | 仍阻塞 | 未能打开任一 Popover 观察图表；60 点历史缓冲的代码/测试证据不替代 GUI 实测 |
| 深色模式（Popover/图表/状态栏颜色） | 仍阻塞 | 已通过系统设置切换“自动→深色→自动”，并保留[深色模式截图](.artifacts/gui-evidence/05-system-dark-mode.png)与[恢复截图](.artifacts/gui-evidence/06-light-restored.png)；状态栏仍可读，但 Popover/图表无法打开，故整项不能判为通过 |
| 进程监控 | 代码/测试通过，GUI 未验收 | `ProcessMonitor` 提供 Top 10 CPU/内存进程，相关测试通过；未能打开详情面板观察列表 |
| 视觉美化 | 部分观察 | 状态栏指标在启动和 10 分钟后仍可见；SF Symbols、动态颜色、渐变等 GUI 细节未能逐项观察 |
| 磁盘读写速度 | 代码/测试通过，GUI 未验收 | `DiskMonitor` 通过 IOKit 累计字节差值计算速度，`DiskListView` 展示读取/写入；未能打开磁盘详情 |

## 性能与长稳

### 空闲资源采样

采样对象为当前工作区启动的 PID `98279`，未进行用户交互：

- `ps` 30 秒采样范围：CPU 瞬时读数约 `0.1%–8.5%`，RSS 约 `35,840–43,424 KB`
  （约 `35.0–42.4 MiB`）。
- 进程内存始终低于任务目标 `100 MB`。
- 结束时 `top -l 2` 短窗口读数为 `0.0%` 和 `1.4%` CPU，私有内存显示约 `14M`；
  `ps` 同时读到 RSS `35,904 KB`。不同工具的内存口径不同，报告保留两种实际读数。
- CPU 采样出现过 4%–8.5% 瞬时值，不能据此宣称“低 CPU”；当前报告只记录观察值，
  没有在未获用户授权的情况下扩展性能优化范围。

### 连续运行

- 监测时间：2026-12-05 09:37:09 至 09:47:10（超过 10 分钟）。
- 采样次数：21 次，每 30 秒检查一次。
- PID `98279` 在全部采样中存活，无崩溃或异常退出。
- 监测结束截图仍可见状态栏监控项。
- 这是进程稳定性验收；由于 Accessibility 阻塞，未包含连续 10 分钟 GUI 点击操作。

## 构建与测试

### Release 构建

执行：

```text
swift package clean
time swift build -c release
```

实际结果：

```text
Build complete! (20.39秒)
swift build -c release  28.15s user 3.57s system 140% cpu 22.542 total
```

仅出现以下两类已知 CommandLineTools `ld` 搜索路径警告，各出现一次：

```text
ld: warning: search path '/Library/Developer/CommandLineTools/Developer/usr/lib' not found
ld: warning: search path '/Library/Developer/CommandLineTools/Developer/Library/Frameworks' not found
```

未发现新增 Swift 编译警告。

### 稳定测试入口

执行：

```text
time ./scripts/test.sh
```

实际结果：

```text
Test run with 14 tests in 0 suites passed after 0.137 seconds.
./scripts/test.sh  50.40s user 7.84s system 281% cpu 20.701 total
```

脚本显式加载当前 Swift 工具链的 TestingMacros 插件。构建阶段仍有上述 CommandLineTools
搜索路径警告，以及 Swift Testing framework 为 macOS 14 而包目标为 macOS 13 的既有链接
警告；14/14 测试本身全部通过。

普通 `swift test` 也已在本机实际执行并通过 14/14，本次没有复现
TestingMacros 插件路径失败。其他工具链如果复现该环境问题，应使用
`./scripts/test.sh` 并记录实际错误。

### 收尾检查

- `git diff --check`：通过。
- 本次仅新增真机验收报告与 `.artifacts/gui-evidence/` 证据截图，未修改产品代码。
- 未修改 `/Applications/myProjects/iMacStaus`。

## 未完成项

1. 本机 Orca Computer Use 的运行时仍无法读取应用 Accessibility，阻塞了 Popover、右键菜单、
   ESC、动态菜单、设置、开机自启动和图表的 GUI 实际验收；需要在能把菜单栏应用注册为
   可操作目标的桌面会话中重新执行。
2. 深色模式已经完成系统外观切换并恢复，但只观察到状态栏读数可读，Popover/图表颜色仍需
   在可用辅助访问权限下补验。
3. CPU 空闲采样存在瞬时 4%–8.5% 读数；本次只完成测量和记录，没有进行超出收尾范围的
   性能重构。
4. 另有一个已有的 `iMacStatus` 进程（PID 84989）在本次验收前已运行；本报告的性能和
   长稳数据只针对本次启动的 PID 98279。
