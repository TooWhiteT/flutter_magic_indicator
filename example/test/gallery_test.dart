import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter_magic_indicator/flutter_magic_indicator.dart';
import 'package:flutter_magic_indicator_example/demo/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _pages = <String, int>{
  'scrollable tab': 9,
  'fixed tab': 4,
  'dynamic tab': 1,
  'no tab, only indicator': 2,
  'work with fragment container': 1,
  'tab with badge view': 4,
  'load custom layout': 1,
  'custom navigator': 3,
};

Future<void> _open(WidgetTester tester, String name) async {
  await tester.pumpWidget(const MagicIndicatorDemo());
  final button = find.text(name.toUpperCase());
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
  expect(find.text(name), findsOneWidget);
}

TabController _tabs(WidgetTester tester) =>
    DefaultTabController.of(tester.element(find.byType(MagicIndicator).first));

void main() {
  for (final entry in _pages.entries) {
    testWidgets('原版入口与导航行数 · ${entry.key}', (tester) async {
      await _open(tester, entry.key);
      expect(find.byType(MagicIndicator), findsNWidgets(entry.value));
      expect(tester.takeException(), isNull);
      if (entry.key == 'work with fragment container') {
        expect(_tabs(tester).index, 1);
        expect(find.byType(TabBarView), findsNothing);
        await tester.tap(find.text('DONUT').first);
        await tester.pump();
        expect(_tabs(tester).index, 2);
        await tester.pumpAndSettle();
        expect(find.text('DONUT'), findsNWidgets(2));
      } else {
        final body = find.byType(TabBarView);
        final start = tester.getCenter(body);
        await tester.dragFrom(start, const Offset(-650, 0));
        await tester.pumpAndSettle();
        expect(_tabs(tester).index, 1);
        await tester.dragFrom(start, const Offset(650, 0));
        await tester.pumpAndSettle();
        expect(_tabs(tester).index, 0);
      }
      expect(tester.takeException(), isNull);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('magicindicatordemo'), findsOneWidget);
    });
  }

  testWidgets('点击第五行会联动其余八行，选中后标题栏可独立滚动', (tester) async {
    await _open(tester, 'scrollable tab');
    final bar = find.byType(MagicIndicator).at(4);
    await tester.tap(find.descendant(of: bar, matching: find.text('ECLAIR')));
    await tester.pumpAndSettle();
    expect(_tabs(tester).index, 2);
    final pill = find.descendant(
      of: find.byType(MagicIndicator).first,
      matching: find.text('ECLAIR'),
    );
    expect(tester.getCenter(pill).dx, closeTo(400, 1));
    await tester.drag(bar, const Offset(-220, 0));
    await tester.pumpAndSettle();
    expect(tester.getCenter(pill).dx, closeTo(400, 1));
    expect(_tabs(tester).index, 2);
  });

  testWidgets('滚动标题第 2、8、9 行松手吸附时同步换色，渐变和缩放仍跟随页码', (tester) async {
    await _open(tester, 'scrollable tab');
    final tabs = _tabs(tester);
    final bars = find.byType(MagicIndicator);
    Finder label(int row, String name) =>
        find.descendant(of: bars.at(row - 1), matching: find.text(name));
    Color? color(int row, String name) => tester.widget<Text>(label(row, name)).style!.color;

    void expectSelection(String selected) {
      for (final row in [2, 8, 9]) {
        final config = tester.widget<MagicIndicator>(bars.at(row - 1)).navigator as CommonNavigator;
        for (final index in [1, 2]) {
          final title = config.titles[index];
          expect(
            color(row, title.text!),
            title.text == selected ? title.selectedColor : title.normalColor,
            reason: '第 $row 行 ${title.text}',
          );
        }
      }
    }

    await tester.tap(label(2, 'DONUT'));
    await tester.pumpAndSettle();
    expectSelection('DONUT');
    final page = find.byType(TabBarView);
    final drag = await tester.startGesture(tester.getCenter(page) + const Offset(300, 0));
    await drag.moveBy(const Offset(-560, 0));
    await tester.pump();
    expect(tabs.animation!.value, allOf(greaterThan(1.5), lessThan(2)));
    expectSelection('DONUT');
    final before = color(3, 'ECLAIR');
    await drag.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(tabs.index, 1);
    expectSelection('ECLAIR');
    await tester.pump(const Duration(milliseconds: 64));
    expectSelection('ECLAIR');
    expect(color(3, 'ECLAIR'), isNot(before));
    expect(color(3, 'ECLAIR'), isNot(const Color(0xffffffff)));
    final scale = tester
        .widget<Transform>(
          find.descendant(
            of: bars.at(4),
            matching: find.ancestor(of: label(5, 'ECLAIR'), matching: find.byType(Transform)),
          ),
        )
        .transform
        .entry(0, 0);
    expect(scale, closeTo(.75 + .25 * (tabs.animation!.value - 1), .0001));
    await tester.pumpAndSettle();
    expect(tabs.index, 2);
    expectSelection('ECLAIR');
    await tester.tap(label(9, 'DONUT'));
    await tester.pump();
    expectSelection('DONUT');
    await tester.pumpAndSettle();
  });

  testWidgets('角标第一行仅点击消除，第二行滑动选中也消除', (tester) async {
    await _open(tester, 'tab with badge view');
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    final second = find.byType(MagicIndicator).at(1);
    final redDots = find.descendant(
      of: second,
      matching: find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).color == const Color(0xffcc0000),
      ),
    );
    expect(redDots, findsOneWidget);
    await tester.drag(find.byType(TabBarView), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    expect(redDots, findsNothing);
    await tester.tap(find.text('NOUGAT').first);
    await tester.pumpAndSettle();
    expect(find.text('2'), findsNothing);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('动态增减页数与提示自动消失', (tester) async {
    await _open(tester, 'dynamic tab');
    _tabs(tester).index = 10;
    await tester.pumpAndSettle();
    for (var i = 0; i < 12; i++) {
      await tester.tap(find.text('RANDOM PAGE'));
      await tester.pumpAndSettle();
      final tabs = _tabs(tester);
      expect(tabs.length, inInclusiveRange(1, 11));
      expect(tabs.index, lessThan(tabs.length));
      expect(find.text('${tabs.length} page'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.textContaining(' page'), findsNothing);
  });

  for (final size in [const Size(320, 568), const Size(568, 268)]) {
    testWidgets('窄屏和横屏下可进入并浏览全部导航行 · $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final entry in _pages.entries) {
        await _open(tester, entry.key);
        final last = find.byType(MagicIndicator).last;
        await tester.ensureVisible(last);
        await tester.pumpAndSettle();
        expect(tester.getRect(last).bottom, lessThanOrEqualTo(size.height + .01));
        expect(tester.getRect(last).top, greaterThanOrEqualTo(0));
        expect(tester.takeException(), isNull, reason: entry.key);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
    });
  }

  for (final kind in [
    PointerDeviceKind.touch,
    PointerDeviceKind.unknown,
    PointerDeviceKind.mouse,
  ]) {
    testWidgets('ViewPager 起滑距离依输入设备区分，折返时不重复扣 · $kind', (tester) async {
      await _open(tester, 'no tab, only indicator');
      final body = find.byType(TabBarView);
      final width = tester.getSize(body).width;
      final tabs = _tabs(tester);
      final touchSlop = MediaQuery.gestureSettingsOf(tester.element(body)).touchSlop ?? 8;
      final threshold = kind == PointerDeviceKind.mouse ? 0 : 2 * touchSlop;
      final gesture = await tester.startGesture(tester.getCenter(body), kind: kind);
      await gesture.moveBy(const Offset(-30, 0));
      await tester.pump();
      await gesture.moveBy(const Offset(-180, 0));
      await tester.pump();
      expect(tabs.animation!.value * width, closeTo(210 - threshold, .02));
      await gesture.moveBy(const Offset(80, 0));
      await tester.pump();
      expect(tabs.animation!.value * width, closeTo(130 - threshold, .02));
      await gesture.up();
      await tester.pumpAndSettle();
    });
  }

  testWidgets('第二排松手开始吸附就跳到目标，手指拖动时只刷新另两排', (tester) async {
    await _open(tester, 'custom navigator');
    final tabs = _tabs(tester);
    final bars = find.byType(MagicIndicator);
    final paints = [
      for (var i = 0; i < 3; i++)
        tester
            .widget<CustomPaint>(
              find.descendant(of: bars.at(i), matching: find.byType(CustomPaint)),
            )
            .painter!,
    ];
    final counts = [0, 0, 0];
    for (var i = 0; i < paints.length; i++) {
      void count() => counts[i]++;
      paints[i].addListener(count);
      addTearDown(() => paints[i].removeListener(count));
    }
    final body = find.byType(TabBarView);
    final drag = await tester.startGesture(tester.getCenter(body) + const Offset(300, 0));
    await drag.moveBy(const Offset(-560, 0));
    await tester.pump();
    expect(tabs.animation!.value, allOf(greaterThan(.5), lessThan(1)));
    expect(counts[0], greaterThan(0));
    expect(counts[1], 0);
    expect(counts[2], greaterThan(0));
    await drag.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(tabs.index, 0);
    expect(tabs.animation!.value, lessThan(1));
    expect(counts[1], 1);
    expect(find.descendant(of: bars.at(1), matching: find.bySemanticsLabel('2 / 11')), findsOne);
    await tester.pumpAndSettle();
    expect(tabs.index, 1);
    expect(counts[1], 1);
    await tester.tapAt(tester.getCenter(bars.at(1)) - const Offset(42, 0));
    expect(tabs.index, 2);
    expect(counts[1], 2);
    await tester.pumpAndSettle();
    expect(counts[1], 2);
  });

  testWidgets('第二排轻拖回弹不切换，短距离快速甩动按实际翻页方向切换', (tester) async {
    await _open(tester, 'custom navigator');
    final tabs = _tabs(tester);
    final bar = find.byType(MagicIndicator).at(1);
    final page = find.byType(TabBarView);
    Finder point(int index) =>
        find.descendant(of: bar, matching: find.bySemanticsLabel('${index + 1} / 11'));
    await tester.drag(page, const Offset(-180, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(point(0), findsOne);
    await tester.pumpAndSettle();
    expect(tabs.index, 0);
    for (final to in [1, 0]) {
      await tester.fling(page, Offset(to == 1 ? -160 : 160, 0), 1600);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tabs.index, 1 - to);
      expect((tabs.animation!.value - to).abs(), greaterThan(.5));
      expect(point(to), findsOne);
      await tester.pumpAndSettle();
      expect(tabs.index, to);
    }
  });

  testWidgets('每一排圆点均可跨页点击', (tester) async {
    await _open(tester, 'custom navigator');
    for (var i = 0; i < 3; i++) {
      final bar = find.byType(MagicIndicator).at(i);
      await tester.tapAt(tester.getCenter(bar) + Offset((i - 1) * 14.0, 0));
      await tester.pumpAndSettle();
      expect(_tabs(tester).index, 4 + i);
    }
  });
}
