# MagicIndicator for Flutter

[![pub.dev](https://img.shields.io/pub/v/flutter_magic_indicator.svg)](https://pub.dev/packages/flutter_magic_indicator)
[![MIT 许可证](https://img.shields.io/badge/license-MIT-007c72.svg)](LICENSE)
[English](README.md)

用 `MagicIndicator` 给 `TabBarView` 或 `PageView` 添加可滚动标题、角标和分页圆点。多个导航栏可以共用一个控制器，点击任意一行或滑动页面，其他行会跟着切换。

![四行固定标题同步切换，展示按权重分配宽度、滑动胶囊和回弹短线](screenshots/fixed.gif)

本文中的动图均在小米 10 上实机录制。打开[示例应用](#运行示例)里的 **fixed tab**，即可体验上图的四种样式。

[快速上手](#快速上手) · [切换样式](#切换样式) · [圆点分页](#圆点分页) · [运行示例](#运行示例) · [选择控制器](#选择控制器) · [参数与扩展点](#参数与扩展点)

## 快速上手

下面用 `DefaultTabController` 把「关注、推荐、最新」三个标题和内容页连起来。点击标题可以切页，左右滑动内容时，标题会缩放，橙色下划线会跟着移动。

### 1. 添加依赖

项目需要同时满足 Dart `^3.13.7` 和 Flutter `>=3.47.0`。示例直接使用 [`material_ui`](https://pub.dev/packages/material_ui) 中的 Material 组件和标签控制器。在应用根目录执行以下命令。

```sh
flutter pub add flutter_magic_indicator material_ui
```

也可以将下面两项合并到 `pubspec.yaml` 已有的 `dependencies` 节点，再运行 `flutter pub get`。

```yaml
dependencies:
  flutter_magic_indicator: ^1.0.0
  material_ui: ^1.1.0
```

使用本地源码时，可直接[运行示例](#运行示例)，也可以按该节的说明配置本地路径依赖。

### 2. 运行第一个页面

在新项目中，把下面的完整代码放进 `lib/main.dart`，然后执行 `flutter run`。已有 `MaterialApp` 的项目可以复用 `ChannelPage`，用 `home: const ChannelPage()` 打开它。

```dart
import 'package:flutter_magic_indicator/flutter_magic_indicator.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const MaterialApp(home: ChannelPage()));

class ChannelPage extends StatelessWidget {
  const ChannelPage({super.key});

  @override
  Widget build(BuildContext context) {
    const channels = ['关注', '推荐', '最新'];
    const accent = Color(0xffe94220);

    return DefaultTabController(
      length: channels.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('发现'),
          bottom: MagicIndicator(
            onSelected: (index) => debugPrint('选中了${channels[index]}'),
            navigator: CommonNavigator(
              adjustMode: true, // 让三个标题等分可用宽度。
              titles: [
                for (final name in channels)
                  MagicTitle(name, transition: TitleTransition.scale),
              ],
              indicator: const LinePagerIndicator(
                mode: LineMode.wrapContent, // 下划线与文字等宽。
                colors: [accent],
                roundRadius: 1.5,
                startCurve: PowerCurve(1),
                endCurve: PowerCurve(1.6, decelerate: true),
              ),
            ),
          ),
        ),
        body: TabBarView(
          children: [
            for (final name in channels) Center(child: Text('${name}内容')),
          ],
        ),
      ),
    );
  }
}
```

试着点击「最新」，再向右滑回「推荐」。控制台会依次打印「选中了最新」和「选中了推荐」。`MagicIndicator` 和 `TabBarView` 自动共用上层的 `DefaultTabController`，无需在 `onSelected` 中再次调用 `animateTo`。

接入自己的页面时，按标题顺序替换 `TabBarView.children`，确保标题数、内容页数和 `DefaultTabController.length` 相同。若已有 `TabController`，给 `MagicIndicator` 和 `TabBarView` 都传入 `controller: tabs` 即可。

## 切换样式

### 可滚动标题

![从 CUPCAKE 滑向 DONUT 和 ECLAIR，九行标题以不同的颜色、缩放和指示器样式同步切换](screenshots/scrollable.webp)

频道较多时，把上例 `CommonNavigator` 的 `adjustMode: true` 改为 `false`，再将 `channels` 换成下面的列表。标题栏可以单独横向浏览，拖动内容区才会翻页。

```dart
const channels = ['关注', '推荐', '最新', '科技', '旅行', '摄影', '运动', '美食', '音乐'];
```

### 圆角背景和未读红点

![第一行点击标题后清除角标，第二行滑动选中页面后清除红点](screenshots/badges.webp)

在最初的三频道示例里，用下面的代码替换整个 `navigator: CommonNavigator(...)` 参数。「最新」右上角的红点会在该页第一次被选中时消失。若只想在点击标题时消除红点，将 `BadgeDismiss.selected` 换成 `BadgeDismiss.tap`。

```dart
navigator: CommonNavigator(
  adjustMode: true,
  titles: [
    for (final name in channels)
      MagicTitle(
        name,
        transition: TitleTransition.simple,
        selectedColor: accent,
        badge: name == '最新'
            ? const MagicBadge(
                offset: Offset(2, -2),
                dismiss: BadgeDismiss.selected,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(dimension: 6),
                ),
              )
            : null,
      ),
  ],
  indicator: const WrapPagerIndicator(fillColor: Color(0xffffece6)),
),
```

`TitleTransition.simple` 在选中时直接换色。想让颜色随着拖动逐渐变化，可以改用 `TitleTransition.color`。

## 圆点分页

![三行圆点分别展示缩放、按选中状态跳转和跟随页面连续移动](screenshots/circles.webp)

已有 `PageView` 时，让它和 `MagicIndicator` 共用同一个 `PageController`。下面是另一份可独立运行的 `lib/main.dart`。滑动页面时圆点会变色、缩放，点击圆点也能跳页。

```dart
import 'package:flutter_magic_indicator/flutter_magic_indicator.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const MaterialApp(home: GalleryPage()));

class GalleryPage extends StatefulWidget {
  const GalleryPage({super.key});

  @override
  State<GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<GalleryPage> {
  static const places = ['海边', '森林', '雪山'];
  final pages = PageController();

  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: pages,
                children: [
                  for (final place in places) Center(child: Text(place)),
                ],
              ),
            ),
            MagicIndicator(
              pageController: pages,
              navigator: ScaleCircleNavigator(
                itemCount: places.length,
                selectedColor: const Color(0xffe94220),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

想要空心轨道和滑动的实心点，可把 `ScaleCircleNavigator(...)` 替换为 `CircleNavigator(itemCount: places.length)`。控制器由创建它的页面在 `dispose()` 中释放。

## 运行示例

在仓库根目录执行以下命令，打开包含八个交互示例的应用。

```sh
cd example
flutter pub get
flutter run
```

在 **scrollable tab** 中滑动下方内容区，可以比较九行指示器的动画。打开 **tab with badge view**，可分别尝试点击标题和滑动切页。每个页面的手势和源码位置见[示例菜单与操作说明](example/README.md)。也可以在 VS Code 打开仓库根目录，选择“MagicIndicator 示例”启动。

`example/` 通过 `path: ../` 引用根包。业务项目和组件库在同一父目录下时，可将业务项目中 `flutter_magic_indicator` 的版本号换为本地路径进行联调。

```yaml
dependencies:
  flutter_magic_indicator:
    path: ../flutter_magic_indicator
```

## 选择控制器

| 使用方式 | 配置 | 交互约定 |
| --- | --- | --- |
| `DefaultTabController` | 不传控制器 | 自动读取上层控制器。与 `TabBarView` 共用即可。 |
| `TabController` | `controller: tabs` | 使用 `material_ui` 的控制器。多个导航栏可共用一个实例，也能与 `IndexedStack` 配合。 |
| `PageController` | `pageController: pages` | 与一个 `PageView` 共用。初始位置取 `initialPage`，挂载后读取 `page`。 |
| 外部动画 | `animation: tabs.animation!, onTap: (i) => tabs.animateTo(i)` | 接受连续页码形式的 `ValueListenable<double>`，点击操作由外层实现。可用于其他来源的控制器。 |

三种显式位置源互斥。外部创建的控制器由外部释放。更换页数时同步替换标题和内容，使用新的控制器或更新 `DefaultTabController.length`。列表作为不可变输入传入。只要显示空行，传入 `CommonNavigator(titles: [])` 即可。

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

![自定义图文标题中的图标跟随滑动逐渐放大和缩小](screenshots/custom.webp)

[自定义图文标题示例](example/lib/demo/other.dart)用 `state.progress` 控制图标缩放，用 `state.isSelected` 切换文字颜色。也可以读取 `state.enterPercent` 或 `state.leavePercent`。下面的缩放只依赖本项。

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

本项目用 Flutter 实现了 [hackware1993/MagicIndicator](https://github.com/hackware1993/MagicIndicator/tree/fe22c7dc45444312bf1e8c71d1ced8e7c1aa3c9c) 的导航栏和交互示例。原始 Android 实现、示例布局和启动图标来自上游项目。许可与版权声明见 [MIT 许可证](LICENSE)。

示例中的 Android 机器人图案改编自 Google 创作并共享的作品，遵循[知识共享署名 3.0 许可协议](https://creativecommons.org/licenses/by/3.0/)。
