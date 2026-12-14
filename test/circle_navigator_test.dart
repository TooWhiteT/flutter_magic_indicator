import 'dart:ui' show SemanticsAction;

import 'package:flutter_magic_indicator/flutter_magic_indicator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Finder _inside(Type type) =>
    find.descendant(of: find.byType(MagicIndicator), matching: find.byType(type));

Widget _host(
  ValueNotifier<double> page,
  CircleNavigator nav, {
  bool rtl = false,
  double width = 320,
  ValueChanged<int>? onTap,
}) => Directionality(
  textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
  child: Center(
    child: SizedBox(
      width: width,
      child: MagicIndicator(animation: page, navigator: nav, onTap: onTap),
    ),
  ),
);

void main() {
  testWidgets('三排圆点连续更新 60 次，画布与手势控件保持原实例', (tester) async {
    final page = ValueNotifier(0.0);
    addTearDown(page.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          children: [
            for (final nav in const [
              ScaleCircleNavigator(itemCount: 11),
              CircleNavigator(itemCount: 11, followTouch: false),
              CircleNavigator(itemCount: 11),
            ])
              MagicIndicator(animation: page, navigator: nav),
          ],
        ),
      ),
    );
    final canvas = _inside(CustomPaint);
    final gestures = _inside(GestureDetector);
    expect(canvas, findsNWidgets(3));
    final paintsBefore = tester.widgetList<CustomPaint>(canvas).toList();
    final gesturesBefore = tester.widgetList<GestureDetector>(gestures).toList();
    final notices = [0, 0, 0];
    final callbacks = [
      for (int i = 0; i < 3; i++)
        () {
          notices[i]++;
        },
    ];
    for (var i = 0; i < 3; i++) {
      paintsBefore[i].painter!.addListener(callbacks[i]);
    }
    var replaced = 0;
    var changedGestures = 0;
    for (var step = 1; step <= 60; step++) {
      page.value = step / 60;
      await tester.pump();
      for (int i = 0; i < 3; i++) {
        final next = tester.widget<CustomPaint>(canvas.at(i));
        if (!identical(next, paintsBefore[i])) replaced++;
        if (!identical(tester.widget(gestures.at(i)), gesturesBefore[i])) changedGestures++;
      }
    }
    for (var i = 0; i < 3; i++) {
      paintsBefore[i].painter!.removeListener(callbacks[i]);
    }
    expect([replaced, changedGestures], [0, 0]);
    expect(notices, [60, 1, 60]);
  });

  testWidgets('不跟手时直接跳到目标，中途换向仅再刷新一次', (tester) async {
    final tabs = TabController(length: 4, vsync: tester);
    addTearDown(tabs.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: MagicIndicator(
            controller: tabs,
            navigator: const CircleNavigator(itemCount: 4, followTouch: false),
          ),
        ),
      ),
    );
    final canvas = _inside(CustomPaint);
    final painter = tester.widget<CustomPaint>(canvas).painter!;
    var calls = 0;
    void onRepaint() => calls++;
    painter.addListener(onRepaint);
    tabs.animateTo(3, duration: const Duration(seconds: 1), curve: Curves.linear);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 125));
    expect(find.semantics.byLabel('4 / 4'), findsOne);
    expect(
      canvas,
      paints
        ..circle()
        ..circle()
        ..circle()
        ..circle()
        ..circle(x: 45.5),
    );
    expect(calls, 1);
    tabs.animateTo(1);
    await tester.pumpAndSettle();
    expect(find.semantics.byLabel('2 / 4'), findsOne);
    expect(calls, 2);
    painter.removeListener(onRepaint);
  });

  testWidgets('不跟手的圆点只接收自己的分页通知，反向排版与跨页点击可中断吸附', (tester) async {
    final tabs = TabController(length: 3, vsync: tester);
    final other = TabController(length: 3, vsync: tester);
    addTearDown(tabs.dispose);
    addTearDown(other.dispose);
    final events = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: Column(
              children: [
                MagicIndicator(
                  controller: tabs,
                  navigator: const CircleNavigator(itemCount: 3, followTouch: false),
                  onSelected: events.add,
                ),
                for (final controller in [tabs, other])
                  Expanded(
                    child: TabBarView(
                      controller: controller,
                      children: const [Text('a'), Text('b'), Text('c')],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    Future<void> release(Finder pager) async {
      await tester.drag(pager, const Offset(560, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
    }

    final pagers = find.byType(TabBarView);
    await release(pagers.last);
    await tester.pumpAndSettle();
    expect(other.index, 1);
    expect(events, isEmpty);
    await release(pagers.first);
    expect(tabs.index, 0);
    expect(events, [1]);
    final canvas = _inside(CustomPaint);
    expect(
      canvas,
      paints
        ..circle()
        ..circle()
        ..circle()
        ..circle(x: 18.5),
    );
    await tester.tapAt(tester.getCenter(canvas) - const Offset(14, 0));
    expect(events, [1, 2]);
    await tester.pumpAndSettle();
    expect(tabs.index, 2);
    expect(events, [1, 2]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('圆点数量和大小变化后更新圆心，空数据可再次挂载', (tester) async {
    final page = ValueNotifier(1.0);
    addTearDown(page.dispose);
    final canvas = _inside(CustomPaint);
    await tester.pumpWidget(_host(page, const CircleNavigator(itemCount: 2)));
    expect(
      canvas,
      paints
        ..circle(x: 3.5)
        ..circle(x: 17.5)
        ..circle(x: 17.5),
    );
    await tester.pumpWidget(
      _host(page, const CircleNavigator(itemCount: 3, radius: 5, spacing: 12)),
    );
    expect(
      canvas,
      paints
        ..circle(x: 5.5)
        ..circle(x: 27.5)
        ..circle(x: 49.5)
        ..circle(x: 27.5),
    );
    await tester.pumpWidget(_host(page, const CircleNavigator(itemCount: 0)));
    expect(canvas, findsNothing);
    page.value = 0;
    await tester.pumpWidget(_host(page, const CircleNavigator(itemCount: 1)));
    expect(
      canvas,
      paints
        ..circle(x: 3.5)
        ..circle(x: 3.5),
    );
    expect(find.semantics.byLabel('1 / 1'), findsOne);
  });

  testWidgets('空心轨道、跟手位移和缩放变色保持原始坐标', (tester) async {
    final page = ValueNotifier(.5);
    addTearDown(page.dispose);
    await tester.pumpWidget(_host(page, const CircleNavigator(itemCount: 3)));
    final canvas = _inside(CustomPaint);
    expect(
      canvas,
      paints
        ..circle(x: 3.5, y: 22.5, radius: 3, strokeWidth: 1)
        ..circle(x: 17.5, radius: 3)
        ..circle(x: 31.5, radius: 3)
        ..circle(x: 10.5, radius: 3, color: const Color(0xffff0000)),
    );
    const scaled = ScaleCircleNavigator(
      itemCount: 3,
      normalColor: Color(0xff000000),
      selectedColor: Color(0xffffffff),
    );
    await tester.pumpWidget(_host(page, scaled));
    expect(
      canvas,
      paints
        ..circle(x: 5, radius: 4, color: const Color(0xff7f7f7f))
        ..circle(x: 19, radius: 4, color: const Color(0xff7f7f7f))
        ..circle(x: 33, radius: 3, color: const Color(0xff000000)),
    );
    page.value = 2;
    await tester.pump();
    expect(
      canvas,
      paints
        ..circle(x: 5, radius: 3)
        ..circle(x: 19, radius: 3)
        ..circle(x: 33, radius: 5, color: const Color(0xffffffff)),
    );
    page.value = 1.5;
    await tester.pump();
    expect(
      canvas,
      paints
        ..circle(x: 5, radius: 3)
        ..circle(x: 19, radius: 4)
        ..circle(x: 33, radius: 4),
    );
  });

  testWidgets('读屏页码随选中项变化，允许增减且禁用时移除操作', (tester) async {
    final page = ValueNotifier(0.0);
    addTearDown(page.dispose);
    final taps = <int>[];
    void select(int i) {
      taps.add(i);
      page.value = i.toDouble();
    }

    await tester.pumpWidget(_host(page, const CircleNavigator(itemCount: 3), onTap: select));
    final label = find.semantics.byLabel('1 / 3');
    expect(label, findsOne);
    tester.semantics.performAction(label, SemanticsAction.increase);
    await tester.pump();
    expect(find.semantics.byLabel('2 / 3'), findsOne);
    tester.semantics.performAction(find.semantics.byLabel('2 / 3'), SemanticsAction.decrease);
    await tester.pump();
    expect(taps, [1, 0]);
    page.value = 1.8;
    await tester.pump();
    expect(find.semantics.byLabel('3 / 3'), findsOne);
    await tester.pumpWidget(
      _host(page, const CircleNavigator(itemCount: 3, touchable: false), onTap: select),
    );
    await tester.tap(_inside(CustomPaint), warnIfMissed: false);
    expect(taps, [1, 0]);
    final node = tester.getSemantics(find.bySemanticsLabel('3 / 3'));
    expect(node.getSemanticsData().hasAction(SemanticsAction.decrease), isFalse);
  });

  testWidgets('切换位置源、调整方向与缩放后点击坐标不漂移', (tester) async {
    final a = ValueNotifier(0.0);
    final b = ValueNotifier(2.0);
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    final taps = <int>[];
    const nav = CircleNavigator(itemCount: 3, followTouch: false);
    await tester.pumpWidget(_host(a, nav));
    await tester.pumpWidget(_host(b, nav, width: 18, rtl: true, onTap: taps.add));
    a.value = 1;
    await tester.pump();
    final canvas = _inside(CustomPaint);
    expect(
      canvas,
      paints
        ..circle(x: 32.5)
        ..circle(x: 18.5)
        ..circle(x: 4.5)
        ..circle(x: 4.5),
    );
    final center = tester.getCenter(canvas);
    await tester.tapAt(center + const Offset(7, 0));
    await tester.tapAt(center - const Offset(7, 0));
    expect(taps, [0, 2]);
    await tester.pumpWidget(_host(b, const ScaleCircleNavigator(itemCount: 3, followTouch: false)));
    b.value = .4;
    await tester.pump();
    expect(
      canvas,
      paints
        ..circle(x: 5, radius: 5)
        ..circle(x: 19, radius: 3),
    );
    await tester.pumpWidget(const SizedBox());
    b.value = 1.3;
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
