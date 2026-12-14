part of '../flutter_magic_indicator.dart';

/// 一项标题在整行内容坐标系中的外框和内容框。
@immutable
class PositionData {
  /// 保存 [bounds] 点击区域与 [content] 内容区域，二者都未减去滚动量。
  const PositionData(this.bounds, this.content);

  /// 包含内边距但不含分隔线的完整标题区域。
  final Rect bounds;

  /// 文本或自定义内容在缩放前的区域，角标不影响此矩形。
  final Rect content;

  /// 返回将内外两个矩形同时平移 [offset] 后的新位置。
  PositionData shift(Offset offset) => PositionData(bounds.shift(offset), content.shift(offset));
}

/// 绘制一帧指示器所需的布局数据和连续页码。
@immutable
class IndicatorFrame {
  /// 以 [positions] 的索引顺序解释 [position]，在 [size] 范围内绘制。
  ///
  /// [direction] 决定越界回弹时的外推方向。绘制时 [positions] 必须非空。
  const IndicatorFrame({
    required this.position,
    required this.positions,
    required this.size,
    this.direction = TextDirection.ltr,
  });

  /// 动画快照，包含控制器选中项及实际页码。
  final MagicPosition position;

  /// 所有标题的静态测量结果，顺序与标题列表一致。
  final List<PositionData> positions;

  /// 画布完整尺寸，滚动模式下宽度可能大于可见区域。
  final Size size;

  /// 标题从左到右或从右到左的布局顺序。
  final TextDirection direction;

  /// 返回 [index] 对应的坐标，越界时按最近的端点宽度继续外推。
  ///
  /// 回弹可短暂越过首尾项。这里保留原版的虚拟格子，不截断动画。
  PositionData at(int index) {
    final actual = index.clamp(0, positions.length - 1);
    final item = positions[actual];
    if (actual == index) return item;
    final delta = (index - actual) * item.bounds.width;
    return item.shift(Offset(direction == TextDirection.ltr ? delta : -delta, 0));
  }

  /// 当前区间起点的布局。
  PositionData get current => at(position.index);

  /// 当前区间终点的布局。
  PositionData get next => at(position.index + 1);

  /// 对当前和下一标题的中心横坐标按 [curve] 插值。
  double center([Curve curve = Curves.linear]) =>
      _mix(current.bounds.center.dx, next.bounds.center.dx, curve.transform(position.offset));

  /// 按标题索引循环取 [colors] 中的相邻两色，再按页内进度混色。
  Color color(List<Color> colors) {
    if (colors.isEmpty) return const Color(0xff000000);
    final index = position.index;
    return _argb(
      colors[index.abs() % colors.length],
      colors[(index + 1).abs() % colors.length],
      position.offset,
    );
  }

  Rect _edges(Rect a, Rect b, Curve start, Curve end) {
    final rtl = direction == TextDirection.rtl;
    final left = (rtl ? end : start).transform(position.offset);
    final right = (rtl ? start : end).transform(position.offset);
    return Rect.fromLTRB(
      _mix(a.left, b.left, left),
      a.top,
      _mix(a.right, b.right, right),
      a.bottom,
    );
  }
}

/// 可插拔的指示器绘制接口，等价于原版 IPagerIndicator。
///
/// 自定义实现只需根据 [IndicatorFrame] 绘制，滚动与裁剪由导航器处理。
abstract class PagerIndicator {
  /// 允许指示器以常量形式复用。
  const PagerIndicator();

  /// 在 [canvas] 中按 [frame] 绘制当前帧，坐标原点位于整行左上角。
  ///
  /// 若改变变换矩阵或剪裁区域，请成对调用 Canvas.save 和 Canvas.restore。
  void paint(Canvas canvas, IndicatorFrame frame);
}

/// 线条及通用图形的水平对齐模式。
enum LineMode {
  /// 占满整项宽度，包含左右内边距。
  matchEdge,

  /// 按内容宽度对齐，排除左右内边距。
  wrapContent,

  /// 使用固定宽度，并对齐标题中心。
  exactly,
}

Rect _horizontal(PositionData item, LineMode mode, double x, double width) {
  final area = mode == LineMode.wrapContent ? item.content : item.bounds;
  if (mode == LineMode.exactly) {
    return Rect.fromCenter(center: area.center, width: width, height: area.height);
  }
  final inset = math.min(x, area.width / 2);
  return Rect.fromLTRB(area.left + inset, area.top, area.right - inset, area.bottom);
}

