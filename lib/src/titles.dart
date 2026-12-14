part of '../flutter_magic_indicator.dart';

/// 标题随页面滚动时的视觉变化。
enum TitleTransition {
  /// 按选中事件直接换色，对应 SimplePagerTitleView。
  ///
  /// 选中时机见 [MagicIndicator.onSelected]。拖动相邻页时保持原色，松手
  /// 确定翻页后切换。需要文字随滑动进度逐渐变色时使用 [TitleTransition.color]。
  simple,

  /// 逐帧在普通色与选中色之间插值，对应 ColorTransitionPagerTitleView。
  color,

  /// 在逐帧变色的同时缩放字形，标题占据的空间不变。
  scale,

  /// 从靠近当前页的一侧逐渐露出选中色，呈现连续的双色文字。
  clip,

  /// 进度跨过指定阈值时立即切换颜色，对应 ColorFlipPagerTitleView。
  flip,
}

/// 自定义标题构造器，通过 [state] 获得进度、方向以及是否选中。
///
/// [context] 位于标题尺寸约束内，返回的控件应能适应固定导航分配的宽度。
typedef MagicTitleBuilder = Widget Function(BuildContext context, MagicTitleState state);

/// 对应原库 IPagerTitleView 的四种事件，单独监听某个标题。
///
/// 回调只在状态变化时发出，不会在每次父 Widget 重建时重复派发。
/// 纯视觉效果建议优先通过 [MagicTitle.custom] 的帧数据声明式地构建。
@immutable
class MagicTitleListener {
  /// 接收选中、取消选中、进入和离开事件，未传入的回调会被忽略。
  ///
  /// [onSelected] 与 [onDeselected] 随逻辑选择改变，[onEnter] 和 [onLeave]
  /// 则随实际滚动而改变，包括中途反向拖动。初始状态由标题构造器直接读取。
  const MagicTitleListener({this.onSelected, this.onDeselected, this.onEnter, this.onLeave});

  /// 从其他项切换到本项时收到的状态。再次点击同一项不会重复触发。
  final ValueChanged<MagicTitleState>? onSelected;

  /// 选中索引从本项切换到其他项时触发。
  final ValueChanged<MagicTitleState>? onDeselected;

  /// 选中强度增加时逐帧触发，通过 [MagicTitleState.enterPercent] 读取进度。
  final ValueChanged<MagicTitleState>? onEnter;

  /// 选中强度减少时逐帧触发，通过 [MagicTitleState.leavePercent] 读取进度。
  final ValueChanged<MagicTitleState>? onLeave;
}

/// 一项标题的内容、布局与动画配置。
///
/// 标题配置与页码无关，可同时用于滚动、定宽和带角标的导航栏。
/// 传入新列表即可刷新内容，已有控制器的长度需同步更新。
@immutable
class MagicTitle {
  /// 创建单行标题，[text] 为用户看到的文字。
  ///
  /// [transition] 指定过渡类型。[style] 负责字号、字体和字重，文字颜色
  /// 由 [normalColor] 和 [selectedColor] 控制。[padding] 参与滚动宽度测量，
  /// [weight] 只在平分或按比例分配时使用。[badge] 独立于标题缩放。
  /// [minScale] 和 [changePercent] 分别用于缩放和阈值换色。
  const MagicTitle(
    String this.text, {
    this.transition = TitleTransition.color,
    this.normalColor = const Color(0xff888888),
    this.selectedColor = const Color(0xff000000),
    this.style = const TextStyle(),
    this.padding = const EdgeInsets.symmetric(horizontal: 10),
    this.weight = 1,
    this.minScale = .75,
    this.changePercent = .5,
    this.badge,
    this.semanticLabel,
    this.listener,
    this.contentInsets = EdgeInsets.zero,
  }) : assert(weight > 0),
       assert(minScale >= 0 && minScale <= 1),
       assert(changePercent >= 0 && changePercent <= 1),
       builder = null,
       rebuildOnEveryFrame = false,
       contentSize = null;

  /// 通过 [builder] 组合图标、文字、图片等任意 Widget。
  ///
  /// [contentSize] 是未缩放的内容尺寸，供滚动测宽和内容锚点使用。
  /// 在等分模式下水平尺寸会被分配到的空间限制。[padding] 不计入内容区域。
  /// [semanticLabel] 建议为纯图标提供朗读文本。[badge] 不占据布局宽度。
  ///
  /// 默认按本项进度和选中状态局部刷新。若在 [builder] 中直接读取
  /// [MagicTitleState.position]、[MagicTitleState.isEntering] 或
  /// [MagicTitleState.leftToRight]，会自动跟随整行更新。将状态传给子组件
  /// 延迟读取全局信息时，请显式开启 [rebuildOnEveryFrame]。
  const MagicTitle.custom({
    required MagicTitleBuilder this.builder,
    required Size this.contentSize,
    this.rebuildOnEveryFrame = false,
    this.padding = EdgeInsets.zero,
    this.weight = 1,
    this.badge,
    this.semanticLabel,
    this.listener,
    this.contentInsets = EdgeInsets.zero,
  }) : assert(weight > 0),
       text = null,
       transition = TitleTransition.simple,
       style = const TextStyle(),
       minScale = 1,
       changePercent = .5,
       normalColor = const Color(0xff888888),
       selectedColor = const Color(0xff000000);

