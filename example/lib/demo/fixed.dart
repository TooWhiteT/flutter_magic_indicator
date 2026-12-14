part of 'app.dart';

// FixedTabExampleActivity 和 BadgeTabExampleActivity 共用四个标题样式。
// 两页的最后一行不同，固定页使用独立回弹，角标页使用正常的整项宽度。
Widget _fixedExample(BuildContext context, Widget pager, {required bool badges}) {
  final first = [
    for (var i = 0; i < _fixed.length; i++)
      MagicTitle(
        _fixed[i],
        normalColor: const Color(0x88ffffff),
        contentInsets: _inkInsets,
        padding: _textPadding,
        selectedColor: _white,
        badge: !badges
            ? null
            : i == 2
            ? _dot(BadgeDismiss.tap)
            : MagicBadge(
                x: i == 0 ? BadgeX.contentLeft : BadgeX.contentRight,
                offset: const Offset(-6, 0),
                dismiss: BadgeDismiss.tap,
                child: _countBadge(i + 1),
              ),
      ),
  ];
  const weights = [2.0, 1.2, 1.0];
  final weighted = [
    for (var i = 0; i < _fixed.length; i++)
      MagicTitle(
        _fixed[i],
        weight: weights[i],
        style: _largeStyle,
        contentInsets: _inkInsets,
        padding: _textPadding,
        normalColor: const Color(0xff616161),
        selectedColor: _orange,
        transition: TitleTransition.scale,
        badge: badges && i == 1 ? _dot(BadgeDismiss.selected) : null,
      ),
  ];
  return _topRows([
    _row(
      MagicIndicator(
        navigator: CommonNavigator(
          titles: first,
          shrinkWrap: true,
          indicator: _blueLine,
          dividerWidth: 1 / MediaQuery.devicePixelRatioOf(context),
          dividerInset: 15,
          dividerColor: _white,
        ),
      ),
      background: _slate,
    ),
    _row(
      MagicIndicator(
        navigator: CommonNavigator(titles: weighted, adjustMode: true, indicator: _orangeLine),
      ),
      background: _white,
    ),
    _row(_pill()),
    _row(
      MagicIndicator(
        selectionDuration: badges ? Duration.zero : const Duration(milliseconds: 300),
        selectionCurve: const MagicOvershootCurve(2),
        navigator: CommonNavigator(
          shrinkWrap: true,
          dividerWidth: 15,
          titles: [
            for (final name in _fixed)
              MagicTitle(name, normalColor: _gray, selectedColor: _white, padding: _textPadding),
          ],
          indicator: LinePagerIndicator(
            mode: badges ? LineMode.matchEdge : LineMode.exactly,
            colors: const [_white],
          ),
        ),
      ),
      background: _black,
    ),
  ], pager);
}

MagicBadge _dot(BadgeDismiss dismiss) => MagicBadge(
  x: BadgeX.center,
  y: BadgeY.contentBottom,
  offset: const Offset(-3, 2),
  dismiss: dismiss,
  child: const SizedBox.square(
    dimension: 6,
    child: DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, color: Color(0xffcc0000)),
    ),
  ),
);

Widget _countBadge(int number) => Container(
  width: 12,
  height: 12,
  alignment: Alignment.center,
  decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xffcc0000)),
  child: FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      '$number',
      style: const TextStyle(color: _white, fontSize: 8, height: 1, letterSpacing: 0),
    ),
  ),
);

// 45 高的外框内，选中胶囊上下各保留 1 的描边宽度。
Widget _pill({bool independent = false}) => MagicIndicator(
  tapDuration: independent ? const Duration(milliseconds: 150) : null,
  tapCurve: independent ? const MagicCosineCurve() : const PowerCurve(2.5, decelerate: true),
  navigator: CommonNavigator(
    shrinkWrap: true,
    decoration: BoxDecoration(
      border: Border.all(color: _wine),
      borderRadius: BorderRadius.circular(22.5),
    ),
    titles: [
      for (final label in _fixed)
        MagicTitle(
          label,
          transition: TitleTransition.clip,
          style: _clipStyle,
          normalColor: _red,
          selectedColor: _white,
        ),
    ],
    indicator: const LinePagerIndicator(
      lineHeight: 43,
      roundRadius: 21.5,
      yOffset: 1,
      colors: [_wine],
    ),
  ),
);
