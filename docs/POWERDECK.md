# PowerDeck（电源台）

[PowerDeck](https://github.com/SUMKINGKUNWU/PowerDeck) 派生自 [Seaony/Fanito](https://github.com/Seaony/Fanito)，保留上游 Git 历史。当前版本新增按 M4 Pro 实测的 SMC 温度采样、SSD 读取后释放连接和图标切换。可在「设置 → 显示」中选择整机功耗，在面板「电源」区块查看适配器输入、整机负载和电池充放电情况。详见[数据来源](DATA_SOURCE_AUDIT.md)。

## M4 Pro 温度键表（按本机实测）

`SystemSampler` 的 M4 SMC 温度键表是按 **Apple M4 Pro（Mac16,7，14 核 CPU、20 核 GPU）** 在 macOS 26.7.3 上实测选出的，不是 Apple 公布的通用表，也没有验证过整个 M4 系列。只有 HID 路径拿不到 CPU 或 GPU 温度时才会用 SMC 补读，并按 10–110°C 的有效值求平均。

- CPU（16 个）：`Tex0`–`Tex3`、`Tpx0`–`Tpx5`、`Tpx8`–`TpxD`。这些是聚合键：每个 `Tpx`/`Tex` 读取的是某一小组 Tp/Te 核温度里最热的一个，不能和核心一一对应。
- GPU（22 个）：`Tg04`、`Tg05`、`Tg0K`、`Tg0L`、`Tg0R`、`Tg0S`、`Tg0X`、`Tg0Y`、`Tg0d`、`Tg0e`、`Tg0j`、`Tg0k`、`Tg0y`、`Tg0z`、`Tg1E`、`Tg1F`、`Tg1U`、`Tg1V`、`Tg1c`、`Tg1d`、`Tg1k`、`Tg1l`。这 22 个键中有 11 对读数相同，仍按全组平均。

实现入口：[SystemSampler.swift 的 `m4CPUKeyCodes` / `m4GPUKeyCodes`](../Fanito/Services/SystemSampler.swift#L93-L103) 和 [`smcTemperatureKeys(forChip:)`](../Fanito/Services/SystemSampler.swift#L1007-L1011)。匹配目前只按芯片名包含 `M4` 判断：若另一台 M4 型号的读数不对，不要继续套用这张表，请按下面的方法另配。

### 其他型号如何调整

1. 先确认芯片：`sysctl -n machdep.cpu.brand_string`、`sysctl -n hw.model`。商品名相同不等同于同一颗芯片，M4、M4 Pro、M4 Max 的核数和 GPU 不同。
2. 在这台机器上列出 AppleSMC 的 `T*` 温度键和稳定读数（本机是 322 个 `T*` 键，310 个可读），分别看空闲与有负载时的值。`averageSMCTemperatures` 只收 10–110°C，能过滤 0、负数和明显超限的键；还要确认键值随负载有合理变化。`SMCSensorReader` 可作读取入口。
3. 按 CPU / GPU 分组另建键表（新数组），不要改已验证的 M4 Pro 键表。在 `SystemSampler.smcTemperatureKeys(forChip:)` 里加更具体、排在前面的分支（例如先判 `M4 Max`，最后才是 M4 的宽泛匹配）。当前 `contains("M4")` 会让所有名字含 M4 的型号都走 M4 Pro 表：若打算支持同系列其他型号，请先收紧或分开这个条件。M3 的 `m3CPUKeyCodes` / `m3GPUKeyCodes` 是上游原有实现，可作格式示例。
4. 平均时别把原始核心键和同一组聚合键都放进去（会重复计权）；CPU 的 Tpx/Tex 是「组内最热」聚合，不是单核心。加一条类似 `PerformanceOptimizationTests.testM4ChipSelectsM4SMCTemperatureKeys` 的断言（核对键数、示例键和未匹配型号返回 nil），然后按 README 的构建与测试步骤验证。

## 同步 Fanito 源码

首次公开提交基于上游 [71268e8](https://github.com/Seaony/Fanito/commit/71268e8c3ed0565f43908639eae62c3db3b265c8)。克隆 PowerDeck 后，`origin` 指向本仓库。首次同步前添加只读上游。

```bash
git remote add upstream https://github.com/Seaony/Fanito.git
git remote set-url --push upstream no-push://upstream
```

在 PowerDeck 仓库中获取并检查上游更新：

```bash
git fetch upstream
git log --oneline HEAD..upstream/master
```

希望引入这些提交时，先提交或暂存本地改动，再执行 `git merge upstream/master`。如有冲突，保留 PowerDeck 的应用标识、后台服务标识和更新源设置。

## 本地构建

Xcode 工程、Scheme 和源码路径沿用 Fanito 的命名，便于同步上游。Debug 产物为 `DerivedData/Build/Products/Debug/PowerDeck.app`。

```bash
xcodebuild -project Fanito.xcodeproj -scheme Fanito -configuration Debug \
  -derivedDataPath "$PWD/DerivedData" CODE_SIGNING_ALLOWED=NO build
```

上面的无签名构建用于本地监控和测试。要使用风扇控制服务，应用和服务需要同一开发团队签名。PowerDeck 的应用与控制服务标识分别为 `local.powerdeck.app` 和 `local.powerdeck.app.helper`，偏好、历史文件和服务注册按各自身份隔离。两个应用仍共享同一台 Mac 的物理风扇，调速时只用其中一个应用接管。PowerDeck 暂无独立安装包更新源，Sparkle 更新需要在未来发布时接入自己的订阅源和签名配置。