/// 支持三种宽度、双色过渡与两端独立运动的横线或胶囊。
class LinePagerIndicator extends PagerIndicator {
  /// 创建线条。[mode] 决定 [lineWidth] 或 [xOffset] 是否生效。
  ///
  /// [lineHeight] 从底边上方 [yOffset] 处向上量取。[roundRadius] 只影响外观。
  /// 让 [startCurve] 加速、[endCurve] 减速可实现先拉长再收缩的动画。
  /// [colors] 依标题索引重复使用。
  const LinePagerIndicator({
    this.mode = LineMode.matchEdge,
    this.lineHeight = 3,
    this.lineWidth = 10,
    this.xOffset = 0,
    this.yOffset = 0,
    this.roundRadius = 0,
    this.colors = const [Color(0xff000000)],
    this.startCurve = Curves.linear,
    this.endCurve = Curves.linear,
  }) : assert(lineHeight >= 0 && lineWidth >= 0 && roundRadius >= 0);

  /// 线宽模式，默认为整项宽度。
  final LineMode mode;

  /// 线条高度，默认 3，增大可形成整块选中背景。
  final double lineHeight;

  /// 固定宽度模式下的静止宽度，默认 10。两端曲线不同时运动中仍会拉伸。
  final double lineWidth;

  /// 左右各自向内缩进的距离，负数表示外扩，固定宽度模式忽略。
  final double xOffset;

  /// 从整行底边向上偏移的距离，设为行高减线高即可贴顶。
  final double yOffset;

  /// 四角半径，设为线高的一半得到圆头线。
  final double roundRadius;

  /// 循环颜色列表，单色时保持不变，空列表按黑色处理。
  final List<Color> colors;

  /// 起始边的插值器，LTR 布局下控制左侧。
  final Curve startCurve;

  /// 结束边的插值器，LTR 布局下控制右侧。
  final Curve endCurve;

  /// 计算 [frame] 对应的线条矩形，方便在自定义绘制和测试中复用。
  Rect rectFor(IndicatorFrame frame) {
    final bounds = frame._edges(
      _horizontal(frame.current, mode, xOffset, lineWidth),
      _horizontal(frame.next, mode, xOffset, lineWidth),
      startCurve,
      endCurve,
    );
    return Rect.fromLTWH(
      bounds.left,
      frame.size.height - yOffset - lineHeight,
      bounds.width,
      lineHeight,
    );
  }

  @override
  void paint(Canvas canvas, IndicatorFrame frame) {
    final rect = rectFor(frame);
    if (!rect.isEmpty) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(roundRadius)),
        Paint()..color = frame.color(colors),
      );
    }
  }
}

/// 包裹文字内容的圆角背景，随不同标题的内容宽度伸缩。
class WrapPagerIndicator extends PagerIndicator {
  /// 设置 [fillColor] 填充色、内容外的 [padding] 和可选 [roundRadius]。
  ///
  /// 复现原版 Wrap 的曲线顺序，起始边取 [endCurve]，结束边取 [startCurve]。
  const WrapPagerIndicator({
    required this.fillColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    this.roundRadius,
    this.startCurve = Curves.linear,
    this.endCurve = Curves.linear,
  }) : assert(roundRadius == null || roundRadius >= 0);

  /// 选中块的背景色，通常应与选中的文字颜色有足够对比度。
  final Color fillColor;

  /// 相对内容框向外扩张的距离，默认水平 10、垂直 6。
  final EdgeInsets padding;

  /// 圆角半径，留空时自动取当前背景高度的一半。
  final double? roundRadius;

  /// 原版起始插值器，控制逻辑结束边，默认线性。
  final Curve startCurve;

  /// 原版结束插值器，控制逻辑起始边，默认线性。
  final Curve endCurve;

  @override
  void paint(Canvas canvas, IndicatorFrame frame) {
    final rect = padding.inflateRect(
      frame._edges(frame.current.content, frame.next.content, endCurve, startCurve),
    );
    if (rect.isEmpty) return;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(roundRadius ?? rect.height / 2)),
      Paint()..color = fillColor,
    );
  }
}

