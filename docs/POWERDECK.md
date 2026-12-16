# PowerDeck（电源台）

[PowerDeck](https://github.com/SUMKINGKUNWU/PowerDeck) 派生自 [Seaony/Fanito](https://github.com/Seaony/Fanito)，保留上游 Git 历史。当前版本新增 M4 温度采样、SSD 读取后释放连接和图标切换。可在「设置 → 显示」中选择整机功耗，在面板「电源」区块查看适配器输入、整机负载和电池充放电情况。详见[数据来源](DATA_SOURCE_AUDIT.md)。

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
