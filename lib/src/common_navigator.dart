part of '../flutter_magic_indicator.dart';

/// 可滚动、按内容居中或按权重铺满的标题导航。
///
/// [titles] 决定布局，[indicator] 只负责绘图。把多个导航行绑定到同一个
/// 控制器即可复现原版示例的联动效果，各行仍可单独横向浏览。
class CommonNavigator extends MagicNavigator {
  /// 创建标题行，传入不可变的 [titles] 列表，数据变化时替换列表。
  ///
  /// [adjustMode] 为 `true` 时占满可用宽度，否则按标题实际宽度排布；
  /// 较短的行可用 [shrinkWrap] 在父容器内居中。通过 [decoration] 装饰整行，
  /// [indicator] 可以为 `null`，此时只显示标题及其动画。
  const CommonNavigator({
    required this.titles,
    this.indicator,
    this.adjustMode = false,
    this.shrinkWrap = false,
    this.followTouch = true,
    this.scrollPivotX = .5,
    this.enablePivotScroll = false,
    this.smoothScroll = true,
    this.skimOver = false,
    this.indicatorOnTop = false,
    this.startPadding = 0,
    this.endPadding = 0,
    this.centerEdges = false,
    this.dividerWidth = 0,
    this.dividerInset = 0,
    this.dividerColor = const Color(0x00000000),
    this.decoration,
  }) : assert(scrollPivotX >= 0 && scrollPivotX <= 1),
       assert(startPadding >= 0 && endPadding >= 0),
       assert(dividerWidth >= 0 && dividerInset >= 0);

  /// 与页面一一对应的标题。可以混合文本、自定义布局和空标题。
  final List<MagicTitle> titles;

  /// 选中项绘制器，留空可实现仅文字变色或缩放的导航。
  final PagerIndicator? indicator;

  /// 是否扣除留白和分隔线后，按各项 [MagicTitle.weight] 分配可用宽度。
  ///
  /// 默认关闭，允许用户单独滚动标题。开启时要求父级提供有限宽度。
  final bool adjustMode;

  /// 是否在内容较短时让导航背景包裹标题并水平居中，适合带外框的分段控件。
  final bool shrinkWrap;

  /// 是否在拖动页面时连续移动标题栏，关闭后仅在选中索引变化时滚动。
  ///
  /// 此开关不影响指示器绘制。若只希望选中后播放动画，使用
  /// [MagicIndicator.selectionDuration]。
  final bool followTouch;

  /// 当前标题中心对应的视窗比例，0 靠起点，1 靠终点，默认居中。
  ///
  /// 仅在内容可以滚动时生效。起止位置默认受实际内容范围限制。
  final double scrollPivotX;

  /// 是否在 [followTouch] 关闭时仍按 [scrollPivotX] 对齐。
  ///
  /// 默认为 `false`，即只滚动让当前标题完整可见所需的最短距离。
  final bool enablePivotScroll;

  /// 是否在非跟手模式下用 250 毫秒的动画滚动到选中项。
  final bool smoothScroll;

  /// 是否在点击跨越多项时，依次激活路过标题的进入和离开动画。
  final bool skimOver;

  /// 是否将指示器叠到标题和角标上方，默认在标题下层绘制。
  final bool indicatorOnTop;

  /// 首项前的额外留白，RTL 时位于右侧。
  final double startPadding;

  /// 尾项后的额外留白，RTL 时位于左侧。
  final double endPadding;

  /// 是否在滚动行两端额外留出半个视窗，保证首尾标题也能居中。
  final bool centerEdges;

  /// 相邻标题之间的分隔宽度，透明色时可作为纯间距。
  final double dividerWidth;

  /// 分隔线上下两端的缩进量，不影响标题和指示器高度。
  final double dividerInset;

  /// 分隔线颜色，默认透明。一个物理像素的宽度可用 1 除以设备像素比得到。
  final Color dividerColor;

  /// 作用于可见导航区域的背景与外框，随 [shrinkWrap] 改变宽度。
  final Decoration? decoration;

  @override
  int get itemCount => titles.length;

  @override
  Widget build(
    BuildContext context,
    ValueListenable<MagicPosition> position,
    ValueChanged<int> select,
  ) => _TitleStrip(config: this, position: position, select: select);
}