/// 由两颗变径圆和两条二次贝塞尔曲线组成的黏连指示器。
class BezierPagerIndicator extends PagerIndicator {
  /// 创建可拉伸的圆点，半径在 [minRadius] 与 [maxRadius] 之间切换。
  ///
  /// [startCurve]、[endCurve] 分别驱动两圆的位置，并交叉控制半径。
  /// [colors] 采用原版逐通道插值，[yOffset] 以较大圆的底部为基准。
  const BezierPagerIndicator({
    this.maxRadius = 3.5,
    this.minRadius = 2,
    this.yOffset = 1.5,
    this.colors = const [Color(0xff000000)],
    this.startCurve = const PowerCurve(1),
    this.endCurve = const PowerCurve(1, decelerate: true),
  }) : assert(minRadius >= 0 && maxRadius >= minRadius);

  /// 停稳时的大圆半径，默认 3.5。
  final double maxRadius;

  /// 拉伸中小圆半径的下限，默认 2。
  final double minRadius;

  /// 大圆底部到行底的距离，默认 1.5。
  final double yOffset;

  /// 随页码循环渐变的颜色列表。
  final List<Color> colors;

  /// 第一颗圆的位置曲线，默认二次加速。
  final Curve startCurve;

  /// 第二颗圆的位置曲线，默认二次减速。
  final Curve endCurve;

  @override
  void paint(Canvas canvas, IndicatorFrame frame) {
    final a = frame.center(startCurve);
    final b = frame.center(endCurve);
    final y = frame.size.height - yOffset - maxRadius;
    final ra = _mix(maxRadius, minRadius, endCurve.transform(frame.position.offset));
    final rb = _mix(minRadius, maxRadius, startCurve.transform(frame.position.offset));
    final paint = Paint()..color = frame.color(colors);
    canvas.drawCircle(Offset(a, y), ra, paint);
    canvas.drawCircle(Offset(b, y), rb, paint);
    final mid = (a + b) / 2;
    final path = Path()
      ..moveTo(b, y)
      ..lineTo(b, y - rb)
      ..quadraticBezierTo(mid, y, a, y - ra)
      ..lineTo(a, y + ra)
      ..quadraticBezierTo(mid, y, b, y + rb)
      ..close();
    canvas.drawPath(path, paint);
  }
}

/// 跨整行的基线和随标题中心移动的三角尖角。
class TriangularPagerIndicator extends PagerIndicator {
  /// 创建三角线。通过 [reverse] 选择方向，[triangleHeight] 包含基线高度。
  ///
  /// [lineColor] 同时用于基线和三角形。[triangleWidth] 为底边总宽，
  /// [yOffset] 决定整体上移距离，[curve] 控制尖角中心的轨迹。
  const TriangularPagerIndicator({
    required this.lineColor,
    this.lineHeight = 3,
    this.triangleWidth = 14,
    this.triangleHeight = 8,
    this.yOffset = 0,
    this.reverse = false,
    this.curve = Curves.linear,
  }) : assert(lineHeight >= 0 && triangleWidth >= 0 && triangleHeight >= 0);

  /// 基线与三角形的共同颜色。
  final Color lineColor;

  /// 基线高度，传 0 时只绘制三角形。
  final double lineHeight;

  /// 三角形底边宽度，默认 14。
  final double triangleWidth;

  /// 底边到尖端的距离，默认 8。
  final double triangleHeight;

  /// 图形最下方到行底的距离，默认 0。
  final double yOffset;

  /// 是否把基线移到三角形上方并让尖角向下。
  final bool reverse;

  /// 相邻中心点间的运动曲线，默认线性。
  final Curve curve;

  @override
  void paint(Canvas canvas, IndicatorFrame frame) {
    final x = frame.center(curve);
    final bottom = frame.size.height - yOffset;
    final base = reverse ? bottom - triangleHeight : bottom;
    final paint = Paint()..color = lineColor;
    canvas.drawRect(
      Rect.fromLTWH(0, reverse ? base : base - lineHeight, frame.size.width, lineHeight),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(x - triangleWidth / 2, base)
        ..lineTo(x, reverse ? bottom : bottom - triangleHeight)
        ..lineTo(x + triangleWidth / 2, base)
        ..close(),
      paint,
    );
  }
}

