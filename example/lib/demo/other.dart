part of 'app.dart';

Widget _dynamicExample(Widget pager, List<String> pages, VoidCallback randomPage, String? toast) =>
    Stack(
      children: [
        Column(
          children: [
            ColoredBox(
              color: const Color(0xffd43d3d),
              child: MagicIndicator(
                navigator: CommonNavigator(titles: _clipTitles(pages), skimOver: true),
              ),
            ),
            Expanded(child: pager),
            _DemoButton(label: 'random page', onPressed: randomPage),
          ],
        ),
        if (toast != null)
          Positioned(
            left: 0,
            right: 0,
            bottom: 64,
            child: IgnorePointer(
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: const ShapeDecoration(
                    color: Color(0xcc333333),
                    shape: StadiumBorder(),
                  ),
                  child: Text(toast, style: const TextStyle(color: _white, fontSize: 14)),
                ),
              ),
            ),
          ),
      ],
    );

Widget _onlyIndicatorExample(Widget pager) {
  final slots = List<MagicTitle>.filled(_noTab.length, const MagicTitle.empty());
  return _topRows([
    _row(
      MagicIndicator(
        height: 5,
        interactive: false,
        navigator: CommonNavigator(
          titles: slots,
          adjustMode: true,
          indicator: const LinePagerIndicator(lineHeight: 5, colors: [_cyan]),
        ),
      ),
      background: _light,
    ),
    _row(
      MagicIndicator(
        height: 5,
        interactive: false,
        navigator: CommonNavigator(
          titles: slots,
          adjustMode: true,
          indicator: const TriangularPagerIndicator(
            reverse: true,
            lineHeight: 2,
            triangleHeight: 5,
            lineColor: _red,
          ),
        ),
      ),
      gap: 45,
    ),
  ], pager);
}

// IndexedStack 保留各页状态，模拟 Fragment 的 hide/show。内容立即切换，
// 与滑动页面不同，这里只让胶囊执行时长 150ms 的插值动画。
class _FragmentExample extends StatelessWidget {
  const _FragmentExample();

  @override
  Widget build(BuildContext context) {
    final tabs = DefaultTabController.of(context);
    return _topRows(
      [_row(_pill(independent: true))],
      ListenableBuilder(
        listenable: tabs,
        builder: (context, child) => IndexedStack(
          index: tabs.index,
          children: [
            for (final name in _fixed)
              Center(
                child: Text(
                  name,
                  style: const TextStyle(color: Color(0x8a000000), fontSize: 14, letterSpacing: 0),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

Widget _layoutExample(Widget pager) => Column(
  children: [
    Expanded(child: pager),
    ColoredBox(
      color: _black,
      child: MagicIndicator(
        height: 65,
        navigator: CommonNavigator(
          adjustMode: true,
          titles: [
            for (final name in _custom)
              MagicTitle.custom(
                contentSize: const Size(68, 44),
                semanticLabel: name,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                builder: (context, state) => Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Transform.scale(
                          scale: .8 + .5 * state.progress,
                          child: Image.asset(
                            'assets/launcher/ic_launcher.png',
                            width: 20,
                            height: 20,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          name,
                          style: TextStyle(
                            color: state.isSelected ? _white : _light,
                            fontSize: 14,
                            letterSpacing: 0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  ],
);

// Android RelativeLayout 使用 layout_above，视觉顺序从上到下是 3、2、1。
Widget _navigatorExample(Widget pager) => Stack(
  fit: StackFit.expand,
  children: [
    pager,
    Align(
      alignment: Alignment.bottomCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MagicIndicator(
            navigator: ScaleCircleNavigator(
              itemCount: _channels.length,
              normalColor: _light,
              selectedColor: const Color(0xff444444),
            ),
          ),
          MagicIndicator(
            navigator: CircleNavigator(itemCount: _channels.length, followTouch: false),
          ),
          MagicIndicator(navigator: CircleNavigator(itemCount: _channels.length)),
        ],
      ),
    ),
  ],
);