// 每次布局只保留当前行仍在使用的尺寸。文字以不限宽的单行测量，
// 视口宽度、权重、留白与动画颜色由后续排版和绘制处理。
typedef _TextKey = (String, TextStyle, TextDirection, TextScaler, Locale?);

Size _measureText(_TextKey key) {
  final (text, style, direction, scaler, locale) = key;
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: direction,
    textScaler: scaler,
    locale: locale,
    maxLines: 1,
  );
  try {
    painter.layout();
    return painter.size;
  } finally {
    painter.dispose();
  }
}

class _StripLayout {
  _StripLayout(this.boxes, this.size, this.viewport, this.direction);

  final List<PositionData> boxes;
  final Size size;
  final double viewport;
  final TextDirection direction;

  factory _StripLayout.measure(
    CommonNavigator nav,
    BoxConstraints constraints,
    TextDirection direction,
    Size Function(MagicTitle title) measureTitle,
  ) {
    final height = constraints.maxHeight;
    final maxWidth = constraints.maxWidth;
    if (!height.isFinite || (!maxWidth.isFinite && (nav.adjustMode || nav.centerEdges))) {
      throw FlutterError('按比例分配或居中首尾项时，请给 MagicIndicator 提供有限宽度和高度。');
    }
    final extra = nav.centerEdges && !nav.adjustMode ? maxWidth / 2 : 0.0;
    final gaps = nav.dividerWidth * (nav.itemCount - 1) + nav.startPadding + nav.endPadding;
    final available = math.max(0.0, maxWidth - gaps);
    final ratio = nav.titles.fold(0.0, (sum, title) => sum + title.weight);
    var cursor = nav.startPadding + extra;
    final data = <PositionData>[];
    for (final title in nav.titles) {
      final metric = measureTitle(title);
      final width = nav.adjustMode
          ? available * title.weight / ratio
          : metric.width + title.padding.horizontal;
      final bounds = Rect.fromLTWH(cursor, 0, width, height);
      final inner = title.padding.deflateRect(bounds);
      final content = title.text == null && title.builder == null
          ? bounds
          : Rect.fromCenter(
              center: inner.center,
              width: math.max(0.0, math.min(inner.width, metric.width)),
              height: math.max(0.0, math.min(inner.height, metric.height)),
            );
      final adjusted = title.contentInsets.deflateRect(content);
      data.add(PositionData(bounds, adjusted.isEmpty ? content : adjusted));
      cursor = bounds.right + nav.dividerWidth;
    }
    final intrinsic = data.last.bounds.right + nav.endPadding + extra;
    final viewport = nav.shrinkWrap || !maxWidth.isFinite
        ? math.min(maxWidth, intrinsic)
        : maxWidth;
    final total = nav.adjustMode ? maxWidth : math.max(viewport, intrinsic);
    if (direction == TextDirection.rtl) {
      for (var i = 0; i < data.length; i++) {
        Rect mirror(Rect r) => Rect.fromLTRB(total - r.right, r.top, total - r.left, r.bottom);
        data[i] = PositionData(mirror(data[i].bounds), mirror(data[i].content));
      }
    }
    return _StripLayout(List.unmodifiable(data), Size(total, height), viewport, direction);
  }

  double offset(CommonNavigator nav, MagicPosition position, double current) {
    final page = (nav.followTouch ? position.page : position.selectedIndex.toDouble()).clamp(
      0.0,
      boxes.length - 1.0,
    );
    final box = Rect.lerp(boxes[page.floor()].bounds, boxes[page.ceil()].bounds, page % 1)!;
    final start = direction == TextDirection.rtl ? size.width - box.right : box.left;
    final end = start + box.width;
    final double target;
    if (nav.followTouch || nav.enablePivotScroll) {
      target = (start + end) / 2 - viewport * nav.scrollPivotX;
    } else if (start < current) {
      target = start;
    } else {
      target = math.max(current, end - viewport);
    }
    return target.clamp(0.0, math.max(0.0, size.width - viewport));
  }

  bool sameGeometry(_StripLayout other) {
    if (direction != other.direction ||
        size != other.size ||
        viewport != other.viewport ||
        boxes.length != other.boxes.length) {
      return false;
    }
    for (var i = 0; i < boxes.length; i++) {
      if (boxes[i].bounds != other.boxes[i].bounds) return false;
    }
    return true;
  }
}

