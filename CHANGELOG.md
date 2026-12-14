# 变更记录

## 1.0.0

- 首个 Git 版本，提供标题导航、圆点导航、角标和自定义指示器。支持 `TabController`、`PageController` 和外部动画。
- 统一 `TabBarView` 中标题、圆点和自定义导航的选中时机，修复 `scrollable tab` 第 2、8、9 行换色延迟。共享控制器和滚动通知时，松手开始吸附即可选中目标页。`onSelected` 可能早于 `TabController.index` 变化，连续动画仍按页面进度绘制。
- 根目录调整为 Flutter 组件包。继续使用 `package:flutter_magic_indicator/flutter_magic_indicator.dart` 导入组件，公开参数和行为保持不变。
- 八个交互示例、六个平台工程、示例资源和真机性能测试迁入 `example/`。启动、构建和性能测试命令均在该目录执行。原来引用示例入口的代码请改用示例包的 `package:flutter_magic_indicator_example/demo/app.dart`。
- 组件测试保留在 `test/`，示例测试迁入 `example/test/`。在根目录运行 `dart tool/check.dart` 即可统一检查两个工程。
