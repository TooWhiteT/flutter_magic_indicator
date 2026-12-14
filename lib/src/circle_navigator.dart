part of '../flutter_magic_indicator.dart';

/// 不显示标题的圆点导航，支持空心轨道与实心选中点。
///
/// 跟手时直接通过画布重绘移动圆点。关闭 [followTouch] 后只在选中项
/// 变化时请求重绘。读屏页码与增减操作始终跟随逻辑选中项。
class CircleNavigator extends MagicNavigator {
  /// 绘制 [itemCount] 个半径为 [radius] 的空心圆。
  ///
  /// [spacing] 是相邻圆之间的净空，[strokeWidth] 为轮廓宽度。
  /// [followTouch] 决定选中点是否随页移动。[curve] 只改变页内运动。
  /// 点击两点之间的空隙时选择距离最近的圆。
  const CircleNavigator({
    required this.itemCount,
    this.radius = 3,
    this.spacing = 8,
    this.strokeWidth = 1,
    this.color = const Color(0xffff0000),
    this.followTouch = true,
    this.curve = Curves.linear,
    this.touchable = true,
  }) : assert(itemCount >= 0 && radius > 0 && spacing >= 0 && strokeWidth >= 0);

  /// 对应的页面数量，必须非负。
  @override
  final int itemCount;

  /// 空心圆与实心选中点的半径，默认为 3。
  final double radius;

  /// 两个相邻圆边缘之间的距离，默认为 8。
  final double spacing;

  /// 空心轨道的描边宽度，默认为 1。
  final double strokeWidth;

  /// 轨道和移动圆点的颜色。
  final Color color;

  /// 是否随拖动连续移动，默认开启。设为 `false` 时点击立即跳到目标点。
  ///
  /// 与 [TabBarView] 共用控制器和 [ScrollNotificationObserver] 时，关闭跟手后
  /// 拖动相邻页会保留原选中点，松手吸附的第一帧按实际方向跳到目标点。
  /// 轻拖回弹时保持原位，短距离快速甩动也能提前切换。Scaffold 通常已提供
  /// 该观察器，若收不到分页通知，则按 [TabController.index] 的变化更新。
  final bool followTouch;

  /// 选中圆横向移动时的页内插值曲线。
  final Curve curve;

  /// 是否允许点按圆点跳页，默认启用。
  final bool touchable;

  double get _edge => radius + strokeWidth;
  // 原版为两侧各预留一个描边宽度，但首圆圆心只向内移动半个描边。
  double get _firstCenter => radius + strokeWidth / 2;
  double get _step => radius * 2 + spacing;

  @override
  Widget build(
    BuildContext context,
    ValueListenable<MagicPosition> position,
    ValueChanged<int> select,
  ) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final width = _edge * 2 + _step * (itemCount - 1);
    return LayoutBuilder(
      builder: (context, constraints) => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: width,
            height: constraints.maxHeight.isFinite ? constraints.maxHeight : _edge * 2,
            child: _CircleLayer(
              nav: this,
              position: position,
              select: select,
              rtl: rtl,
              width: width,
            ),
          ),
        ),
      ),
    );
  }
}

/// 自定义导航示例中的缩放圆点，每个圆同时改变半径和颜色。
class ScaleCircleNavigator extends CircleNavigator {
  /// 设置 [minRadius]、[maxRadius] 和 [normalColor]、[selectedColor] 两组端点。
  ///
  /// [minRadius] 默认 3，决定未选中半径和相邻圆心之间的距离。
  /// [spacing] 按最小圆计算。开启 [followTouch] 后，[curve] 作用于放大进度，
  /// 跨页时沿途的圆也依次放大再缩小。
  /// [itemCount] 和 [touchable] 含义与 [CircleNavigator.new] 相同。
  const ScaleCircleNavigator({
    required super.itemCount,
    double minRadius = 3,
    this.maxRadius = 5,
    this.normalColor = const Color(0xffcccccc),
    this.selectedColor = const Color(0xff888888),
    super.spacing,
    super.followTouch,
    super.curve,
    super.touchable,
  }) : assert(maxRadius >= minRadius),
       super(radius: minRadius);

  /// 完全选中时的半径，默认 5，不得小于未选中半径。
  final double maxRadius;

  /// 未选中的圆点颜色。
  final Color normalColor;

  /// 选中圆点的最终颜色。
  final Color selectedColor;

  @override
  double get _edge => maxRadius;

  @override
  double get _firstCenter => maxRadius;
}

