# MagicIndicator examples

[中文操作说明](#启动) · [Package guide](https://github.com/TooWhiteT/flutter_magic_indicator#tab-bar)

Run these commands from the repository root. The app uses the local package via `path: ../`.

```sh
cd example
flutter pub get
flutter run
```

The gallery has eight demos. Choose **fixed tab** to see the four styles on the package page. Tap **NOUGAT** or swipe across the page below the tabs. All four rows share one `DefaultTabController`.

Choose **scrollable tab** to compare nine styles while swiping, **tab with badge view** to compare badge dismissal rules, or **custom navigator** to try page dots. The source for these examples lives in [`example/lib/demo`](https://github.com/TooWhiteT/flutter_magic_indicator/tree/main/example/lib/demo).

## 交互示例

这个应用通过 `pubspec.yaml` 中的 `path: ../` 引用上一级组件包。修改组件后可在这里直接验证。运行时请保留应用与组件库的相对目录结构。

## 启动

从组件库根目录执行以下命令。后文的路径和命令均相对于 `example/`。

```sh
cd example
flutter pub get
flutter run
```

要体验首页动图中的效果，请打开 **fixed tab**，点击 NOUGAT 或左右滑动下方内容区，观察四行导航如何同步切换。

主菜单保留原版英文名称。Android 上使用系统返回键回目录。可滚动标题与下面的内容区分别响应横向拖动，拖动内容才会翻页。

| 菜单 | 导航行数 | 可以体验的行为 |
| --- | ---: | --- |
| scrollable tab | 9 | 依次为双色裁切、定宽短线、文字等宽线、整项线、橙色伸缩线、贝塞尔圆点、阈值换色、圆角背景、三角形。第 2、8、9 行在松手开始翻页时直接换色，点击任意一行可联动其他八行。 |
| fixed tab | 4 | 居中分隔线、按 2 / 1.2 / 1 分配宽度、描边胶囊、独立回弹短线。 |
| dynamic tab | 1 | 点 RANDOM PAGE 将页数改为 1 到 11 的随机值，保留有效选中索引，短暂提示页数。 |
| no tab, only indicator | 2 | 在内容区左右拖动，观察上方进度线和倒三角。 |
| work with fragment container | 1 | 从 NOUGAT 开始，点击标题立即换内容，胶囊用 150 毫秒切换。用 `IndexedStack` 保留各页状态。 |
| tab with badge view | 4 | 第一行数字和红点需点击对应标题才消除，第二行红点在滑动选中后也会消除。 |
| load custom layout | 1 | 底部图文标题，图标随手势缩放，文字随选中状态变色。 |
| custom navigator | 3 | 第一排随拖动变色缩放，第三排跟手平移。第二排在拖动时保持原位，松手开始吸附就跳至目标页，轻拖回弹则不切换。三排均支持点击。 |

## 阅读源码

| 文件 | 关注点 |
| --- | --- |
| `lib/main.dart` | 启动示例应用 |
| `lib/demo/app.dart` | `MagicIndicatorDemo`、应用主题和输入设备配置 |
| `lib/demo/gallery.dart` | 菜单、控制器与内容区 |
| `lib/demo/scrollable.dart` | 九行滚动示例，每行均可独立提取 |
| `lib/demo/fixed.dart` | 固定宽度、权重、角标、胶囊和回弹 |
| `lib/demo/other.dart` | 动态页数、纯指示器、非滑动容器、自定义标题及圆点 |
| `test/gallery_test.dart` | 八个示例的交互和布局测试 |
| `benchmark/scenes.dart` | 性能测试场景 |

## 测试与构建

```sh
flutter test
flutter build apk --debug
```

Android 调试包位于 `build/app/outputs/flutter-apk/app-debug.apk`。如需同时验证父级组件包，请在组件库根目录运行 `dart tool/check.dart`。

## 真机性能测试

```sh
flutter run --profile -t benchmark/profile.dart
```

在真机前台运行约 10 秒。测试依次驱动示例中的九行导航、99 个自定义标题和 60 个随容器宽度重新排版的文本标题。每个场景运行 3 秒，按帧时间戳提取最后 2 秒。控制台输出 `MI_PROFILE` JSON 和结束标志 `MI_DONE`，不需要额外依赖。测试只用于对比组件开销，独立于 `lib/main.dart` 的应用入口。

- `displayHz` 为设备实际报告的显示刷新率。`medianIntervalMs` 是相邻垂直同步时间戳间隔的中位数，可用于核对采样节奏。
- `uiP50`、`uiP90` 和 `rasterP50`、`rasterP90` 分别是 UI 线程与光栅线程的第 50 和第 90 百分位耗时，单位为毫秒。
- `overBudget` 统计任一线程耗时超过 1000 / 刷新率毫秒的帧数。同一帧最多计一次。它不能直接代表设备实际掉帧数。

`benchmark/README.md` 和 `benchmark/mi10-profile.json` 保留了此前在小米 10 上的对照结果。重新测量时请记录设备、刷新率和构建模式，方便区分不同环境的结果。

## 还原基准与许可

比对基准为上游 AndroidX 源码 `fe22c7d`。仓库自带的旧 `demo.apk` 与源码存在差异，例如固定导航的第四行。这里按源码使用独立回弹的定宽短线。Android 的文字栅格化、阴影、滑动阈值与 Flutter 有差异，不同设备、渲染后端和字体设置下可能出现细微偏移。动态页数提示由 Flutter 控件模拟。高度不足时导航区可纵向滚动，以便访问所有行。

原始实现、示例与图标来自 hackware1993/MagicIndicator。许可与版权声明见 `../LICENSE`。
