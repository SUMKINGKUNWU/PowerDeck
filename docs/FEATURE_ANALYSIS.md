# Fanito 功能分析

按 2026-12-15 的仓库源码核对，基线为 `77bd316`。Fanito 是面向 macOS 15 及以上的菜单栏应用，发布版支持 Apple 芯片和 Intel 芯片。用户可以对照近期温度、风扇转速和系统负载，在具备相应硬件能力时接管风扇。监控无需安装控制服务，实际能取得的读数和能否调速取决于机型和系统。 [工程配置](../Fanito.xcodeproj/project.pbxproj) · [项目说明](../README.zh-CN.md)

## 功能入口

| 入口 | 功能与默认行为 | 实现 |
| --- | --- | --- |
| 菜单栏 | 默认显示风扇图标和最快风扇的实际转速。主指标可改为整机功耗或 CPU 与 GPU 中较高的可用温度。转速可取最快、平均或最慢，样式可选图标加数值、小图表加数值或仅数值。 | [显示设置](../Fanito/Views/Settings/DisplaySettings.swift) · [菜单栏读数](../Fanito/Views/Components/MenuBarStatusLabel.swift) |
| 菜单栏面板 | 逐台查看风扇实际转速、转速范围和可用的目标转速，切换控制模式。对照 CPU、GPU、SSD、电池的温度曲线和风扇转速柱状图，可选最近 10 分钟、30 分钟或 1 小时。悬停显示对应时间段的读数。 | [面板](../Fanito/ContentView.swift) · [风扇区](../Fanito/Views/Panel/FanControlSection.swift) · [温度图](../Fanito/Views/Panel/TemperatureSection.swift) |
| 系统区块 | CPU、内存、GPU、网络、存储和电源默认都显示。可在面板里拖动排序，在「显示」中隐藏。面板底部还显示 Mac 自上次开机以来的运行时间。 | [系统区块](../Fanito/Views/Panel/SystemSection.swift) · [面板底栏](../Fanito/Views/Panel/PanelChrome.swift) |
| 设置 → 风扇 | 安装或重新安装控制服务、编辑调速预设、设置手动调速的交还时限和启动时的恢复策略。 | [风扇设置](../Fanito/Views/Settings/FanSettings.swift) |
| 设置 → 提醒 | 对 CPU 占用率、内存使用率、启动卷使用率和 CPU 温度发出 macOS 通知。默认关闭，开启时请求通知权限。可开关提示音和重复提醒。 | [提醒设置](../Fanito/Views/Settings/AlertSettings.swift) · [提醒判定](../Fanito/Services/AlertMonitor.swift) |
| 设置 → 通用 | 外观默认跟随系统，可切换浅色或深色。语言可选英语、简体中文，默认英语。可开启登录时启动和 Dock 图标，采样档位为 0.3、0.5、1、2、5 秒，默认 0.5 秒。 | [通用设置](../Fanito/Views/Settings/GeneralSettings.swift) |
| 设置 → 关于 | 查看应用与系统版本、检查更新、导出诊断文本、退出。面板标题栏也可检查更新，有新版本时显示版本号。 | [关于页](../Fanito/Views/Settings/AboutSettings.swift) · [更新控制器](../Fanito/Services/UpdateController.swift) |

在面板按 `⌘R` 可发起刷新，按 `⌘,` 打开设置。 [应用入口](../Fanito/FanitoApp.swift)

## 风扇控制

| 模式 | 生效行为 |
| --- | --- |
| 自动 | 由 macOS 管理风扇。如果 Fanito 已接管，选择「自动」会发起交还，面板根据硬件确认结果显示状态。 |
| 预设 | 内置「安静」「均衡」「强冷」，出厂曲线都取 CPU 与 GPU 中较高的可用温度，各自可编辑。曲线来源可选 CPU、GPU、两者中较高值、SSD 或电池，视当前读数而定。曲线支持 2–8 个温度控制点，范围为 30–100°C。当前允许新建 1 个自定义预设，旧版本已有的多个预设仍可使用。 |
| 手动 | 可同步或分别设定各风扇速度。0% 和 100% 分别对应各风扇自身的最低和最高转速，0% 时风扇仍可能转动。可选 15 分钟、30 分钟、1 小时或无倒计时，默认 1 小时。倒计时从硬件确认接管后开始，睡眠期间暂停。 |

[控制器](../Fanito/Services/FanController.swift) · [预设与兼容规则](../Fanito/Models/FanControl/CoolingPreset.swift) · [温度来源与曲线](../Fanito/Models/FanControl/FanCurve.swift)

