<p align="center"><img src="docs/assets/icon-512.png" width="96" alt="PowerDeck"></p>

# PowerDeck

[简体中文](README.zh-CN.md) · [Development notes](docs/POWERDECK.md) · [Data sources](docs/DATA_SOURCE_AUDIT.md)

PowerDeck is a menu bar utility for macOS 15 and later. Compare power draw, temperatures and fan speeds, and track battery charging and system load.

**Origin**  PowerDeck is derived from [Seaony/Fanito](https://github.com/Seaony/Fanito) at [71268e8](https://github.com/Seaony/Fanito/commit/71268e8c3ed0565f43908639eae62c3db3b265c8). Thanks to the original author and contributors. This fork retains upstream history. Upstream specifies no open-source license. This fork grants no additional rights to upstream code.

## Changes in PowerDeck

- On M4 Pro, read CPU and GPU temperatures from an SMC key table measured on that model when HID readings are unavailable. See the [developer notes](docs/POWERDECK.md) (in Chinese) for adapting other Mac models.
- Close the NVMe SMART connection after sampling to reduce contention. Another app holding the connection can still prevent SSD readings.
- Choose from ten icons in **Settings → General → App icon** for the Dock, panel and About page. Finder keeps the default dark gauge.
- Store preferences and history separately from Fanito. Build from source for now. PowerDeck has no configured update feed.

## Getting started

1. Follow [Build and test](#build-and-test) below. Look for PowerDeck in the menu bar. The Dock icon is off by default.
2. Click PowerDeck and choose **10 min**, **30 min** or **1 h**. Follow the temperature lines and fan speed bars over the same period. Hover over either chart for readings or press **⌘R** to refresh.
3. Click the gear or press **⌘,** to open **Settings → Display**. Pick one or more readings for the menu bar and choose an icon, a small graph or just the number.

Monitoring works without the fan control service. Temperature, power and fan speed readings vary by Mac. See [how PowerDeck measures them](docs/DATA_SOURCE_AUDIT.md) (in Chinese).

## What to keep in view

| Where | What you can see |
| --- | --- |
| Menu bar | Show one or more of fan speed, system power draw, temperature and network speed. Temperature uses the higher of the available CPU and GPU readings. On Macs with multiple fans, choose the fastest, slowest or average speed. |
| Panel | Compare CPU, GPU, SSD and battery temperatures. Drag the CPU, memory, GPU, network, storage and power blocks into place. Hide unused blocks in **Display**. |
| Notifications | In **Alerts**, set limits for CPU usage, CPU temperature, memory usage and startup disk usage. A reading must stay at or above its limit for 30 seconds. Sound and five-minute reminders are optional. |

In **General**, choose light or dark mode, switch between English and Simplified Chinese, launch at login or set the refresh interval from 0.3 to 5 seconds. PowerDeck slows routine sampling when live views are closed.

Settings use the macOS accent color. Fan speed bars appear soft white in dark mode and dark gray in light mode. The fill shows measured speed. In Manual mode, the vertical marker shows the target.

In **General → Appearance → Font**, choose an installed text font for the menu bar reading, panel and settings pages. Choose **System font** to return to the default. macOS menus and dialogs keep their system font.

## Fan control on supported Macs

Choose **Auto** to let macOS run the fans. To change fan speeds yourself, install the control service in **Settings → Fans**. If macOS requests approval, enable PowerDeck under **Login Items** in System Settings.

If the previous service is enabled but refuses the connection after an update, PowerDeck tries to register the new service once. If the service remains unavailable, click **Reinstall** in **Settings → Fans**.

- **Temperature curves.** Choose **Quiet**, **Balanced** or **Strong Cooling** in the panel. In **Fans**, drag points on a curve to change how quickly the fans speed up as temperatures rise. You can also create one custom preset.
- **Manual control.** Select Manual, drag a fan speed bar and release to apply the percentage shown beside the fan name. Ticks mark 25%, 50% and 75%, with 1% adjustments down to the fan’s minimum speed at 0%. Click the lock between the bars to switch between linked and independent adjustments. Closing the lock applies the left fan’s percentage to both. In **Settings → Fans → Hand back to macOS**, choose 15 minutes, 30 minutes, 1 hour or Never.

PowerDeck checks the active curve roughly every two seconds, even with a five-second panel refresh interval.

## What stays on your Mac

PowerDeck needs no account and collects no usage analytics. It stores preferences in macOS user defaults. To restore charts after a restart, it saves the last hour of temperature and fan readings about once a minute and on quit in `~/Library/Application Support/local.powerdeck.app/thermal-history.json`.

**Settings → About → Export diagnostics** saves a text file where you choose. Review it before sharing. It includes your computer name, app and macOS versions, processor architecture, CPU and memory usage, mounted volume count and export time.

## Build and test

Use Xcode 26.6 or later. PowerDeck uses AppKit and Core Animation, with native SwiftUI animations for numeric readings, button feedback, segment selection, and expanding or collapsing content. These transitions respect the macOS Reduce Motion setting.

These commands build an unsigned local copy. Fan control requires the app and helper to be signed by the same development team. Use only one fan controller at a time.

```sh
git clone https://github.com/SUMKINGKUNWU/PowerDeck.git
cd PowerDeck
xcodebuild -project Fanito.xcodeproj -scheme Fanito -configuration Debug \
  -derivedDataPath "$PWD/DerivedData" CODE_SIGNING_ALLOWED=NO build
```

Quit any running copy before launching the Debug build with `open DerivedData/Build/Products/Debug/PowerDeck.app`.

```sh
xcodebuild test -project Fanito.xcodeproj -scheme Fanito -destination 'platform=macOS' \
  -derivedDataPath "$PWD/DerivedData" CODE_SIGNING_ALLOWED=NO -enableCodeCoverage YES
scripts/test-helper-shutdown.sh
```

Controller tests use a fake service and isolated preferences. The helper suite uses an in-memory driver to test speed limits, rollback, disconnects, sleep and shutdown without changing hardware settings.

[Feature analysis](docs/FEATURE_ANALYSIS.md) · [Behavior checklist](docs/testing/关键行为覆盖.md) · [Upstream release guide](docs/RELEASING.md) (in Chinese)

## Design drafts

- [Six-block click popover · v1.1 design notes](design/system-block-popover/README.md) — click any of the six system blocks to see a per-process usage treemap; interaction and treemap reference [Peek](https://github.com/athlan20/peek).
