<p align="center"><img src="docs/assets/icon-512.png" width="96" alt="PowerDeck"></p>

# PowerDeck

[简体中文](README.zh-CN.md) · [Development notes](docs/POWERDECK.md) · [Data sources](docs/DATA_SOURCE_AUDIT.md)

PowerDeck is a macOS 15+ menu bar utility for monitoring power draw, temperatures, fan speeds, system load and network speed.

PowerDeck is based on [Seaony/Fanito](https://github.com/Seaony/Fanito). Thanks to the original author and contributors. Upstream declares no open-source license.

The six-block usage treemap interaction references [Peek](https://github.com/athlan20/peek).

## Highlights

- Click any of the six system blocks — CPU, memory, GPU, network, storage or power — to open its usage treemap.
- Choose one or more menu bar readings: fan speed, system power, temperature and network speed.
- Fan control, temperature monitoring, alerts, appearance and font settings in English or Simplified Chinese.
- Ten app icons, light and dark appearance.

## Build and test

Requires Xcode 26.6 or later.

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

See the [development notes](docs/POWERDECK.md), [data sources](docs/DATA_SOURCE_AUDIT.md), [feature analysis](docs/FEATURE_ANALYSIS.md) and [behavior checklist](docs/testing/关键行为覆盖.md).