class _TitleStrip extends StatefulWidget {
  const _TitleStrip({required this.config, required this.position, required this.select});
  final CommonNavigator config;
  final ValueListenable<MagicPosition> position;
  final ValueChanged<int> select;

  @override
  State<_TitleStrip> createState() => _TitleStripState();
}

// 每行只订阅一次位置。进度只可能影响上帧与当前帧相邻的格子，
// 点击跨页时还需立即通知旧、新选中项。其余标题无需计算快照。
class _TitleUpdates {
  final local = <int, VoidCallback>{};
  final global = <int>{};

  void dispatch(MagicPosition before, MagicPosition after) {
    // 大多数帧位于同一区间，不创建集合或遍历整行。
    if (global.isEmpty &&
        before.index == after.index &&
        before.selectedIndex == after.selectedIndex) {
      local[after.index]?.call();
      local[after.index + 1]?.call();
      return;
    }
    final changed = <int>{
      before.index,
      before.page.ceil(),
      after.index,
      after.page.ceil(),
      if (before.selectedIndex != after.selectedIndex) ...[
        before.selectedIndex,
        after.selectedIndex,
      ],
      ...global,
    };
    for (final index in changed) {
      local[index]?.call();
    }
  }

  void remove(int index, VoidCallback listener) {
    // 布局切换时，新元素可能已占用同一索引，旧元素随后才被销毁。
    if (local[index] != listener) return;
    local.remove(index);
    global.remove(index);
  }
}

class _TitleStripState extends State<_TitleStrip> {
  final _updates = _TitleUpdates();
  late MagicPosition _lastFrame;

  void _onFrame() {
    final before = _lastFrame;
    _lastFrame = widget.position.value;
    _follow();
    _updates.dispatch(before, _lastFrame);
  }

  Map<_TextKey, Size> _metrics = {};
  // 布局宽度变化时继续使用配置相同的文本标题，避免内部 Text 再次构建。
  // 外框位置仍按新约束计算，带角标或自定义内容的标题始终接收新配置。
  List<_TitleCell> _cells = const [];
  _StripLayout? _layout;
  ScrollController? _scroll;
  int? _lastIndex;
  bool _realign = false;

  @override
  void initState() {
    super.initState();
    _lastFrame = widget.position.value;
    widget.position.addListener(_onFrame);
    PaintingBinding.instance.systemFonts.addListener(_fontsChanged);
  }

  void _fontsChanged() {
    // 异步加载字体时 TextStyle 可能完全相同，但字形的实际宽度已变化。
    setState(_metrics.clear);
  }

