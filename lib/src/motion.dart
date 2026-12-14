part of '../flutter_magic_indicator.dart';

/// Android 的加速与减速曲线，对应 AccelerateInterpolator 和 DecelerateInterpolator。
class PowerCurve extends Curve {
  /// 创建幂次曲线，正数 [factor] 越大，速度变化越明显。
  ///
  /// [decelerate] 为 `false` 时从静止加速，为 `true` 时先快后慢。
  /// 默认因子 1 产生二次曲线，1.6 对应原版橙色横线的末端曲线。
  const PowerCurve(this.factor, {this.decelerate = false}) : assert(factor > 0);

  /// Android 插值因子，实际幂指数是此值的两倍。
  final double factor;

  /// 是否将加速曲线沿时间和数值两个方向翻转。
  final bool decelerate;

  @override
  double transformInternal(double t) =>
      decelerate ? 1 - math.pow(1 - t, factor * 2).toDouble() : math.pow(t, factor * 2).toDouble();
}

/// Android OvershootInterpolator 的回弹曲线。
class MagicOvershootCurve extends Curve {
  /// 创建回弹曲线，默认 [tension] 为 2，与固定导航最后一行相同。
  const MagicOvershootCurve([this.tension = 2]) : assert(tension >= 0);

  /// 越过终点的力度，0 时退化为无回弹的三次减速。
  final double tension;

  @override
  double transformInternal(double t) {
    final x = t - 1;
    return x * x * ((tension + 1) * x + tension) + 1;
  }
}

/// Android AccelerateDecelerateInterpolator 的余弦曲线。
class MagicCosineCurve extends Curve {
  /// 创建首尾减速、中间加速的对称动画，用于无滑动容器的切换。
  const MagicCosineCurve();

  @override
  double transformInternal(double t) => (1 - math.cos(math.pi * t)) / 2;
}

// Android ArgbEvaluatorHolder 对每个通道的增量向零取整。
Color _argb(Color from, Color to, double t) {
  if (t <= 0 || from == to) return from;
  if (t >= 1) return to;
  final a = from.toARGB32();
  final b = to.toARGB32();
  int channel(int shift) {
    final start = (a >> shift) & 255;
    final end = (b >> shift) & 255;
    return start + ((end - start) * t).truncate();
  }

  return Color.fromARGB(channel(24), channel(16), channel(8), channel(0));
}

double _mix(double a, double b, double t) => a + (b - a) * t;

/// 一个时刻的分页状态，所有导航器共用这一坐标约定。
///
/// 页码从 0 开始，向后翻页时 [page] 递增。选中项与画面位置分开保存，
/// 例如从第 0 项点击第 3 项时，[selectedIndex] 立即为 3，而 [page] 逐帧变化。
@immutable
class MagicPosition {
  /// 创建不可变快照，通常由 [MagicIndicator] 自动提供。
  ///
  /// [page] 可在回弹时越过边界。[previousIndex] 是上一个选中项；
  /// [changing] 只标识程序切页，[forward] 表示当前帧的索引递增方向。
  const MagicPosition({
    required this.page,
    required this.selectedIndex,
    required this.previousIndex,
    required this.changing,
    required this.forward,
  });

  /// 连续页坐标，如 1.25 表示从第二页向第三页移动了四分之一。
  final double page;

  /// 导航当前选中的索引。点击或松手开始吸附时，该值可先于 [page] 到达目标。
  /// 选中时机与 [MagicIndicator.onSelected] 一致。
  final int selectedIndex;

  /// 本次选择前的索引，用于跨页时区分起点与被掠过的标题。
  final int previousIndex;

  /// 是否正在进行由点击或控制器触发的切换，手指拖动时为 `false`。
  final bool changing;

  /// 是否正在向较大的页码移动，右到左排版时物理方向会相反。
  final bool forward;

  /// 所在区间的较小索引，向左越界时可以为负数。
  int get index => page.floor();

  /// 两个相邻索引之间的局部进度，始终在 0 到 1 之间。
  double get offset => page - index;

  /// 根据 [index] 计算标题的进入强度，0 表示离开，1 表示完全进入。
  ///
  /// [skimOver] 为 `false` 时长距离程序切页只强调起点、终点。
  /// 直接拖动不会过滤中间标题。
  double progress(int index, {bool skimOver = false}) {
    if (!skimOver && changing && index != selectedIndex && index != previousIndex) return 0;
    return (1 - (page - index).abs()).clamp(0.0, 1.0);
  }
}

// 只在构建自定义标题时记录读取范围。标记与 State、控制器均无引用关系，
// 即使业务方保存某个快照，也不会连带持有已卸载的标题行。
class _TitleReads {
  bool global = false;
}

/// 提供给自定义标题的帧数据，等价于原库对单个标题派发的翻页事件。
@immutable
class MagicTitleState {
  const MagicTitleState._(
    this.index,
    this.count,
    this._position,
    this.progress,
    this.direction, [
    this._reads,
  ]);

  final MagicPosition _position;
  final _TitleReads? _reads;

  /// 标题在数据源中的索引，从 0 开始。
  final int index;

  /// 本行的标题总数，包含占位标题。
  final int count;

  /// 当前帧的全局选择与滚动信息。
  ///
  /// 在自定义标题的构造函数中读取此值会订阅整行的每一帧。只需自身的
  /// 进度或选中状态时，直接读取 [progress] 或 [isSelected] 可减少重建。
  MagicPosition get position {
    _reads?.global = true;
    return _position;
  }

  /// 经过掠过策略过滤的选中强度，范围为 0 到 1。
  final double progress;

  /// 布局的文字方向，影响剪裁的起始边。
  final TextDirection direction;

  /// 是否为当前导航选中项，适合在点击或松手翻页时直接切换文字、图标。
  bool get isSelected => _position.selectedIndex == index;

  /// 是否位于本帧的进入侧，反向拖动时会实时翻转。
  bool get isEntering =>
      position.page == index || (position.forward ? index > position.page : index < position.page);

  /// 原版 onEnter 的百分比，进入时从 0 递增至 1。
  double get enterPercent => progress;

  /// 原版 onLeave 的百分比，离开时从 0 递增至 1。
  double get leavePercent => 1 - progress;

  /// 是否正从屏幕左侧向右侧翻页，已考虑 RTL 排版。
  bool get leftToRight => position.forward == (direction == TextDirection.ltr);
}
