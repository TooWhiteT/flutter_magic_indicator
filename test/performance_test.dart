import 'package:flutter_magic_indicator/flutter_magic_indicator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

class _CountingScaler extends TextScaler {
  const _CountingScaler(this.factor, this.onScale);
  final double factor;
  final VoidCallback onScale;

  @override
  double scale(double fontSize) {
    onScale();
    return fontSize * factor;
  }

  @override
  double get textScaleFactor => factor;
}

void main() {
  testWidgets('只改变父宽度、文字颜色时复用测量，文字、字号、缩放或方向变化时重新测量', (tester) async {
    var calls = 0;
    final first = _CountingScaler(1, () => calls++);
    final second = _CountingScaler(1.2, () => calls++);
    Rect? indicator;
    Widget host(
      _CountingScaler scaler, {
      double width = 490,
      String text = 'A',
      double size = 16,
      bool rtl = false,
      Color color = const Color(0xff888888),
    }) => _host(
      MediaQuery(
        data: MediaQueryData(textScaler: scaler),
        child: Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: SizedBox(
            width: width,
            child: DefaultTabController(
              length: 1,
              child: MagicIndicator(
                navigator: CommonNavigator(
                  titles: [
                    MagicTitle(
                      text,
                      style: TextStyle(fontSize: size),
                      normalColor: color,
                    ),
                  ],
                  indicator: CommonPagerIndicator(draw: (_, rect, frame) => indicator = rect),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(host(first));
    await tester.pumpAndSettle();
    expect(calls, greaterThan(0));
    final small = indicator!.width;
    calls = 0;
    await tester.pumpWidget(host(first, width: 460));
    expect(calls, 0);
    expect(indicator!.width, small);
    await tester.pumpWidget(host(first, color: const Color(0xff0000ff)));
    expect(calls, 0);
    // 只改变未选中色，屏幕上的字形不变。系统字体更新则必须重新排版。
    await tester.binding.handleSystemMessage(<String, String>{'type': 'fontsChange'});
    await tester.pump();
    expect(calls, greaterThan(0));
    await tester.pumpWidget(host(first, text: 'ABC'));
    final wider = indicator!.width;
    expect(wider, greaterThan(small));
    await tester.pumpWidget(host(first, text: 'ABC', size: 24));
    final larger = indicator!.width;
    expect(larger, greaterThan(wider));
    await tester.pumpWidget(host(second, text: 'ABC', size: 24));
    expect(indicator!.width, greaterThan(larger));
    calls = 0;
    await tester.pumpWidget(host(second, text: 'ABC', size: 24, rtl: true));
    expect(calls, greaterThan(0));
    expect(indicator!.right, closeTo(490, .01));
  });

  testWidgets('复用文字时更新点击区域，切换颜色、角标和监听器后使用最新配置', (tester) async {
    final page = ValueNotifier(0.0);
    addTearDown(page.dispose);
    final events = <String>[];
    final first = MagicTitleListener(onSelected: (_) => events.add('old'));
    final second = MagicTitleListener(onSelected: (_) => events.add('new'));
    const red = Color(0xffbb0000);
    const blue = Color(0xff0000aa);
    Widget host(double weight, MagicTitleListener listener, Color color, {bool badge = false}) =>
        _host(
          SizedBox(
            width: 400,
            child: MagicIndicator(
              animation: page,
              onTap: (i) => page.value = i.toDouble(),
              navigator: CommonNavigator(
                adjustMode: true,
                titles: [
                  MagicTitle(
                    'A',
                    weight: weight,
                    selectedColor: color,
                    badge: badge
                        ? const MagicBadge(child: Text('!'), dismiss: BadgeDismiss.tap)
                        : null,
                  ),
                  MagicTitle('B', listener: listener),
                ],
              ),
            ),
          ),
        );
    await tester.pumpWidget(host(1, first, red));
    final original = tester.widget<Text>(find.text('A'));
    final originalX = tester.getCenter(find.text('A')).dx;
    await tester.pumpWidget(host(3, first, red));
    expect(identical(tester.widget<Text>(find.text('A')), original), isTrue);
    expect(tester.getCenter(find.text('A')).dx, closeTo(originalX + 50, .1));
    await tester.pumpWidget(host(3, second, blue, badge: true));
    expect(tester.widget<Text>(find.text('A')).style!.color, blue);
    expect(find.text('!'), findsOneWidget);
    await tester.tap(find.text('B'));
    await tester.pump();
    expect(events, ['new']);
    await tester.tap(find.text('A'));
    await tester.pump();
    expect(find.text('!'), findsNothing);
  });

  testWidgets('在滚动与等宽布局之间切换不会移除新标题的监听', (tester) async {
    final page = ValueNotifier(0.0);
    addTearDown(page.dispose);
    Widget host(bool fixed) => _host(
      MagicIndicator(
        animation: page,
        navigator: CommonNavigator(
          adjustMode: fixed,
          decoration: fixed ? const BoxDecoration() : null,
          titles: [
            for (int i = 0; i < 3; i++)
              MagicTitle.custom(
                contentSize: const Size(90, 40),
                builder: (_, s) => Text('$i / ${s.progress}'),
              ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(host(true));
    await tester.pumpWidget(host(false));
    page.value = .75;
    await tester.pump();
    expect(find.text('1 / 0.75'), findsOneWidget);
    await tester.pumpWidget(host(true));
    page.value = 1.25;
    await tester.pump();
    expect(find.text('2 / 0.25'), findsOneWidget);
  });

  testWidgets('自定义子组件延迟读取页码时可显式订阅所有帧', (tester) async {
    final page = ValueNotifier(0.0);
    addTearDown(page.dispose);
    await tester.pumpWidget(
      _host(
        MagicIndicator(
          animation: page,
          navigator: CommonNavigator(
            titles: [
              const MagicTitle('A'),
              const MagicTitle('B'),
              MagicTitle.custom(
                contentSize: const Size(80, 30),
                rebuildOnEveryFrame: true,
                builder: (_, state) => Builder(builder: (_) => Text('held ${state.position.page}')),
              ),
            ],
          ),
        ),
      ),
    );
    page.value = .7;
    await tester.pump();
    expect(find.text('held 0.7'), findsOneWidget);
  });

  testWidgets('九行各 11 项，普通拖动只重建每行的相邻两个自定义标题', (tester) async {
    final page = ValueNotifier(0.0);
    addTearDown(page.dispose);
    final calls = List.filled(11, 0);
    final titles = List.generate(
      11,
      (i) => MagicTitle.custom(
        contentSize: const Size(56, 30),
        builder: (_, state) {
          calls[i]++;
          return Text('$i ${state.progress} ${state.isSelected}');
        },
      ),
    );
    await tester.pumpWidget(
      _host(
        Column(
          children: [
            for (var row = 0; row < 9; row++)
              MagicIndicator(
                animation: page,
                navigator: CommonNavigator(titles: titles, adjustMode: true),
              ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final t in [.1, .3, .65, .8, .6, .25]) {
      calls.fillRange(0, calls.length, 0);
      page.value = t;
      await tester.pump();
      expect(calls, [9, 9, ...List.filled(9, 0)]);
    }
    calls.fillRange(0, calls.length, 0);
    page.value = 8.5;
    await tester.pump();
    expect(calls, [9, 9, 0, 0, 0, 0, 0, 0, 9, 9, 0]);
    expect(find.text('0 0.0 false'), findsNWidgets(9));
    expect(find.text('9 0.5 true'), findsNWidgets(9));
  });

  testWidgets('全局页码或方向的读取保留逐帧刷新，普通标题不受影响', (tester) async {
    final page = ValueNotifier(0.0);
    addTearDown(page.dispose);
    final calls = List.filled(6, 0);
    Widget host(bool watch) => _host(
      MagicIndicator(
        animation: page,
        navigator: CommonNavigator(
          adjustMode: true,
          titles: List.generate(
            6,
            (i) => MagicTitle.custom(
              contentSize: const Size(60, 30),
              builder: (_, state) {
                calls[i]++;
                if (watch && i == 3) return Text('page ${state.position.page}');
                if (watch && i == 4) return Text('forward ${state.leftToRight}');
                if (watch && i == 5) return Text('enter ${state.isEntering}');
                return Text('item $i ${state.progress}');
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(host(true));
    calls.fillRange(0, calls.length, 0);
    page.value = .4;
    await tester.pump();
    expect(calls, [1, 1, 0, 1, 1, 1]);
    expect(find.text('page 0.4'), findsOneWidget);
    page.value = .2;
    await tester.pump();
    expect(find.text('forward false'), findsOneWidget);
    expect(find.text('enter false'), findsOneWidget);
    await tester.pumpWidget(host(false));
    calls.fillRange(0, calls.length, 0);
    page.value = .1;
    await tester.pump();
    expect(calls, [1, 1, 0, 0, 0, 0]);
  });

  testWidgets('跨页时起终项选中事件即时送达，动画中途反向不会遗留选中态', (tester) async {
    final tabs = TabController(length: 12, vsync: tester);
    addTearDown(tabs.dispose);
    final events = <String>[];
    final listener = MagicTitleListener(
      onSelected: (s) => events.add('in ${s.index}'),
      onDeselected: (s) => events.add('out ${s.index}'),
    );
    await tester.pumpWidget(
      _host(
        MagicIndicator(
          controller: tabs,
          navigator: CommonNavigator(
            adjustMode: true,
            titles: List.generate(
              12,
              (i) => MagicTitle.custom(
                listener: listener,
                contentSize: const Size(50, 30),
                builder: (_, s) => Text('$i ${s.isSelected} ${s.progress}'),
              ),
            ),
          ),
        ),
      ),
    );
    tabs.animateTo(11, duration: const Duration(seconds: 1), curve: Curves.linear);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 480));
    expect(events, unorderedEquals(['out 0', 'in 11']));
    expect(find.text('11 true 0.0'), findsOneWidget);
    expect(find.text('5 false 0.0'), findsOneWidget);
    tabs.animateTo(1);
    await tester.pumpAndSettle();
    expect(events, unorderedEquals(['out 0', 'in 11', 'out 11', 'in 1']));
    expect(find.text('1 true 1.0'), findsOneWidget);
    expect(find.text('11 false 0.0'), findsOneWidget);
  });
}
