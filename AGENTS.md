# AGENTS.md

## 项目概览

- PowerDeck 是从 Fanito 派生的 macOS 菜单栏应用，使用 SwiftUI 与 AppKit。程序入口是 `Fanito/FanitoMain.swift`，平时启动 `Fanito/FanitoApp.swift`，跑单元测试时只起空壳。
- 工程文件为 `Fanito.xcodeproj`，应用 Target 与主 Scheme 均为 `Fanito`。
- 当前 Swift 版本为 5.0，最低系统版本由工程中的 `MACOSX_DEPLOYMENT_TARGET` 定义。
- Swift Package 依赖包括 Sparkle。
- `Fanito/Models` 存放数据模型与偏好键，`Fanito/Services` 存放采样和系统服务，`Fanito/Views` 存放页面，`Fanito/Views/Components` 存放共用组件。
- PowerDeck 的构建产物、应用身份和 Git 上游说明见 `docs/POWERDECK.md`。

## 修改原则

- 修改前先搜索并完整阅读最相近的现有实现，复用现有组件、颜色、动画、布局和状态管理方式。
- 只修改当前需求直接涉及的代码；禁止顺手重构、格式化无关文件或增加未要求的机制。
- 涉及首页卡片时，优先复用 `DashboardGrid.swift`、`SummaryView.swift` 和 `Motion.swift` 中的布局与动画基线。
- 保留现有 `PreferenceKey`、`UserDefaults` 和 `@AppStorage` 的持久化兼容性；需要改变已保存数据结构时必须明确处理迁移。
- 不得把密钥、令牌、证书、签名材料或本机凭据写入仓库。
- 未经用户在当前任务中明确允许，不得 commit、push、创建分支或使用 Git worktree。
- 未经用户明确允许，不得使用浏览器控制或 Computer Use 做界面操作和视觉验收。

## 构建与验证

- 每次新增关键功能或修复 Bug 时，根据回归风险和现有测试覆盖情况判断是否需要补测。需要时同步新增或完善单元测试，验证关键行为或复现原问题。已有测试足够或新增用例没有实际验证价值时，可以不加，不为凑覆盖率写测试。
- 单元测试在 `FanitoTests` Target，挂在 App 上跑；跑测试时 App 只起空壳，不建风扇控制器、不连控制服务。代码修改后至少执行差异检查、Debug 构建和单元测试：

```bash
git diff --check
xcodebuild -project Fanito.xcodeproj -scheme Fanito -configuration Debug -derivedDataPath "$PWD/DerivedData" build
xcodebuild test -project Fanito.xcodeproj -scheme Fanito -destination 'platform=macOS' -derivedDataPath "$PWD/DerivedData"
```

- 控制器测试用 `FanitoTests/Support` 里的假服务和测试专用的偏好域，不得连真实控制服务、写用户的偏好或碰风扇。
- 风扇控制的审查意见要先写成会失败的测试再修。
- 构建失败时必须保留当前运行实例，并先报告或修复构建错误，不得启动失败或过期的产物。

## 运行最新版

- 每次完成代码修改并验证构建成功后，关闭正在运行的旧 PowerDeck 实例，再启动刚构建的 `$PWD/DerivedData/Build/Products/Debug/PowerDeck.app`。
- 终止进程前通过完整可执行文件路径确认 PID，只关闭 PowerDeck 实例。
- 启动后再次检查进程列表，确保只运行一个来自项目内 Debug 构建目录的 PowerDeck 实例。
- 仅文档变更不要求重新构建或重启应用。

## 发布版本

- `docs/RELEASING.md` 记录的是上游 Fanito 的流程。PowerDeck 的独立发布需要先配置自己的远程、签名和更新源。
- 发布配置未就绪时，`scripts/release-config.sh` 会退出，避免沿用 Fanito 的配置。