// 将连续页码和离散的选中项分开。手势区域与画布作为静态 child 保留，
// 只有读屏标签和可用的增减动作需要在选中项改变时重新构建。
class _CircleLayer extends StatefulWidget {
  const _CircleLayer({
    required this.nav,
    required this.position,
    required this.select,
    required this.rtl,
    required this.width,
  });

  final CircleNavigator nav;
  final ValueListenable<MagicPosition> position;
  final ValueChanged<int> select;
  final bool rtl;
  final double width;

  @override
  State<_CircleLayer> createState() => _CircleLayerState();
}

class _CircleLayerState extends State<_CircleLayer> {
  late final _selected = ValueNotifier(widget.position.value.selectedIndex);

  @override
  void initState() {
    super.initState();
    widget.position.addListener(_syncSelection);
  }

  @override
  void didUpdateWidget(_CircleLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.position != widget.position) {
      oldWidget.position.removeListener(_syncSelection);
      widget.position.addListener(_syncSelection);
      _syncSelection();
    }
  }

  void _syncSelection() {
    _selected.value = widget.position.value.selectedIndex;
  }

  void _tap(TapUpDetails event) {
    final nav = widget.nav;
    final x = event.localPosition.dx;
    final logicalX = widget.rtl ? widget.width - x : x;
    final i = ((logicalX - nav._firstCenter) / nav._step).round();
    widget.select(i.clamp(0, nav.itemCount - 1));
  }

  @override
  Widget build(BuildContext context) {
    final nav = widget.nav;
    return ValueListenableBuilder<int>(
      valueListenable: _selected,
      builder: (context, index, child) => Semantics(
        label: '${index + 1} / ${nav.itemCount}',
        onIncrease: nav.touchable && index < nav.itemCount - 1
            ? () => widget.select(index + 1)
            : null,
        onDecrease: nav.touchable && index > 0 ? () => widget.select(index - 1) : null,
        child: child,
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTapUp: nav.touchable ? _tap : null,
        // 同屏展示多排导航时，跟手行的重绘无需连带绘制静止行。
        child: RepaintBoundary(
          child: CustomPaint(painter: _CirclePainter(nav, widget.position, _selected, widget.rtl)),
        ),
      ),
    );
  }

  @override
  void dispose() {
    widget.position.removeListener(_syncSelection);
    _selected.dispose();
    super.dispose();
  }
}

class _CirclePainter extends CustomPainter {
  _CirclePainter(this.nav, this.position, ValueListenable<int> selected, this.rtl)
    : super(repaint: nav.followTouch ? position : selected);

  final CircleNavigator nav;
  final ValueListenable<MagicPosition> position;
  final bool rtl;
  final _brush = Paint();
  Size? _lastSize;
  late List<Offset> _centers;

  Offset _point(num index, Size size) {
    final x = nav._firstCenter + index * nav._step;
    return Offset(rtl ? size.width - x : x, size.height / 2);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final frame = position.value;
    final config = nav;
    // 样式、方向或控制器改变会替换绘制器。连续动画只需更新活动点。
    if (_lastSize != size) {
      _centers = List.generate(config.itemCount, (i) => _point(i, size), growable: false);
      _lastSize = size;
    }
    if (config is ScaleCircleNavigator) {
      final start = frame.index;
      for (var i = 0; i < config.itemCount; i++) {
        // 只有相邻两项可能处于过渡中。保持原始绘制顺序以支持重叠圆点。
        if (config.followTouch && (i == start || i == start + 1)) {
          final t = config.curve.transform(frame.progress(i, skimOver: true));
          _brush.color = _argb(config.normalColor, config.selectedColor, t);
          canvas.drawCircle(_centers[i], _mix(config.radius, config.maxRadius, t), _brush);
        } else {
          final active = !config.followTouch && i == frame.selectedIndex;
          _brush.color = active ? config.selectedColor : config.normalColor;
          canvas.drawCircle(_centers[i], active ? config.maxRadius : config.radius, _brush);
        }
      }
      return;
    }

    _brush
      ..style = PaintingStyle.stroke
      ..strokeWidth = config.strokeWidth
      ..color = config.color;
    for (final center in _centers) {
      canvas.drawCircle(center, config.radius, _brush);
    }
    final center = config.followTouch
        ? _point(frame.index + config.curve.transform(frame.offset), size)
        : _centers[frame.selectedIndex];
    canvas.drawCircle(center, config.radius, _brush..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(_CirclePainter oldDelegate) =>
      oldDelegate.nav != nav || oldDelegate.position != position || oldDelegate.rtl != rtl;
}
