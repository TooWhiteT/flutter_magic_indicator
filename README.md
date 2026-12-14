# MagicIndicator for Flutter

用 Flutter 的控制器、手势、布局和 Canvas 实现 [hackware1993/MagicIndicator](https://github.com/hackware1993/MagicIndicator/tree/fe22c7dc45444312bf1e8c71d1ced8e7c1aa3c9c) 的导航栏与交互示例。支持可滚动和等宽标题、角标、圆点导航与自定义绘制。

根目录是可复用的 Flutter package，唯一的公开导入入口为 `package:flutter_magic_indicator/flutter_magic_indicator.dart`。`example/` 是独立的 Flutter 应用，通过 `path: ../` 使用当前源码。示例页面、图片、平台工程和真机基准都在应用内，业务项目只需依赖根包。

## 运行示例

在仓库根目录执行以下命令即可打开八个交互示例。项目使用 Flutter 3.50.3、Dart 3.14.3 验证，Material 组件来自 `material_ui`。

```sh
cd example
flutter pub get
flutter run
```

菜单、源码位置和手势说明见 `example/README.md`。在 VS Code 中打开根目录，也可选择“MagicIndicator 示例”启动。原来从根目录运行应用的脚本需将工作目录切换到 `example/`。

## 在另一个 Flutter 工程中使用

在业务工程的 `pubspec.yaml` 中通过 Git 标签引用 `1.0.0`，然后执行 `flutter pub get`。若项目已依赖 `material_ui`，保留现有兼容版本即可。

```yaml
dependencies:
  flutter:
    sdk: flutter
  material_ui: ^1.1.0
  flutter_magic_indicator:
    git:
      url: https://github.com/TooWhiteT/flutter_magic_indicator.git
      ref: '1.0.0'
```

本地联调时，如果两个工程位于同一目录，可将上述 `flutter_magic_indicator` 依赖改为本地路径。

```yaml
dependencies:
  flutter_magic_indicator:
    path: ../flutter_magic_indicator
```

下面的页面可以直接放到 `MaterialApp.home`。标题数、内容页数和 `DefaultTabController.length` 必须一致。

```dart
import 'package:flutter_magic_indicator/flutter_magic_indicator.dart';
import 'package:material_ui/material_ui.dart';

class ChannelPage extends StatelessWidget {
  const ChannelPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const DefaultTabController(
      length: 3,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              MagicIndicator(
                navigator: CommonNavigator(
                  adjustMode: true,
                  titles: [
                    MagicTitle('关注', transition: TitleTransition.scale),
                    MagicTitle('推荐', transition: TitleTransition.scale),
                    MagicTitle('最新', transition: TitleTransition.scale),
                  ],
                  indicator: LinePagerIndicator(
                    mode: LineMode.wrapContent,
                    colors: [Color(0xffe94220)],
                    roundRadius: 1.5,
                    startCurve: PowerCurve(1),
                    endCurve: PowerCurve(1.6, decelerate: true),
                  ),
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    Center(child: Text('关注内容')),
                    Center(child: Text('推荐内容')),
                    Center(child: Text('最新内容')),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

## 选择控制器

| 使用方式 | 配置 | 交互约定 |
| --- | --- | --- |
| `DefaultTabController` | 不传控制器 | 自动读取上层控制器。与 `TabBarView` 共用即可。 |
| `TabController` | `controller: tabs` | 使用 `material_ui` 的控制器。多个导航栏可共用一个实例，也能与 `IndexedStack` 配合。 |
| `PageController` | `pageController: pages` | 与一个 `PageView` 共用。初始位置取 `initialPage`，挂载后读取 `page`。 |
| 外部动画 | `animation: tabs.animation!, onTap: (i) => tabs.animateTo(i)` | 接受连续页码形式的 `ValueListenable<double>`，点击操作由外层实现。可用于其他来源的控制器。 |

三种显式位置源互斥。外部创建的控制器由外部释放。更换页数时同步替换标题和内容，使用新的控制器或更新 `DefaultTabController.length`。列表作为不可变输入传入。只要显示空行，传入 `CommonNavigator(titles: [])` 即可。

```dart
// 在 State 中持有 pages，页面销毁时调用 pages.dispose()。
final pages = PageController(initialPage: 1);

Widget buildPager() => Column(
  children: [
    MagicIndicator(
      pageController: pages,
      navigator: const CircleNavigator(itemCount: 3),
    ),
    Expanded(
      child: PageView(
        controller: pages,
        children: const [Text('一'), Text('二'), Text('三')],
      ),
    ),
  ],
);
```

## 参数与扩展点

尺寸使用逻辑像素，索引从 0 开始。`lib/src` 下每个公开配置项都带有中文 Dartdoc。将光标悬停在参数名上可查看单位、默认行为和生效条件。

- **选中与滚动**　`onTap` 包含重复点击，`onSelected` 只在逻辑索引变更时发出，`onScrolled` 提供逐帧的 `MagicPosition`。例如点击第 4 个标题时，`selectedIndex` 可以立即为 3，`page` 仍在前往 3 的途中。`MagicTitleListener` 还提供单个标题的选中、取消、进入和离开回调。
- **动画**　`tapDuration` 和 `tapCurve` 控制点击切换。`selectionDuration` 为零时跟手，传非零值会单独播放选中动画，可以配合 `MagicOvershootCurve` 回弹。`skimOver` 决定跨页点击时途经标题是否展示进入过程。
- **布局**　`CommonNavigator` 默认按标题实际宽度滚动。`adjustMode: true` 按 `weight` 分配剩余宽度。`shrinkWrap` 适合居中的分段控件。`scrollPivotX` 取 0 到 1，`centerEdges` 给两端留出居中空间。`followTouch` 控制标题栏跟随，`indicatorOnTop` 控制绘制层级。
- **标题**　`TitleTransition` 提供 `simple`、`color`、`scale`、`clip` 和 `flip`。`MagicTitle.custom` 的 `contentSize` 用于测宽和内容锚点计算，`builder` 收到的 `progress` 从 0 到 1。`MagicTitle.empty` 适合只显示轨道的场景。
- **角标**　`MagicBadge` 的 `x` 和 `y` 分别有 7 个锚点。`offset` 相对角标左上角偏移。`dismiss` 可选选中消除、点击消除、始终显示。相同标题收到新消息时更换 `id`，可重新展示已消除的角标。
- **绘制**　`LineMode.matchEdge` 包括标题内边距，`wrapContent` 使用内容框，`exactly` 使用指定线宽。`xOffset` 对前两种模式生效。`yOffset` 从底边向上算。`startCurve` 与 `endCurve` 可分别控制两端。
- **自定义**　`LinePagerIndicator`、`WrapPagerIndicator`、`BezierPagerIndicator`、`TriangularPagerIndicator`、`DotPagerIndicator` 可直接使用。`TestPagerIndicator` 标记测量框。`CommonPagerIndicator.draw` 提供目标矩形，复杂图形可继承 `PagerIndicator`。替换整行导航时继承 `MagicNavigator`，参考 `CircleNavigator` 和 `ScaleCircleNavigator`。

## 标题更新和测量缓存

`MagicIndicator` 与 `TabBarView` 共用控制器和 `ScrollNotificationObserver`（通常由 `Scaffold` 提供）时，在松手开始吸附的第一帧选中目标页。`TitleTransition.simple` 的文字颜色、使用 `isSelected` 的自定义标题和不跟手的圆点同步切换。轻拖回弹保持原选中项，点击立即切换。`onSelected` 可能早于 `TabController.index` 变更，回调中请使用传入的索引。收不到分页通知时仍按控制器索引更新。

颜色渐变、缩放、双色裁切和跟手指示器仍使用连续页码 `page`。例如从 `DONUT` 滑向 `ECLAIR` 时，`scrollable tab` 的第 2、8、9 行会在松手翻页时直接换色，指示器会随页面继续移动到终点。

普通滑动在同一对相邻页内进行时，每行只通知这两项。跨页或中断动画时，还会通知上一帧相邻项和新旧选中项，保证旧标题复位。普通进度变化只重建标题内容，不重建外层手势和角标。各项的 `MagicTitleListener` 仍可收到进入、离开、选中和取消选中事件。

自定义标题建议优先读取 `state.progress`、`state.isSelected`、`state.enterPercent` 或 `state.leavePercent`。下面的缩放只依赖本项。

```dart
final news = MagicTitle.custom(
  contentSize: const Size(72, 36),
  semanticLabel: '资讯',
  builder: (context, state) => Center(
    child: Transform.scale(
      scale: .8 + .2 * state.progress,
      child: Text(state.isSelected ? '资讯 ✓' : '资讯'),
    ),
  ),
);
```

在 `builder` 内直接读取 `state.position`、`state.leftToRight` 或 `state.isEntering`，该项会自动接收整行的每一帧。若把状态传进子组件、嵌套的 `Builder` 或闭包，构建完成后才读取全局页码，需显式开启 `rebuildOnEveryFrame`。旧版中依赖这种延迟读取行为的标题，迁移时请检查这一项。

```dart
final status = MagicTitle.custom(
  contentSize: const Size(96, 36),
  rebuildOnEveryFrame: true,
  builder: (context, state) => Builder(
    builder: (_) => Text('进度 ${state.position.page.toStringAsFixed(2)}'),
  ),
);
```

每行只保留本次布局仍用到的文本尺寸，不长期持有 `TextPainter`。改变容器宽度或标题权重时，重新确定布局位置并复用文字测量结果。文字、排版样式、方向、语言环境、系统缩放或字体发生变化时重新测量。自定义标题直接使用传入的 `contentSize`。

## 圆点导航的绘制

`CircleNavigator` 和 `ScaleCircleNavigator` 沿用原有参数。`followTouch: true` 时绘制器直接监听连续页码，更新位置、半径和颜色。设为 `false` 时只订阅选中索引。选中时机与普通标题一致。读屏页码和增减操作随选中项更新，点击区域和画布在滑动期间保持同一实例。

每行圆点单独重绘，复用画笔和圆心坐标。尺寸变化时重新计算坐标。缩放导航仅对当前过渡区间的两个圆点计算曲线和颜色插值，其余圆点直接使用静止样式。

`test/circle_navigator_test.dart` 使用与示例相同的三种圆点导航模拟 60 次位置更新，检查画布和手势组件是否被替换，以及各行的重绘通知次数。它也覆盖了跨页中断、RTL、缩放点击、读屏操作和控制器切换。`example/benchmark/` 的真机测试覆盖标题导航，圆点测试在组件包内单独运行。

## 阅读源码

| 文件 | 关注点 |
| --- | --- |
| `lib/flutter_magic_indicator.dart` | 组件的统一导入入口 |
| `lib/src/magic_indicator.dart`、`motion.dart` | 绑定控制器、点击、事件、方向、回弹和插值 |
| `lib/src/common_navigator.dart`、`titles.dart` | 测宽、排版、自动滚动、文字动效、角标 |
| `lib/src/indicators.dart`、`circle_navigator.dart` | 各种绘制器、坐标外推及圆点交互 |
| `test/` | 组件行为、几何、性能和圆点绘制的回归测试 |
| `example/lib/main.dart`、`example/lib/demo/` | 应用入口、菜单和八个交互示例 |
| `example/test/gallery_test.dart` | 示例交互、动态页数、角标和不同屏幕尺寸的测试 |
| `example/benchmark/profile.dart` | 真机性能测试入口 |
| `tool/check.dart` | 统一检查组件包和示例 |

## 开发与验证

在组件库根目录运行。统一检查会获取依赖、检查格式、执行严格静态分析，再分别运行组件测试和示例测试。任一步出错都会返回非零退出码。已有完整的本地依赖缓存时，可使用 `dart tool/check.dart --offline`。

```sh
dart tool/check.dart
dart doc --validate-links
```

生成的组件 API 文档入口为 `doc/api/index.html`。单独运行测试时，在根目录执行 `flutter test` 可检查组件，在 `example/` 下执行同一命令可检查示例。

构建 Android 调试包或在真机上运行标题导航性能测试时，从组件库根目录进入示例工程。

```sh
cd example
flutter build apk --debug
flutter run --profile -t benchmark/profile.dart
```

性能指标和历史数据见 `example/benchmark/README.md`。基准程序通过独立入口运行，不参与普通示例启动。

## 还原基准与许可

比对基准为上游 AndroidX 源码 `fe22c7d`。仓库自带的旧 `demo.apk` 与源码存在差异，例如固定导航的第四行。这里按源码使用独立回弹的定宽短线。Android 的文字栅格化、阴影、滑动阈值与 Flutter 有差异，不同设备、渲染后端和字体设置下可能出现细微偏移。动态页数提示由 Flutter 控件模拟。高度不足时导航区可纵向滚动，以便访问所有行。

原始实现、示例与图标来自 hackware1993/MagicIndicator。许可与版权声明见 `LICENSE`。
