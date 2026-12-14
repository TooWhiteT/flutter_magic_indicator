import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/gestures.dart' show DragStartBehavior, PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:flutter_magic_indicator/flutter_magic_indicator.dart';
import 'package:material_ui/material_ui.dart';

part 'gallery.dart';
part 'scrollable.dart';
part 'fixed.dart';
part 'other.dart';

/// 原库的示例目录，供直接运行或在 Widget 测试中挂载。
class MagicIndicatorDemo extends StatelessWidget {
  /// 创建示例应用，[key] 用于在测试或父级中保留实例身份。
  const MagicIndicatorDemo({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'magicindicatordemo',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: false,
      platform: TargetPlatform.android,
      primaryColor: const Color(0xff3f51b5),
      scaffoldBackgroundColor: const Color(0xffdedede),
      appBarTheme: const AppBarThemeData(
        backgroundColor: Color(0xff3f51b5),
        foregroundColor: Color(0xffffffff),
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Color(0xff303f9f),
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: Color(0xff000000),
          systemNavigationBarIconBrightness: Brightness.light,
        ),
        titleTextStyle: TextStyle(
          color: Color(0xffffffff),
          fontSize: 20,
          fontWeight: FontWeight.w500,
          letterSpacing: 0,
        ),
        centerTitle: false,
        titleSpacing: 16,
        elevation: 2.25,
        shadowColor: Color(0x70000000),
      ),
    ),
    scrollBehavior: const _DemoScrollBehavior(),
    home: const _Home(),
  );
}
