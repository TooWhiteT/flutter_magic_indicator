/// 通过 Flutter 原生布局、手势和绘制实现 MagicIndicator。
///
/// 在 [DefaultTabController] 下放入 [MagicIndicator] 和对应的 TabBarView，
/// 或为 [MagicIndicator.pageController] 传入与 [PageView] 共用的控制器。
/// 导航器决定标题布局，指示器只负责在已测量的标题坐标系中绘制。
///
/// ```dart
/// const MagicIndicator(
///   navigator: CommonNavigator(
///     titles: [MagicTitle('推荐'), MagicTitle('关注')],
///     indicator: LinePagerIndicator(mode: LineMode.wrapContent),
///   ),
/// )
/// ```
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show DefaultTabController, TabBarView, TabController;

part 'src/motion.dart';
part 'src/magic_indicator.dart';
part 'src/titles.dart';
part 'src/indicators.dart';
part 'src/common_navigator.dart';
part 'src/circle_navigator.dart';
