part of 'app.dart';

// 与 ScrollableTabExampleActivity 的九个 initMagicIndicator 方法一一对应。
// 每行只改变样式和滚动策略，页面选择和连续进度来自同一个 DefaultTabController。
/// 构建原版的九行滚动示例，供菜单页和真机性能测试共用。
///
/// [pager] 是下方内容区。父组件需提供长度为 11 的 DefaultTabController。
Widget buildScrollableExample(Widget pager) {
  Widget bar(
    Color background,
    List<MagicTitle> titles,
    PagerIndicator? indicator, {
    double pivot = .5,
    bool centerEdges = false,
    bool skimOver = false,
  }) {
    return _row(
      MagicIndicator(
        navigator: CommonNavigator(
          titles: titles,
          scrollPivotX: pivot,
          centerEdges: centerEdges,
          skimOver: skimOver,
          indicator: indicator,
        ),
      ),
      background: background,
    );
  }

  final bars = [
    // 1. 两端各加半屏，第一页和最后一页也可以滚到正中。
    bar(const Color(0xffd43d3d), _clipTitles(_channels), null, centerEdges: true, skimOver: true),
    // 2. 滚动目标位于视口四分之一，横线的宽度固定为 10。
    bar(
      _green,
      _titles(const Color(0xffc8e6c9), _white, size: 12, transition: TitleTransition.simple),
      const LinePagerIndicator(mode: LineMode.exactly, yOffset: 3, colors: [_white]),
      pivot: .25,
    ),
    // 3. 仅覆盖文字宽度。
    bar(
      _black,
      _titles(_gray, _white),
      const LinePagerIndicator(mode: LineMode.wrapContent, colors: [_white]),
    ),
    // 4. 含两侧各 10 的内边距。
    bar(_slate, _titles(const Color(0x88ffffff), _white), _blueLine),
    // 5. 上方橙色线条，两端使用不同速度。
    bar(
      _white,
      _titles(const Color(0xff616161), _orange, size: 18, transition: TitleTransition.scale),
      _orangeLine,
      pivot: .8,
    ),
    // 6. 五种颜色逐页循环，两个圆和贝塞尔曲线一起过渡。
    bar(
      _white,
      _titles(_gray, _black, size: 18, transition: TitleTransition.scale),
      const BezierPagerIndicator(
        colors: [
          Color(0xffff4a42),
          Color(0xfffcde64),
          Color(0xff73e8f4),
          Color(0xff76b0ff),
          Color(0xffc683fe),
        ],
      ),
    ),
    // 7. 超过一半进度才切换文字颜色。
    bar(
      const Color(0xfffafafa),
      _titles(const Color(0xff9e9e9e), _green, transition: TitleTransition.flip),
      const LinePagerIndicator(
        mode: LineMode.exactly,
        lineHeight: 6,
        lineWidth: 10,
        roundRadius: 3,
        startCurve: PowerCurve(1),
        endCurve: PowerCurve(2, decelerate: true),
        colors: [_green],
      ),
      pivot: .65,
    ),
    // 8. 背景包裹文字。
    bar(
      _white,
      _titles(const Color(0xff333333), _red, transition: TitleTransition.simple),
      const WrapPagerIndicator(fillColor: Color(0xffebe4e3)),
      pivot: .35,
    ),
    // 9. 三角形始终对齐标题中心。
    bar(
      _white,
      _titles(const Color(0xff333333), _red, transition: TitleTransition.simple),
      const TriangularPagerIndicator(lineColor: _red),
      pivot: .15,
    ),
  ];
  return LayoutBuilder(
    builder: (context, box) => Column(
      children: [
        Expanded(
          child: SingleChildScrollView(child: Column(children: bars)),
        ),
        SizedBox(height: math.min(100, box.maxHeight * .45), child: pager),
      ],
    ),
  );
}

const _blueLine = LinePagerIndicator(colors: [_cyan]);
const _orangeLine = LinePagerIndicator(
  startCurve: PowerCurve(1),
  endCurve: PowerCurve(1.6, decelerate: true),
  yOffset: 39,
  lineHeight: 1,
  colors: [_orange],
);

// Android TextView 的内容框用字体 top/bottom 并扣除左右字面外的空白。
// Flutter 的 TextPainter 给出排版占位，两者的差值只作用于示例的内容锚点。
const _inkInsets = EdgeInsets.symmetric(horizontal: .5, vertical: -1.25);
const _textPadding = EdgeInsets.only(left: 10, right: 10, top: 1);
const _clipStyle = TextStyle(fontSize: 16, letterSpacing: -.12);
const _largeStyle = TextStyle(fontSize: 18, letterSpacing: -.07);

List<MagicTitle> _titles(
  Color normal,
  Color selected, {
  double size = 14,
  TitleTransition transition = TitleTransition.color,
}) => [
  for (final name in _channels)
    MagicTitle(
      name,
      transition: transition,
      style: size == 18
          ? _largeStyle
          : TextStyle(fontSize: size, letterSpacing: size == 12 ? .16 : 0),
      padding: _textPadding,
      contentInsets: _inkInsets,
      normalColor: normal,
      selectedColor: selected,
    ),
];

List<MagicTitle> _clipTitles(List<String> labels) => [
  for (final name in labels)
    MagicTitle(
      name,
      transition: TitleTransition.clip,
      style: _clipStyle,
      normalColor: const Color(0xfff2c4c4),
      selectedColor: _white,
    ),
];