  /// 创建不画标题的占位项，配合 [CommonNavigator.adjustMode] 仅显示指示器。
  ///
  /// [weight] 可为不同区段分配不等宽的轨道。
  const MagicTitle.empty({this.weight = 1})
    : assert(weight > 0),
      text = null,
      builder = null,
      rebuildOnEveryFrame = false,
      contentSize = Size.zero,
      transition = TitleTransition.simple,
      padding = EdgeInsets.zero,
      style = const TextStyle(),
      minScale = 1,
      changePercent = .5,
      badge = null,
      semanticLabel = null,
      listener = null,
      contentInsets = EdgeInsets.zero,
      normalColor = const Color(0xff888888),
      selectedColor = const Color(0xff000000);

  /// 可选的交互事件监听器，每个标题可以独立配置。
  final MagicTitleListener? listener;

  /// 内容框的额外修正量，作用于指示器和角标，不改变标题布局和点击区域。
  ///
  /// 正值向内收，负值向外扩。例如字体两边有留白时，可缩小测得的文字框。
  /// 对自定义图标，使用非对称边距可以把锚点移到图标而非整行的中央。
  final EdgeInsets contentInsets;

  /// 单行文字，自定义标题和占位项为 `null`。
  final String? text;

  /// 自定义标题的构造函数，只在 [MagicTitle.custom] 中使用。
  final MagicTitleBuilder? builder;

  /// 是否让自定义标题接收每一帧，即使本项的进度及选中状态均未改变。
  ///
  /// 默认关闭。若由内层 Builder、子组件或回调读取整行的滚动位置，
  /// 设为 `true` 以保证它们拿到最新快照。只对 [MagicTitle.custom] 生效。
  final bool rebuildOnEveryFrame;

  /// 自定义内容的逻辑尺寸，内置文字标题由 TextPainter 自动测量。
  final Size? contentSize;

  /// 文字响应选中和拖动的方式，默认为逐帧换色。
  final TitleTransition transition;

  /// 未选中颜色，默认为 Android 的灰色，支持半透明通道。
  final Color normalColor;

  /// 选中时的文字或裁切覆盖层颜色，默认为黑色。
  final Color selectedColor;

  /// 基本文字样式，裁切标题默认 16，其余标题默认 14。
  ///
  /// 避免同时指定 TextStyle.foreground 与标题颜色。字体缩放跟随系统设置。
  final TextStyle style;

  /// 标题与内容之间的留白。文字标题默认左右各 10，参与点击区域计算。
  final EdgeInsets padding;

  /// 自适应模式的正数权重，默认 1。比例为本项权重除以全部权重总和。
  final double weight;

  /// 未选中时的缩放比例，范围 0 到 1，默认 0.75，仅用于缩放标题。
  final double minScale;

  /// 进入和离开时分别触发换色的进度阈值，范围 0 到 1，默认 0.5。
  final double changePercent;

  /// 叠在标题上方的角标，不影响标题测量或指示器位置。
  final MagicBadge? badge;

  /// 读屏描述，默认使用 [text] 或自定义内容自身的语义。
  final String? semanticLabel;

  // 仅比较文本子树读取的参数。weight 和 contentInsets 由外部布局使用。
  bool _sameText(MagicTitle other) =>
      text != null &&
      text == other.text &&
      badge == null &&
      other.badge == null &&
      listener == other.listener &&
      semanticLabel == other.semanticLabel &&
      transition == other.transition &&
      normalColor == other.normalColor &&
      selectedColor == other.selectedColor &&
      style == other.style &&
      padding == other.padding &&
      minScale == other.minScale &&
      changePercent == other.changePercent;

  TextStyle get _resolved => TextStyle(
    inherit: false,
    fontSize: transition == TitleTransition.clip ? 16 : 14,
    fontWeight: FontWeight.w400,
    textBaseline: TextBaseline.alphabetic,
  ).merge(style);

