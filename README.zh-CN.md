<p align="center"><img src="docs/assets/icon-512.png" width="96" alt="PowerDeck"></p>

# PowerDeck

[English](README.md) · [开发说明](docs/POWERDECK.md) · [数据来源](docs/DATA_SOURCE_AUDIT.md)

PowerDeck 是 macOS 15 及以上的菜单栏工具，用于查看整机功耗、温度、风扇转速、系统负载和网速。

PowerDeck 基于 [Seaony/Fanito](https://github.com/Seaony/Fanito)，感谢原作者和贡献者。上游未声明开源许可证。

六区占用树图的交互参考了 [Peek](https://github.com/athlan20/peek)。

## 主要功能

- 点击 CPU、内存、GPU、网络、存储或电源六个系统区块，打开对应的占用树图。
- 菜单栏可显示风扇转速、整机功耗、温度和网速中的一项或多项。
- 支持温度监控、风扇控制、提醒、外观和字体设置，可切换英文或简体中文。
- 10 款应用图标，浅色和深色外观。

## 构建与测试

需要 Xcode 26.6 或更新版本。

```sh
git clone https://github.com/SUMKINGKUNWU/PowerDeck.git
cd PowerDeck
xcodebuild -project Fanito.xcodeproj -scheme Fanito -configuration Debug \
  -derivedDataPath "$PWD/DerivedData" CODE_SIGNING_ALLOWED=NO build
open DerivedData/Build/Products/Debug/PowerDeck.app
```

```sh
xcodebuild test -project Fanito.xcodeproj -scheme Fanito -destination 'platform=macOS' \
  -derivedDataPath "$PWD/DerivedData" CODE_SIGNING_ALLOWED=NO
scripts/test-helper-shutdown.sh
```

详见[开发说明](docs/POWERDECK.md)、[数据来源](docs/DATA_SOURCE_AUDIT.md)、[功能分析](docs/FEATURE_ANALYSIS.md)和[关键行为覆盖清单](docs/testing/关键行为覆盖.md)。
