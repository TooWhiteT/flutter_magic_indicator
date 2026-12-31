# MagicIndicator for Flutter

[![pub.dev](https://img.shields.io/pub/v/flutter_magic_indicator.svg)](https://pub.dev/packages/flutter_magic_indicator)
[![MIT license](https://img.shields.io/badge/license-MIT-007c72.svg)](https://github.com/TooWhiteT/flutter_magic_indicator/blob/main/LICENSE)
[简体中文](https://github.com/TooWhiteT/flutter_magic_indicator/blob/main/README_zh.md)

Connect a tab bar or page dots to a `TabBarView` or `PageView`. Titles, badges and custom painters can share one controller, so a swipe or a tap updates them together.

![Four fixed tab bars change together, with weighted titles, a sliding pill and a bouncing underline.](https://raw.githubusercontent.com/TooWhiteT/flutter_magic_indicator/main/screenshots/fixed.gif)

These clips were recorded on a Xiaomi Mi 10. Open **fixed tab** in the [example app](#run-the-examples) to try the four styles above.

[Install](#install) · [Tab bar](#tab-bar) · [Badges](#add-an-unread-badge) · [Page dots](#page-dots) · [Custom indicators](#custom-indicators)

## Install

Requires Dart `^3.13.7` and Flutter `>=3.47.0`. Both constraints must be met. The examples use the Material widgets and tab controllers from [`material_ui`](https://pub.dev/packages/material_ui).

```sh
flutter pub add flutter_magic_indicator material_ui
```

You can also add the following entries to your existing `dependencies` section in `pubspec.yaml` and run `flutter pub get`.

```yaml
dependencies:
  flutter_magic_indicator: ^1.0.0
  material_ui: ^1.1.0
```

To try the package from a checkout, [run the examples](#run-the-examples) or use `path: ../flutter_magic_indicator` in a sibling project.

## Tab bar

Paste this into `lib/main.dart` and run `flutter run`. Swipe between pages to stretch the underline, or tap a title to change pages.

```dart
import 'package:flutter_magic_indicator/flutter_magic_indicator.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const MaterialApp(home: ChannelPage()));

class ChannelPage extends StatelessWidget {
  const ChannelPage({super.key});

  @override
  Widget build(BuildContext context) {
    const channels = ['Home', 'Inbox', 'Saved'];
    const accent = Color(0xffe64b24);

    return DefaultTabController(
      length: channels.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Channels'),
          bottom: MagicIndicator(
            navigator: CommonNavigator(
              adjustMode: true,
              titles: [
                for (final name in channels)
                  MagicTitle(name, transition: TitleTransition.scale),
              ],
              indicator: const LinePagerIndicator(
                mode: LineMode.wrapContent,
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
            for (final name in channels) Center(child: Text(name)),
          ],
        ),
      ),
    );
  }
}
```

`MagicIndicator` implements `PreferredSizeWidget`, so it fits in `AppBar.bottom`. Both widgets find the same `DefaultTabController`. Keep the title count, page count and controller length equal.

### Choose a layout and indicator

| To get this effect | Use |
| --- | --- |
| Scroll a long list of titles independently | Leave `adjustMode` off. Set `centerEdges: true` to let the first and last titles reach the center. |
| Fill the available width | Set `adjustMode: true`. Each `MagicTitle.weight` defaults to 1. |
| Fit a segmented control to its labels | Set `shrinkWrap: true` and supply a `decoration`. |
| Match a line to the text, the tab or a fixed width | Use `LineMode.wrapContent`, `matchEdge` or `exactly`. |
| Draw a pill, a stretching dot, a triangle or a dot | Choose `WrapPagerIndicator`, `BezierPagerIndicator`, `TriangularPagerIndicator` or `DotPagerIndicator`. |
| Draw a track without labels | Use one `MagicTitle.empty()` per page with `adjustMode: true`. |

In [scrollable tab](https://github.com/TooWhiteT/flutter_magic_indicator/blob/main/example/lib/demo/scrollable.dart), each row scrolls independently. Swipe the page below the rows to compare all nine styles at once.

![Nine scrollable rows show title transitions and indicators as the selection moves from Cupcake to Donut to Eclair and back.](https://raw.githubusercontent.com/TooWhiteT/flutter_magic_indicator/main/screenshots/scrollable.webp)

### Add an unread badge

![Tapping a title clears the count in the top row. Swiping to a page clears its dot in the second row.](https://raw.githubusercontent.com/TooWhiteT/flutter_magic_indicator/main/screenshots/badges.webp)

In the tab bar above, replace the `MagicTitle(...)` inside the loop with this expression. The dot disappears the first time Inbox is selected, including by a swipe.

```dart
MagicTitle(
  name,
  transition: TitleTransition.scale,
  badge: name == 'Inbox'
      ? const MagicBadge(
          offset: Offset(2, -2),
          dismiss: BadgeDismiss.selected,
          child: SizedBox.square(
            dimension: 7,
            child: DecoratedBox(
              decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
            ),
          ),
        )
      : null,
)
```

Use `BadgeDismiss.tap` to require a direct tap or `BadgeDismiss.never` to control visibility yourself. Give the badge a new `id` when another message arrives.

## Page dots

![The first row scales the active dot. The second jumps to the selected page and the third follows the swipe.](https://raw.githubusercontent.com/TooWhiteT/flutter_magic_indicator/main/screenshots/circles.webp)

Share one `PageController` between the indicator and a single `PageView`. This standalone example lets you swipe the content or tap a dot.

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
  static const places = ['Beach', 'Forest', 'Mountain'];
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
                selectedColor: const Color(0xff007c72),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

Replace `ScaleCircleNavigator` with `CircleNavigator(itemCount: places.length)` for a solid dot that moves along hollow circles. Set `followTouch: false` to move only when the selection changes.

## Controllers and events

Pass at most one of `controller`, `pageController` and `animation`. Dispose of any controllers you create.

| Source | How taps work |
| --- | --- |
| Inherited `DefaultTabController` | Omit all three parameters. Tapping a title selects its tab. |
| Explicit `TabController` | Pass `controller: tabs` to both widgets. You can also use `tabs.index` with an `IndexedStack`. |
| `PageController` | Pass `pageController: pages` to the indicator and `controller: pages` to the `PageView`. |
| External `ValueListenable<double>` | Supply a fractional page number such as `1.25` via `animation`. Handle taps yourself, for example with `onTap: (i) => tabs.animateTo(i)`. |

- `onTap` includes repeated taps. Built-in controllers already handle navigation.
- `onSelected` reports a new logical index. When a `TabBarView` shares the controller and a `ScrollNotificationObserver` with the indicator, selection can change as soon as the page starts snapping. Use the callback argument because `TabController.index` can still hold the previous value.
- `onScrolled` reports a `MagicPosition`. Read `page` for continuous motion and `selectedIndex` for the destination. Use a nonzero `selectionDuration` and `MagicOvershootCurve` for a separate bounce animation.

## Custom indicators

![The selected launcher icon grows as the page changes in the custom layout demo.](https://raw.githubusercontent.com/TooWhiteT/flutter_magic_indicator/main/screenshots/custom.webp)

Use `MagicTitle.custom` for icons or other widgets. Set `contentSize` to the unscaled size and read `state.progress` in the builder to animate that title. If a child reads `state.position` later, set `rebuildOnEveryFrame: true`.

For a custom shape, extend `PagerIndicator`. This example paints a dot below the active title. Set `indicator: const AccentDot()` in the tab bar above.

```dart
class AccentDot extends PagerIndicator {
  const AccentDot();

  @override
  void paint(Canvas canvas, IndicatorFrame frame) {
    canvas.drawCircle(
      Offset(frame.center(), frame.size.height - 5),
      3,
      Paint()..color = const Color(0xff007c72),
    );
  }
}
```

The [custom layout demo](https://github.com/TooWhiteT/flutter_magic_indicator/blob/main/example/lib/demo/other.dart) combines icons with text. To replace the whole navigation row, implement `MagicNavigator`.

## Run the examples

Start the [eight interactive demos](https://github.com/TooWhiteT/flutter_magic_indicator/blob/main/example/README.md) from the repository root. The app uses the local package via `path: ../`.

```sh
cd example
flutter pub get
flutter run
```

Choose [fixed tab](https://github.com/TooWhiteT/flutter_magic_indicator/blob/main/example/lib/demo/fixed.dart) to compare four rows on one controller. Choose **dynamic tab** to change the page count at runtime or **custom navigator** to tap and swipe between dots.

From the repository root, `dart tool/check.dart` checks formatting, runs static analysis and tests both projects. Run `dart doc --validate-links` to validate API documentation links.

## Credits and license

This Flutter implementation is based on [hackware1993/MagicIndicator](https://github.com/hackware1993/MagicIndicator/tree/fe22c7dc45444312bf1e8c71d1ced8e7c1aa3c9c). The original Android implementation, demo layouts and launcher artwork are credited to hackware1993. See the [MIT license](https://github.com/TooWhiteT/flutter_magic_indicator/blob/main/LICENSE).

The Android robot in the demo is adapted from artwork created and shared by Google under the [Creative Commons Attribution 3.0 License](https://creativecommons.org/licenses/by/3.0/).