- **接管条件。** 控制服务通过 macOS 注册，系统要求批准时可前往「登录项」。服务就绪并取得完整风扇读数后才能接管，预设还需要对应的有效温度。启动默认恢复上次模式，可改成启动时交还 macOS。服务就绪和实际写入成功是两个阶段，面板会分别反映等待和生效状态。 [服务管理](../Fanito/Services/FanServiceManager.swift) · [控制器](../Fanito/Services/FanController.swift)
- **调速节奏。** 预设约每 2 秒评估一次，日常调整受步长、降速滞后等规则约束。预设连续约 30 秒缺少有效控制温度，或接管期间持续缺少完整风扇读数时，会请求交还 macOS。睡眠前服务尝试交还，完整唤醒后预设等待新读数再接管。 [采样与数据源](DATA_SOURCE_AUDIT.md) · [控制器](../Fanito/Services/FanController.swift)
- **写入与交还。** App 通过 XPC 向特权后台服务发送目标，服务确认批次覆盖全部风扇，并按每台风扇的硬件范围限幅。批次部分失败时服务尝试整批回滚。正常退出会发起交还，控制连接断开时服务也会尝试交还。硬件读回确认后才能报告交还成功，失败时应用可继续重试。 [控制服务](../FanitoHelper/FanitoHelperService.swift) · [硬件驱动](../FanitoHelper/FanHardwareDriver.swift) · [控制器](../Fanito/Services/FanController.swift)

## 采样、历史和本机数据

- **采样与显示。** `SystemSampler` 采集系统读数，`SystemMonitor` 管理刷新和历史，并将数据交给界面、提醒和风扇控制器。后台常规采样间隔至少 2 秒，部分温度和设备指标按独立节奏读取。只有温控补采时，读数可用于控制和温度提醒，面板历史按常规采样更新。 [采样器](../Fanito/Services/SystemSampler.swift) · [监控调度](../Fanito/Services/SystemMonitor.swift) · [数据源与缓存口径](DATA_SOURCE_AUDIT.md)
- **历史口径。** 温度与风扇数据按 5 秒归并，保留各字段最新的可用值和所有温度来源中的一个总峰值。图上的线条和悬停读数按横轴区间取平均，标题峰值取所选时间范围内的最高记录。GPU 利用率、网络、磁盘读写与整机功耗的近期历史只保留在内存。 [监控调度](../Fanito/Services/SystemMonitor.swift) · [图表聚合](../Fanito/Views/Panel/TemperatureSection.swift)
- **通知口径。** CPU 占用率、内存使用率、启动卷使用率和 CPU 温度的默认阈值分别为 85%、90%、90% 和 80°C。读数持续达到或超过阈值至少 30 秒才触发，CPU 温度和启动卷须有新采样确认。启用重复提醒后，同一指标持续超限时相邻两次通知至少间隔 5 分钟。 [提醒判定](../Fanito/Services/AlertMonitor.swift)
- **保留与导出。** 偏好和风扇预设保存在 `UserDefaults`。温度和风扇历史约每分钟写入本机 `Application Support` 下的 `com.seaony.Fanito/thermal-history.json`，正常退出时保存未写入的变化，重启载入最近一小时。导出诊断时由用户选择文本文件位置，内容包含电脑名称、版本与架构、CPU 与内存使用率、已挂载卷数量和导出时间。 [偏好键](../Fanito/Models/AppPreferences.swift) · [历史保存](../Fanito/Services/SystemMonitor.swift) · [诊断导出](../Fanito/Views/Settings/AboutSettings.swift)
- **在线更新。** 发布配置使用 Sparkle 从 GitHub Releases 检查和下载更新。应用需要有效的订阅源和 Sparkle 公钥才能启用更新，发布配置的自动检查间隔为一天。 [更新控制器](../Fanito/Services/UpdateController.swift) · [应用配置](../Fanito/Info.plist)

## 核对发现与验证范围

- 风扇设置页提示写入失败时会「立即」交还。驱动会在部分写入失败后尝试回滚，控制器会按请求类型决定后续动作。用户直接切换模式或修改目标失败时会发起交还，预设周期写入和恢复流程允许有限重试。交还成功取决于硬件确认。 [设置页文案](../Fanito/Views/Settings/FanSettings.swift#L52-L55) · [写入策略](../Fanito/Services/FanController.swift#L743-L758) · [失败处理](../Fanito/Services/FanController.swift#L1090-L1192)
- 数据源审计原先描述为按传感器分别保留峰值。源码只存一个跨传感器总峰值，已同步修正审计中的历史口径。 [历史数据生成](../Fanito/Services/SystemMonitor.swift#L285-L325) · [数据源审计](DATA_SOURCE_AUDIT.md#3-菜单栏历史与提醒)
- 仓库已有测试场景覆盖启动恢复、曲线计算、缺温、服务断连、睡眠与交还，以及历史与提醒边界。本次为源码核对。实际硬件响应、系统授权、通知投递、在线更新和界面表现需要在对应环境验收。 [关键行为覆盖清单](testing/关键行为覆盖.md)