  Widget _build(BuildContext context, MagicTitleState state) {
    if (builder != null) return Padding(padding: padding, child: builder!(context, state));
    if (text == null) return const SizedBox.shrink();
    final t = state.progress;
    Widget label(Color color) => Padding(
      padding: padding,
      child: Center(
        child: Text(
          text!,
          style: _resolved.copyWith(color: color),
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
    final color = state.isEntering
        ? _argb(normalColor, selectedColor, t)
        : _argb(selectedColor, normalColor, 1 - t);
    switch (transition) {
      case TitleTransition.simple:
        return label(state.isSelected ? selectedColor : normalColor);
      case TitleTransition.color:
        return label(color);
      case TitleTransition.scale:
        return Transform.scale(scale: _mix(minScale, 1, t), child: label(color));
      case TitleTransition.flip:
        final highlight =
            t == 1 || (t > 0 && (state.isEntering ? t >= changePercent : 1 - t < changePercent));
        return label(highlight ? selectedColor : normalColor);
      case TitleTransition.clip:
        if (t == 0) return label(normalColor);
        if (t == 1) return label(selectedColor);
        return Stack(
          fit: StackFit.expand,
          children: [
            label(normalColor),
            ExcludeSemantics(
              child: ClipRect(
                clipper: _Reveal(t, state.isEntering == state.leftToRight),
                child: label(selectedColor),
              ),
            ),
          ],
        );
    }
  }
}

class _Reveal extends CustomClipper<Rect> {
  const _Reveal(this.fraction, this.fromLeft);
  final double fraction;
  final bool fromLeft;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(
    fromLeft ? 0 : size.width * (1 - fraction),
    0,
    size.width * fraction,
    size.height,
  );

  @override
  bool shouldReclip(_Reveal oldClipper) =>
      oldClipper.fraction != fraction || oldClipper.fromLeft != fromLeft;
}

/// 角标左上角的水平参考坐标，均为物理方向。
enum BadgeX {
  /// 标题最左边。
  left,

  /// 内容左边。
  contentLeft,

  /// 左侧留白的中点。
  leftEdgeCenter,

  /// 标题水平中心。
  center,

  /// 内容右边。
  contentRight,

  /// 右侧留白的中点。
  rightEdgeCenter,

  /// 标题最右边。
  right,
}

/// 角标左上角的垂直参考坐标。
enum BadgeY {
  /// 标题顶边。
  top,

  /// 内容顶边。
  contentTop,

  /// 顶部留白的中点。
  topEdgeCenter,

  /// 标题垂直中心。
  center,

  /// 内容底边。
  contentBottom,

  /// 底部留白的中点。
  bottomEdgeCenter,

  /// 标题底边。
  bottom,
}

/// 角标的自动消除规则。
enum BadgeDismiss {
  /// 当前项被选中时消除，包括初始选中、点击和滑动选中。
  selected,

  /// 只有直接点击本行的该标题时才消除。
  tap,

  /// 保持显示，直到数据源主动移除。
  never,
}

/// 附着在单个标题上的自定义角标。
@immutable
class MagicBadge {
  /// 将 [child] 左上角放在 [x]、[y] 对应的坐标，再加上 [offset]。
  ///
  /// 例如直径 6 的红点居中在文字下方时，可使用
  /// [BadgeX.center]、[BadgeY.contentBottom] 和 `Offset(-3, 2)`。
  /// [dismiss] 决定隐藏时机，更换 [id] 可以展示新一轮未读消息。
  const MagicBadge({
    required this.child,
    this.x = BadgeX.contentRight,
    this.y = BadgeY.contentTop,
    this.offset = Offset.zero,
    this.dismiss = BadgeDismiss.selected,
    this.id,
  });

  /// 任意角标控件，应具有自己的尺寸，点击事件交由所属标题处理。
  final Widget child;

  /// 水平锚点，默认是内容的右边。
  final BadgeX x;

  /// 垂直锚点，默认是内容的上边。
  final BadgeY y;

  /// 相对锚点的偏移量，正值向右、向下移动。
  final Offset offset;

  /// 自动消除策略，默认为选中时消除。
  final BadgeDismiss dismiss;

  /// 消息标识。默认按索引记录消除状态，新消息可传入新的不可变值。
  final Object? id;

  /// 根据标题与内容的矩形 [data] 返回角标左上角的绝对坐标。
  Offset resolve(PositionData data) {
    final b = data.bounds;
    final c = data.content;
    return Offset(
          switch (x) {
            BadgeX.left => b.left,
            BadgeX.contentLeft => c.left,
            BadgeX.leftEdgeCenter => (b.left + c.left) / 2,
            BadgeX.center => b.center.dx,
            BadgeX.contentRight => c.right,
            BadgeX.rightEdgeCenter => (b.right + c.right) / 2,
            BadgeX.right => b.right,
          },
          switch (y) {
            BadgeY.top => b.top,
            BadgeY.contentTop => c.top,
            BadgeY.topEdgeCenter => (b.top + c.top) / 2,
            BadgeY.center => b.center.dy,
            BadgeY.contentBottom => c.bottom,
            BadgeY.bottomEdgeCenter => (b.bottom + c.bottom) / 2,
            BadgeY.bottom => b.bottom,
          },
        ) +
        offset;
  }
}