  @override
  void didUpdateWidget(_TitleStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.position != oldWidget.position) {
      oldWidget.position.removeListener(_onFrame);
      _lastFrame = widget.position.value;
      widget.position.addListener(_onFrame);
      _realign = true;
    }
    final a = oldWidget.config;
    final b = widget.config;
    _realign =
        _realign ||
        a.scrollPivotX != b.scrollPivotX ||
        a.followTouch != b.followTouch ||
        a.enablePivotScroll != b.enablePivotScroll;
  }

  void _follow({bool force = false}) {
    final nav = widget.config;
    final state = widget.position.value;
    final layout = _layout;
    final scroll = _scroll;
    if (nav.adjustMode ||
        layout == null ||
        scroll == null ||
        !scroll.hasClients ||
        !scroll.position.hasContentDimensions) {
      return;
    }
    if (!force && !nav.followTouch && _lastIndex == state.selectedIndex) return;
    _lastIndex = state.selectedIndex;
    final target = layout.offset(nav, state, scroll.offset);
    if ((scroll.offset - target).abs() < .001) return;
    if (!nav.followTouch && nav.smoothScroll && !force) {
      scroll.animateTo(target, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    } else {
      scroll.jumpTo(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final nav = widget.config;
    final direction = Directionality.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final locale = Localizations.maybeLocaleOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final current = <_TextKey, Size>{};
        Size measureTitle(MagicTitle title) {
          final fixed = title.contentSize;
          if (fixed != null) return fixed;
          final key = (title.text!, title._resolved, direction, scaler, locale);
          return current[key] ??= _metrics[key] ?? _measureText(key);
        }

        final layout = _StripLayout.measure(nav, constraints, direction, measureTitle);
        _metrics = current;
        final initial = layout.offset(nav, widget.position.value, 0);
        _scroll ??= ScrollController(initialScrollOffset: initial, keepScrollOffset: false);
        if (_realign || (_layout != null && !layout.sameGeometry(_layout!))) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _follow(force: true);
          });
        }
        _realign = false;
        _layout = layout;
        _lastIndex = widget.position.value.selectedIndex;
        _cells = List.generate(nav.itemCount, (i) {
          final title = nav.titles[i];
          if (i < _cells.length) {
            final old = _cells[i];
            if (old.position == widget.position &&
                old.select == widget.select &&
                old.count == nav.itemCount &&
                old.direction == direction &&
                old.skimOver == nav.skimOver &&
                old.title._sameText(title)) {
              return old;
            }
          }
          return _TitleCell(
            updates: _updates,
            title: title,
            position: widget.position,
            index: i,
            count: nav.itemCount,
            box: layout.boxes[i],
            skimOver: nav.skimOver,
            direction: direction,
            select: widget.select,
          );
        }, growable: false);
        final painter = nav.indicator == null && nav.dividerWidth == 0
            ? null
            : _StripPainter(nav, layout, widget.position);
        Widget result = SizedBox.fromSize(
          size: layout.size,
          child: CustomPaint(
            painter: nav.indicatorOnTop ? null : painter,
            foregroundPainter: nav.indicatorOnTop ? painter : null,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < nav.itemCount; i++)
                  Positioned.fromRect(rect: layout.boxes[i].bounds, child: _cells[i]),
              ],
            ),
          ),
        );
        if (!nav.adjustMode) {
          result = ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              scrollbars: false,
              overscroll: false,
              dragDevices: PointerDeviceKind.values.toSet(),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const ClampingScrollPhysics(),
              controller: _scroll,
              child: result,
            ),
          );
        }
        if (nav.decoration != null) {
          result = DecoratedBox(decoration: nav.decoration!, child: result);
        }
        return Center(
          child: SizedBox(
            width: layout.viewport,
            height: layout.size.height,
            child: ClipRect(child: result),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    widget.position.removeListener(_onFrame);
    PaintingBinding.instance.systemFonts.removeListener(_fontsChanged);
    _scroll?.dispose();
    super.dispose();
  }
}

class _StripPainter extends CustomPainter {
  _StripPainter(this.nav, this.layout, this.position) : super(repaint: position);
  final CommonNavigator nav;
  final _StripLayout layout;
  final ValueListenable<MagicPosition> position;

  @override
  void paint(Canvas canvas, Size size) {
    if (nav.dividerWidth > 0 && nav.dividerInset * 2 < size.height) {
      final paint = Paint()..color = nav.dividerColor;
      for (final data in layout.boxes.skip(1)) {
        final x = layout.direction == TextDirection.ltr
            ? data.bounds.left - nav.dividerWidth
            : data.bounds.right;
        canvas.drawRect(
          Rect.fromLTWH(x, nav.dividerInset, nav.dividerWidth, size.height - 2 * nav.dividerInset),
          paint,
        );
      }
    }
    nav.indicator?.paint(
      canvas,
      IndicatorFrame(
        position: position.value,
        positions: layout.boxes,
        size: size,
        direction: layout.direction,
      ),
    );
  }

  @override
  bool shouldRepaint(_StripPainter oldDelegate) =>
      nav != oldDelegate.nav || layout != oldDelegate.layout || position != oldDelegate.position;
}

class _TitleCell extends StatefulWidget {
  const _TitleCell({
    required this.updates,
    required this.title,
    required this.position,
    required this.index,
    required this.count,
    required this.box,
    required this.skimOver,
    required this.direction,
    required this.select,
  });
  final _TitleUpdates updates;
  final MagicTitle title;
  final ValueListenable<MagicPosition> position;
  final int index;
  final int count;
  final PositionData box;
  final bool skimOver;
  final TextDirection direction;
  final ValueChanged<int> select;

  @override
  State<_TitleCell> createState() => _TitleCellState();
}

