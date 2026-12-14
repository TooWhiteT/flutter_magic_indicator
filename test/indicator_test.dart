import 'package:flutter_magic_indicator/flutter_magic_indicator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _items = [MagicTitle('One'), MagicTitle('Two'), MagicTitle('Three')];

MagicPosition _position(double page) =>
    MagicPosition(page: page, selectedIndex: 2, previousIndex: 0, changing: true, forward: true);

IndicatorFrame _frame(double page) => IndicatorFrame(
  position: _position(page),
  size: const Size(200, 45),
  positions: const [
    PositionData(Rect.fromLTWH(0, 0, 80, 45), Rect.fromLTWH(10, 12, 60, 21)),
    PositionData(Rect.fromLTWH(80, 0, 120, 45), Rect.fromLTWH(100, 12, 80, 21)),
  ],
);

Widget _host(Widget child, {TextDirection direction = TextDirection.ltr}) => MaterialApp(
  home: Scaffold(
    body: Directionality(textDirection: direction, child: child),
  ),
);

void main() {
  group('原版插值和坐标', () {
    test('整项、内容、定宽三种模式按相邻项的实际宽度插值', () {
      final frame = _frame(.5);
      expect(
        const LinePagerIndicator(xOffset: 2).rectFor(frame),
        const Rect.fromLTRB(42, 42, 138, 45),
      );
      expect(
        const LinePagerIndicator(mode: LineMode.wrapContent).rectFor(frame),
        const Rect.fromLTRB(55, 42, 125, 45),
      );
      expect(
        const LinePagerIndicator(mode: LineMode.exactly, yOffset: 3).rectFor(frame),
        const Rect.fromLTRB(85, 39, 95, 42),
      );
    });

    test('线段两端按不同速度运动，原版从顶部 5 开始绘制', () {
      const line = LinePagerIndicator(
        startCurve: PowerCurve(1),
        endCurve: PowerCurve(1.6, decelerate: true),
        yOffset: 39,
        lineHeight: 1,
      );
      final r = line.rectFor(_frame(.5));
      expect(r.left, 20);
      expect(r.right, closeTo(186.94174, .001));
      expect(r.top, 5);
      expect(r.bottom, 6);
    });

    test('回弹坐标允许越过两端，负数按向下取整得到局部进度', () {
      final left = _frame(-.25);
      expect(left.position.index, -1);
      expect(left.position.offset, .75);
      expect(left.center(), 20);
      expect(_frame(1.25).center(), 170);
      expect(const MagicOvershootCurve().transform(.6), greaterThan(1));
      expect(const MagicCosineCurve().transform(.5), closeTo(.5, .00001));
    });

    test('跨页时可以选择是否点亮途经标题', () {
      final p = _position(1.2);
      expect(p.progress(1), 0);
      expect(p.progress(1, skimOver: true), closeTo(.8, .001));
      expect(p.progress(2), closeTo(.2, .001));
    });

    test('通道使用 Java 截断算法，列表循环且空列表退回黑色', () {
      const colors = [Color(0xffff0000), Color(0xff0000ff)];
      expect(_frame(.5).color(colors), const Color(0xff80007f));
      expect(_frame(1.5).color(colors), const Color(0xff7f0080));
      expect(_frame(2).color(colors), colors[0]);
      expect(_frame(0).color([]), const Color(0xff000000));
    });

    test('14 个角标锚点和额外偏移', () {
      const data = PositionData(Rect.fromLTRB(10, 0, 130, 44), Rect.fromLTRB(30, 8, 110, 36));
      expect(
        [for (final x in BadgeX.values) MagicBadge(child: const SizedBox(), x: x).resolve(data).dx],
        [10, 30, 20, 70, 110, 120, 130],
      );
      expect(
        [for (final y in BadgeY.values) MagicBadge(child: const SizedBox(), y: y).resolve(data).dy],
        [0, 8, 4, 22, 36, 40, 44],
      );
      expect(
        const MagicBadge(child: SizedBox(), offset: Offset(-6, 0)).resolve(data),
        const Offset(104, 8),
      );
    });
  });

  testWidgets('PageController 初始页、点击、手动翻页和释放', (tester) async {
    final pages = PageController(initialPage: 1);
    final selected = <int>[];
    final taps = <int>[];
    await tester.pumpWidget(
      _host(
        Column(
          children: [
            MagicIndicator(
              pageController: pages,
              onSelected: selected.add,
              onTap: taps.add,
              navigator: const CommonNavigator(titles: _items, adjustMode: true),
            ),
            Expanded(
              child: PageView(controller: pages, children: const [Text('A'), Text('B'), Text('C')]),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(pages.page, 1);
    await tester.tap(find.text('Three'));
    await tester.pumpAndSettle();
    expect(pages.page, 2);
    expect(taps, [2]);
    expect(selected, [2]);
    await tester.drag(find.byType(PageView), const Offset(650, 0));
    await tester.pumpAndSettle();
    expect(pages.page, 1);
    expect(selected, [2, 1]);
    await tester.pumpWidget(const SizedBox());
    expect(pages.hasClients, isFalse);
    pages.dispose();
  });

  testWidgets('标题和圆点在吸附开始时选中同一项，回弹及停稳不重复发出选中事件', (tester) async {
    final tabs = TabController(length: 3, vsync: tester);
    addTearDown(tabs.dispose);
    final selected = <int>[];
    final dots = <int>[];
    final changes = <String>[];
    final listener = MagicTitleListener(
      onSelected: (state) => changes.add('in ${state.index}'),
      onDeselected: (state) => changes.add('out ${state.index}'),
    );
    await tester.pumpWidget(
      _host(
        Column(
          children: [
            MagicIndicator(
              controller: tabs,
              onSelected: selected.add,
              navigator: CommonNavigator(
                titles: [
                  for (final name in ['One', 'Two', 'Three'])
                    MagicTitle(name, transition: TitleTransition.simple, listener: listener),
                ],
              ),
            ),
            MagicIndicator(
              controller: tabs,
              navigator: const CircleNavigator(itemCount: 3, followTouch: false),
              onSelected: dots.add,
            ),
            Expanded(
              child: TabBarView(
                controller: tabs,
                children: const [Text('A'), Text('B'), Text('C')],
              ),
            ),
          ],
        ),
      ),
    );
    final body = find.byType(TabBarView);
    await tester.drag(body, const Offset(-150, 0));
    await tester.pumpAndSettle();
    expect(selected, isEmpty);
    expect(dots, isEmpty);
    expect(changes, isEmpty);

    for (final target in [1, 0]) {
      await tester.fling(body, Offset(target == 1 ? -160 : 160, 0), 1600);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tabs.index, 1 - target);
      expect((tabs.animation!.value - target).abs(), greaterThan(.5));
      expect(selected, [target]);
      expect(dots, [target]);
      expect(changes, unorderedEquals(['out ${1 - target}', 'in $target']));
      selected.clear();
      dots.clear();
      changes.clear();
      await tester.pumpAndSettle();
      expect(tabs.index, target);
      expect(selected, isEmpty);
      expect(dots, isEmpty);
      expect(changes, isEmpty);
    }
  });

  testWidgets('非滑动驱动和反向移动，事件只派发给状态变化的标题', (tester) async {
    final offset = ValueNotifier(0.0);
    addTearDown(offset.dispose);
    final events = <String>[];
    final listener = MagicTitleListener(
      onEnter: (s) => events.add('enter ${s.enterPercent} ${s.leftToRight}'),
      onLeave: (s) => events.add('leave ${s.leavePercent} ${s.leftToRight}'),
      onSelected: (s) => events.add('in ${s.index}'),
      onDeselected: (s) => events.add('out ${s.index}'),
    );
    await tester.pumpWidget(
      _host(
        MagicIndicator(
          animation: offset,
          onTap: (index) => offset.value = index.toDouble(),
          navigator: CommonNavigator(
            titles: [
              const MagicTitle('A', transition: TitleTransition.clip),
              MagicTitle('B', listener: listener, transition: TitleTransition.clip),
            ],
          ),
        ),
      ),
    );
    offset.value = .75;
    await tester.pump();
    expect(find.text('B'), findsNWidgets(2));
    offset.value = .25;
    await tester.pump();
    expect(events, ['in 1', 'enter 0.75 true', 'out 1', 'leave 0.75 false']);
    await tester.tap(find.text('B').first);
    await tester.pumpAndSettle();
    expect(offset.value, 1);
    expect(find.text('B'), findsOneWidget);
  });

  testWidgets('定宽布局按权重分配，RTL 下跟随逻辑起点', (tester) async {
    final offset = ValueNotifier(.5);
    addTearDown(offset.dispose);
    Rect? rect;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 420,
          child: MagicIndicator(
            animation: offset,
            navigator: CommonNavigator(
              adjustMode: true,
              titles: const [
                MagicTitle('A', weight: 2),
                MagicTitle('B', weight: 1.2),
                MagicTitle('C'),
              ],
              indicator: CommonPagerIndicator(draw: (canvas, bounds, frame) => rect = bounds),
            ),
          ),
        ),
        direction: TextDirection.rtl,
      ),
    );
    expect(rect, isNotNull);
    expect(rect!.width, closeTo(160, .001));
    expect(rect!.left, closeTo(160, .001));
    expect(tester.getCenter(find.text('A')).dx, greaterThan(tester.getCenter(find.text('C')).dx));
  });

  testWidgets('跨页动画中断后从当前位置继续，终点可越界回弹', (tester) async {
    final controller = TabController(length: 3, vsync: tester);
    final frames = <double>[];
    await tester.pumpWidget(
      _host(
        MagicIndicator(
          controller: controller,
          onScrolled: (p) => frames.add(p.page),
          selectionCurve: const MagicOvershootCurve(),
          selectionDuration: const Duration(milliseconds: 300),
          navigator: const CommonNavigator(titles: _items, indicator: LinePagerIndicator()),
        ),
      ),
    );
    await tester.tap(find.text('Three'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 180));
    expect(frames.last, greaterThan(2));
    final before = frames.last;
    await tester.tap(find.text('One'));
    await tester.pump();
    expect(frames.last, closeTo(before, .001));
    await tester.pumpAndSettle();
    expect(frames.last, 0);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });

  testWidgets('按 ID 恢复新消息，重建相同数据不恢复已消除角标', (tester) async {
    final offset = ValueNotifier(0.0);
    addTearDown(offset.dispose);
    Widget host(int id) => _host(
      MagicIndicator(
        animation: offset,
        navigator: CommonNavigator(
          titles: [
            MagicTitle(
              'A',
              badge: MagicBadge(child: const Text('unread'), id: id, dismiss: BadgeDismiss.tap),
            ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(host(1));
    await tester.tap(find.text('A'));
    await tester.pumpWidget(host(1));
    expect(find.text('unread'), findsNothing);
    await tester.pumpWidget(host(2));
    expect(find.text('unread'), findsOneWidget);
  });

  testWidgets('动画中重绑控制器不会把新初始页事件发给旧标题', (tester) async {
    final a = TabController(length: 3, vsync: tester);
    final b = TabController(length: 2, vsync: tester, initialIndex: 1);
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    final events = <int>[];
    Widget host(TabController tabs) => _host(
      MagicIndicator(
        controller: tabs,
        navigator: CommonNavigator(
          centerEdges: true,
          titles: [
            for (var i = 0; i < tabs.length; i++)
              MagicTitle(
                'Tab $i',
                listener: MagicTitleListener(onSelected: (s) => events.add(s.index)),
              ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(host(a));
    a.animateTo(2);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(events, [2]);
    await tester.pumpWidget(host(b));
    await tester.pumpAndSettle();
    expect(events, [2]);
    expect(tester.getCenter(find.text('Tab 1')).dx, closeTo(400, 1));
    b.index = 0;
    await tester.pumpAndSettle();
    expect(events, [2, 0]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('替换控制器后解除旧监听，空数据可安全挂载', (tester) async {
    final a = ValueNotifier(0.0);
    final b = ValueNotifier(1.0);
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    Widget host(ValueNotifier<double> position) => _host(
      MagicIndicator(
        animation: position,
        navigator: const CommonNavigator(
          centerEdges: true,
          titles: _items,
          indicator: TestPagerIndicator(),
        ),
      ),
    );
    await tester.pumpWidget(host(a));
    await tester.pumpWidget(host(b));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('Two')).dx, closeTo(400, 1));
    a.value = 2;
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('Two')).dx, closeTo(400, 1));
    await tester.pumpWidget(_host(const MagicIndicator(navigator: CommonNavigator(titles: []))));
    expect(find.text('Two'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
