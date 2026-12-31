# Changelog

## 1.0.0

- Connect scrollable or fixed tabs and page dots to a `TabController`, a `PageController` or an external animation.
- Animate titles with color, scale, two-color clipping or a threshold. Add badges that clear on selection or tap.
- Choose a line, pill, Bézier shape, triangle or dot, or draw a custom indicator with `PagerIndicator`.
- Keep title and dot selection in sync as a `TabBarView` starts snapping. When a scroll observer is shared, `onSelected` can fire before `TabController.index` changes. Use the index passed to the callback.
- Run eight interactive demos from `example/lib/main.dart`, including dynamic tabs, unread badges and custom layouts.
- Support Dart `^3.13.7` with Flutter `>=3.47.0`.

### Notes for Git users

The package import remains `package:flutter_magic_indicator/flutter_magic_indicator.dart`. Demo code, platform projects, assets and benchmarks live under `example/`. If you imported the old demo entry point, use `package:flutter_magic_indicator_example/demo/app.dart` from the example app.

### 中文说明

- 提供滚动和固定标题、角标、分页圆点及自定义绘制，支持 `TabController`、`PageController` 和外部动画。
- 统一 `TabBarView` 中标题和圆点的选中时机。共享控制器和滚动通知时，松手开始吸附即可选中目标页。`onSelected` 可能早于 `TabController.index` 更新，请使用回调传入的索引。
- 在 `example/` 下运行八个交互示例和真机性能测试。组件的导入路径保持不变。
- Dart 版本下限调整为 3.13.7，Flutter 版本要求为 3.47.0 及以上。