class _TitleCellState extends State<_TitleCell> {
  late final ValueNotifier<MagicTitleState> _state;
  bool _dismissed = false;

  MagicTitleState _snapshot() {
    final p = widget.position.value;
    return MagicTitleState._(
      widget.index,
      widget.count,
      p,
      p.progress(widget.index, skimOver: widget.skimOver),
      widget.direction,
      widget.title.builder != null ? _TitleReads() : null,
    );
  }

  void _syncBadge() {
    if (_state.value.isSelected && widget.title.badge?.dismiss == BadgeDismiss.selected) {
      _dismissed = true;
    }
  }

  @override
  void initState() {
    super.initState();
    _state = ValueNotifier(_snapshot());
    _syncBadge();
    widget.updates.local[widget.index] = _tick;
  }

  @override
  void didUpdateWidget(_TitleCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.updates != widget.updates || oldWidget.index != widget.index) {
      oldWidget.updates.remove(oldWidget.index, _tick);
      widget.updates.local[widget.index] = _tick;
    }
    if (oldWidget.title.badge?.id != widget.title.badge?.id ||
        oldWidget.title.badge == null ||
        oldWidget.title.text != widget.title.text) {
      _dismissed = false;
    }
    _state.value = _snapshot();
    _syncBadge();
  }

  void _tick() {
    final title = widget.title;
    final old = _state.value;
    final selected = widget.position.value.selectedIndex == widget.index;
    // 仅按选中状态切色时，不为连续进度创建新快照。
    if (title.builder == null &&
        title.transition == TitleTransition.simple &&
        title.listener == null &&
        selected == old.isSelected) {
      return;
    }

    final next = _snapshot();
    if (next.progress == old.progress &&
        next.isSelected == old.isSelected &&
        !widget.updates.global.contains(widget.index) &&
        (title.builder != null ||
            next.progress == 0 ||
            next.progress == 1 ||
            next.position.forward == old.position.forward)) {
      return;
    }

    // 动画帧只重建内层标题，外层语义、点击区域和角标仅在选择变化时更新。
    _state.value = next;
    if (old.isSelected != next.isSelected) setState(_syncBadge);
    final listener = title.listener;
    if (listener == null) return;
    if (next.isSelected != old.isSelected) {
      (next.isSelected ? listener.onSelected : listener.onDeselected)?.call(next);
    }
    if (next.progress > old.progress) {
      listener.onEnter?.call(next);
    } else if (next.progress < old.progress) {
      listener.onLeave?.call(next);
    }
  }

  void _tap() {
    if (widget.title.badge?.dismiss == BadgeDismiss.tap) setState(() => _dismissed = true);
    widget.select(widget.index);
  }

  Widget _content(BuildContext context, MagicTitleState state, Widget? _) {
    final title = widget.title;
    if (title.builder == null) {
      widget.updates.global.remove(widget.index);
      return title._build(context, state);
    }
    // 在此之前，业务方的事件监听器可能也读取过全局页码。
    state._reads?.global = false;
    final content = title._build(context, state);
    // 每次构建重新判断，支持同一位置切换标题类型或改变构建分支。
    if (title.rebuildOnEveryFrame || (state._reads?.global ?? false)) {
      widget.updates.global.add(widget.index);
    } else {
      widget.updates.global.remove(widget.index);
    }
    return content;
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.title;
    final badge = title.badge;
    if (title.builder == null && title.text == null) {
      widget.updates.global.remove(widget.index);
      return const SizedBox.shrink();
    }
    final point = badge == null
        ? Offset.zero
        : badge.resolve(widget.box) - widget.box.bounds.topLeft;
    return Semantics(
      selected: _state.value.isSelected,
      button: true,
      label: title.semanticLabel ?? title.text,
      onTap: _tap,
      excludeSemantics: title.semanticLabel != null || title.text != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        excludeFromSemantics: true,
        child: Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            ValueListenableBuilder<MagicTitleState>(valueListenable: _state, builder: _content),
            if (badge != null && !_dismissed)
              Positioned(
                left: point.dx,
                top: point.dy,
                child: IgnorePointer(child: badge.child),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    widget.updates.remove(widget.index, _tick);
    _state.dispose();
    super.dispose();
  }
}
