# App 图标和 Logo

## 现在用的

- PowerDeck 默认使用暗色极光仪表盘。浅色与深色系统外观共用同一张 1024 × 1024 sRGB 满版原图，分别保存在 `正式资源/AppIcon-light-1024.png` 和 `正式资源/AppIcon-dark-1024.png`。
- 在「设置 → 通用 → 外观 → 应用图标」中可切换五款设计的深浅两版。选择保存在 `appIcon`，影响运行时 Dock、面板和关于页。Finder 使用应用包内的默认图标。缩略图与运行时图标来自 `Fanito/Assets.xcassets` 中的 `Deck*.imageset`。
- 工程用 Icon Composer 格式的 `Fanito/AppIcon.icon`：只有一个图层，默认外观用亮色图，深色外观（`image-name-specializations` 里的 `dark`）用暗色图，不开液态玻璃。macOS 26 以前的系统，由 Xcode 构建时从它自动生成普通图标。
- 换图时两处一起换：`正式资源/` 里的原图和 `Fanito/AppIcon.icon/Assets/` 里的图。可以用 Icon Composer 自带的 `ictool` 先渲染检查亮、暗外观：

```sh
"/Applications/Xcode.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool" Fanito/AppIcon.icon \
  --export-image --output-file /tmp/fanito-dark.png --platform macOS --rendition Dark --width 1024 --height 1024 --scale 1
```

- DMG 卷图标默认取 `正式资源/AppIcon-light-1024.png`（见 `scripts/dmg/dmg-settings.py`）。
- DMG 安装窗口背景还是按改名前旧图标的主色 `FD6A2C` 生成的，没有跟着新图标换。

## 抽卡记录

- 第1批（改名前，20 张，图和提示词在 `第1批/`）：当时选了 L3（会笑的仪表盘，橙到珊瑚红渐变底），改名 Fanito 后已换掉。
- Fanito logo（14 轮，候选没有进仓库）：
  - 液态玻璃、风扇加小动物、拟人形象几轮都被否：元素多、不干净，风扇和动物揉在一起显得怪。
  - 「macOS 工具图标质感」那轮的机箱风扇定下方向：冷暖配色、深夜蓝、带一点 3D。之后在这个风格里换造型，选中「厚边框小扇」。
  - 金属拉丝、香槟、深橙这类写实质感被否，logo 不是风扇渲染图。
  - 定稿前参考一款系统监控菜单栏工具图标的结构：去掉外框和 3D 倒角，整张是平底板加圆形开口；又嫌太平，加了外圈厚度、叶片体积和微凸的中心轴，5 种外圈里选了「透色玻璃圈」。
  - 之后嫌风扇太小、四周底板留得多：整个圆形风扇从占画布约 75% 放大到约 87%，每边留白从约 125px 缩到约 60px，其余不变，亮暗两张一起换。

对比图不进仓库，需要时重新生成：

```sh
swift ~/.agents/skills/icon-logo/scripts/contact-sheet.swift design/app-icon/第1批
```