/// 标记标题外框和内容框的调试指示器，用于校准自定义布局。
class TestPagerIndicator extends PagerIndicator {
  /// 用 [outerColor] 绘制标题外框，用 [innerColor] 绘制内容框。
  const TestPagerIndicator({
    this.outerColor = const Color(0xffff0000),
    this.innerColor = const Color(0xff00ff00),
  });

  /// 外框颜色，默认为红色。
  final Color outerColor;

  /// 内容框颜色，默认为绿色。
  final Color innerColor;

  @override
  void paint(Canvas canvas, IndicatorFrame frame) {
    final a = frame.current;
    final b = frame.next;
    final paint = Paint()..style = PaintingStyle.stroke;
    canvas.drawRect(
      Rect.lerp(a.bounds, b.bounds, frame.position.offset)!,
      paint..color = outerColor,
    );
    canvas.drawRect(
      Rect.lerp(a.content, b.content, frame.position.offset)!,
      paint..color = innerColor,
    );
  }
}

/// 在选中事件发生时跳到对应标题中心下方的圆点。
class DotPagerIndicator extends PagerIndicator {
  /// 使用 [color]、[radius] 和圆点底部间距 [yOffset] 创建圆点。
  const DotPagerIndicator({this.color = const Color(0xffffffff), this.radius = 3, this.yOffset = 3})
    : assert(radius >= 0);

  /// 圆点颜色，默认为白色。
  final Color color;

  /// 圆点半径，默认为 3。
  final double radius;

  /// 圆点底部到导航底边的距离，默认为 3。
  final double yOffset;

  @override
  void paint(Canvas canvas, IndicatorFrame frame) {
    final x = frame.at(frame.position.selectedIndex).bounds.center.dx;
    canvas.drawCircle(
      Offset(x, frame.size.height - yOffset - radius),
      radius,
      Paint()..color = color,
    );
  }
}

/// 在 [canvas] 上的 [rect] 内绘制图案，[frame] 可用于读取页码和局部进度。
typedef IndicatorDrawable = void Function(Canvas canvas, Rect rect, IndicatorFrame frame);

/// 对应示例中的 Drawable 扩展，将计算后的目标矩形交给绘制回调。
class CommonPagerIndicator extends PagerIndicator {
  /// 创建自定义绘制区域，交给 [draw] 实际绘制。
  ///
  /// [mode] 选定参考框，固定尺寸时使用 [drawableSize]。
  /// [startCurve]、[endCurve] 控制两端动画，[xOffset] 与 [yOffset] 调整留白。
  const CommonPagerIndicator({
    required this.draw,
    this.mode = LineMode.matchEdge,
    this.drawableSize = const Size(10, 3),
    this.xOffset = 0,
    this.yOffset = 0,
    this.startCurve = Curves.linear,
    this.endCurve = Curves.linear,
  });

  /// 绘制函数，可用 Canvas 画路径、渐变或已解码的图片。
  final IndicatorDrawable draw;

  /// 参考整项、内容或固定尺寸，默认为整项。
  final LineMode mode;

  /// 固定模式下的宽高，在标题中心水平对齐、底边垂直对齐。
  final Size drawableSize;

  /// 非固定模式下从左右两侧向内缩进的距离。
  final double xOffset;

  /// 整项模式上下内缩，内容模式上下外扩，固定模式自底边向上偏移。
  final double yOffset;

  /// 起始边动画曲线。
  final Curve startCurve;

  /// 结束边动画曲线。
  final Curve endCurve;

  @override
  void paint(Canvas canvas, IndicatorFrame frame) {
    final edges = frame._edges(
      _horizontal(frame.current, mode, xOffset, drawableSize.width),
      _horizontal(frame.next, mode, xOffset, drawableSize.width),
      startCurve,
      endCurve,
    );
    final h = frame.size.height;
    final (top, bottom) = switch (mode) {
      LineMode.matchEdge => (yOffset, h - yOffset),
      LineMode.wrapContent => (edges.top - yOffset, edges.bottom + yOffset),
      LineMode.exactly => (h - yOffset - drawableSize.height, h - yOffset),
    };
    draw(canvas, Rect.fromLTRB(edges.left, top, edges.right, bottom), frame);
  }
}
