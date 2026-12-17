<p align="center"><img src="docs/assets/icon-512.png" width="96" alt="PowerDeck"></p>

# PowerDeck

[English](README.md) · [开发说明](docs/POWERDECK.md) · [数据来源](docs/DATA_SOURCE_AUDIT.md)

PowerDeck 是 macOS 15 及以上的菜单栏工具，可对照整机功耗、温度和风扇转速，查看电池充放电与系统负载。

**项目来源**　PowerDeck 基于 [Seaony/Fanito](https://github.com/Seaony/Fanito) 的 [71268e8](https://github.com/Seaony/Fanito/commit/71268e8c3ed0565f43908639eae62c3db3b265c8) 派生，感谢原作者和贡献者。本仓库保留上游提交历史。上游未声明开源许可证，本仓库未对上游代码另行授权。

## PowerDeck 的改动

- 在 M4 Pro 上，当 HID 无法提供 CPU 或 GPU 温度时，改读按该机型实测的 SMC 键表。其他型号的调整方法见[开发说明](docs/POWERDECK.md)。
- 读取 SSD 温度后关闭 NVMe SMART 连接，减少与其他监控工具的冲突。其他程序持续占用接口时仍可能读不到温度。
- 默认使用暗色极光仪表盘。在「设置 → 通用 → 应用图标」中可选 10 款图标，应用于 Dock、面板和关于页。Finder 保留默认图标。
- 独立保存偏好和历史记录。当前提供源码构建，尚未配置独立的自动更新源。

## 开始使用

1. 按下方[构建与测试](#构建与测试)运行 PowerDeck。启动后在菜单栏中找到它，Dock 图标默认关闭。
2. 点开 PowerDeck，回看最近 **10 分钟、30 分钟或 1 小时** 的温度曲线和风扇转速柱状图。鼠标停在图上就能看当时的读数，按 **⌘R** 立即刷新。
3. 点面板底部的齿轮或按 **⌘,**，打开「设置 → 显示」。选一项或多项常看的读数放进菜单栏，可以配上图标或小图表，也可以只看数字。

只看读数无需安装风扇控制服务。能读到哪些温度、功耗和转速数据，取决于 Mac 机型。具体采集方式见[数据源说明](docs/DATA_SOURCE_AUDIT.md)。

## 哪些信息值得常看

| 位置 | 可以看到什么 |
| --- | --- |
| 菜单栏 | 可同时显示风扇转速、整机功耗、温度和网速中的一项或多项。温度取 CPU 和 GPU 中较高的可用读数。有多个风扇时，可以看最高、最低或平均转速。 |
| 面板 | 对照 CPU、GPU、SSD 和电池的温度变化。下方的 CPU、内存、GPU、网络、存储和电源区块可以拖动排序，不常看的在「显示」里隐藏。 |
| 通知 | 在「提醒」里设置 CPU 占用率、CPU 温度、内存使用率和启动卷使用率的阈值。读数连续 30 秒达到或超过阈值才会通知，还可以开启提示音和每 5 分钟重复提醒。 |

在「通用」里可以切换浅色或深色外观、选择英语或简体中文、开启登录时启动，或把刷新间隔设为 0.3 到 5 秒。关掉实时显示读数的窗口后，PowerDeck 会放慢常规采样。

设置页的强调色跟随 macOS。风扇转速条在深色模式下为柔白色，浅色模式下为深灰色。填充显示实测转速，手动模式下的小竖条表示目标。

在「通用 → 外观 → 字体」里选择 Mac 上已安装的文字字体，菜单栏读数、面板和设置页会一起切换。选「系统字体」即可恢复默认。macOS 的系统菜单和对话框保留系统字体。

## 想自己调节风扇时

选「自动」就由 macOS 管理风扇。如果机型支持调速，在「设置 → 风扇」里安装控制服务即可自己调节。若 macOS 提示需要批准，请到「系统设置」的「登录项」里允许 PowerDeck。

更新后，如果已启用的旧服务拒绝连接，PowerDeck 会尝试自动重新注册一次。若仍提示「控制服务不可用」，可在「设置 → 风扇」里点「重新安装」。

- **按温度调速。** 在面板里选「安静」「均衡」或「强冷」。想让风扇早一点加速，可以在「风扇」设置里拖动曲线上的控制点，也可以新建一个自定义预设。
- **手动调速。** 选「手动」后直接拖动上方转速条，风扇名称旁会显示目标百分比，松手后生效。三个短刻度分别标出 25%、50%、75%，仍可按 1% 调节，0% 对应最低转速。点两条之间的锁切换联动。锁上时一起调，解锁后分开调，再次联动时沿用左侧百分比。在「设置 → 风扇 → 交还 macOS」中选择 15 分钟、30 分钟、1 小时或「不自动交还」。

即使把面板刷新间隔设为 5 秒，PowerDeck 仍会约每 2 秒根据当前温度和预设曲线计算一次目标转速。

## 数据存在本机

PowerDeck 无需账号，不收集使用统计。设置保存在 macOS 偏好设置里。为方便重启后接着看图表，PowerDeck 约每分钟保存一次最近一小时的温度和风扇转速记录，退出时有变化会再保存。文件位于 `~/Library/Application Support/local.powerdeck.app/thermal-history.json`。

在「设置 → 关于」里选择「导出诊断信息」，可以把文本文件存到指定位置。分享前请先检查内容，里面有电脑名称、应用和系统版本、处理器架构、CPU 与内存使用率、已挂载卷数和导出时间。

## 构建与测试

PowerDeck 使用 AppKit 和 Core Animation，读数、按钮反馈、分段切换和内容展开收起使用 SwiftUI 原生动画。这些过渡遵循 macOS 的「减少动态效果」设置。使用 Xcode 26.6 或更新版本构建。

以下命令用于本地无签名构建。风扇控制服务需要应用和服务使用同一开发团队签名。请勿同时使用多个应用接管风扇。

```sh
git clone https://github.com/SUMKINGKUNWU/PowerDeck.git
cd PowerDeck
xcodebuild -project Fanito.xcodeproj -scheme Fanito -configuration Debug \
  -derivedDataPath "$PWD/DerivedData" CODE_SIGNING_ALLOWED=NO build
```

要运行 Debug 版，先退出已打开的 PowerDeck，再执行 `open DerivedData/Build/Products/Debug/PowerDeck.app`。

```sh
xcodebuild test -project Fanito.xcodeproj -scheme Fanito -destination 'platform=macOS' \
  -derivedDataPath "$PWD/DerivedData" CODE_SIGNING_ALLOWED=NO -enableCodeCoverage YES
scripts/test-helper-shutdown.sh
```

控制器测试使用假服务和独立的偏好域。控制服务测试用内存中的假驱动验证转速限制、回滚、断连、睡眠和退出，不改动真实硬件设置。

[功能分析](docs/FEATURE_ANALYSIS.md) · [关键行为覆盖清单](docs/testing/关键行为覆盖.md) · [上游发版流程](docs/RELEASING.md)

## 设计稿

- [六区点击弹层 · v1.1 设计说明](design/system-block-popover/README.md) — 点击六个系统区块查看按进程占用树图；交互与树图参考 [Peek](https://github.com/athlan20/peek)。
