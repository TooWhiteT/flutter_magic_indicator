part of '../flutter_magic_indicator.dart';

/// 定义一整行导航的布局和交互，适合实现完全自定义的导航器。
///
/// 普通标题行使用 [CommonNavigator]，圆点行使用 [CircleNavigator]。
/// 仅需改变指示器形状时，直接实现 [PagerIndicator] 即可。
abstract class MagicNavigator {
  /// 为子类提供常量构造函数。
  const MagicNavigator();

  /// 导航项数，应与对应的页面数一致，0 时不绘制也不响应点击。
  int get itemCount;

  /// 构建导航行，订阅 [position] 可收到每帧的页码和选择状态。
  ///
  /// [context] 提供方向、文字缩放等布局环境。用户选中某项时应调用
  /// [select] 并传入从 0 开始的索引。导航器不拥有控制器，不能释放它。
  Widget build(
    BuildContext context,
    ValueListenable<MagicPosition> position,
    ValueChanged<int> select,
  );
}

/// 将标题导航或圆点导航绑定到 Flutter 控制器的入口组件。
///
/// 多个实例可共享一个 [TabController] 或 [PageController]。纯内容切换可以
/// 使用 [TabController] 驱动 IndexedStack，无需创建可滑动页面。
/// 外部控制器由调用方管理生命周期。所有尺寸均为 Flutter 逻辑像素。
class MagicIndicator extends StatefulWidget implements PreferredSizeWidget {
  /// 创建一个高度由 [height] 指定的导航栏。
  ///
  /// [navigator] 描述标题、指示器和排版。[controller]、[pageController]
  /// 和 [animation] 最多传入一个。全为空时从 [DefaultTabController] 获取。
  /// [onTap] 用于监听点击，[onSelected] 监听索引改变，[onScrolled] 监听帧。
  /// 使用 [selectionDuration] 和 [selectionCurve] 可让本行脱离拖动、独立回弹。
  const MagicIndicator({
    super.key,
    required this.navigator,
    this.controller,
    this.pageController,
    this.animation,
    this.height = 45,
    this.onTap,
    this.onSelected,
    this.onScrolled,
    this.interactive = true,
    this.tapDuration,
    this.tapCurve = const PowerCurve(2.5, decelerate: true),
    this.selectionDuration = Duration.zero,
    this.selectionCurve = const MagicCosineCurve(),
  }) : assert(height >= 0),
       assert(controller == null || pageController == null),
       assert(animation == null || (controller == null && pageController == null));

  /// 当前行使用的导航器，可替换为自定义 [MagicNavigator]。
  final MagicNavigator navigator;

  /// 与 [TabBarView] 或非滑动容器共用的控制器。
  ///
  /// 长度必须等于 [MagicNavigator.itemCount]，更换数据时应同时更换控制器。
  final TabController? controller;

  /// 与单个 [PageView] 共享的控制器，点击会调用其翻页方法。
  ///
  /// 尚未挂载时显示初始页。页面数量由 [navigator] 提供。
  final PageController? pageController;

  /// 自定义连续页码，例如其他版本 TabController 的 animation。
  ///
  /// 该模式只读取位置，需在 [onTap] 中自行驱动外部控制器。
  final ValueListenable<double>? animation;

  /// 导航栏高度，默认 45，作为 AppBar 底部时也会报告此高度。
  final double height;

  /// 点击回调，参数是被点击的标题索引，重复点击当前项也会触发。
  ///
  /// 内置控制器会先切页再触发此回调，一般无需再次调用 animateTo。
  final ValueChanged<int>? onTap;

  /// 选中项发生变化时收到新索引，包括程序切换与手指拖动，不报告初始值。
  ///
  /// 与 [TabBarView] 共用控制器和 [ScrollNotificationObserver] 时，松手后
  /// 开始吸附的第一帧即报告目标页。此时 [TabController.index] 可能仍是旧值，
  /// 请使用回调传入的索引。轻拖回弹不会触发切换，停稳时不会重复报告。
  /// 收不到分页通知时按控制器索引更新。需要等页面停稳可监听 [ScrollEndNotification]。
  final ValueChanged<int>? onSelected;

  /// 每次位置或选中状态变化后的快照，包括独立回弹产生的越界坐标。
  ///
  /// 回调内宜只更新依赖位置的局部 UI，避免反向设置同一控制器。
  final ValueChanged<MagicPosition>? onScrolled;

  /// 是否允许点击导航切页，关闭后页面手势仍可驱动指示器。
  final bool interactive;

  /// 点击切页的时长，默认按距离计算，每跨一页增加 100 毫秒，上限 600 毫秒。
  ///
  /// 传入 [Duration.zero] 可直接跳转，不影响手指拖动。
  final Duration? tapDuration;

  /// 点击时页面运动的曲线，默认使用 Android ViewPager 的五次减速。
  final Curve tapCurve;

  /// 是否仅在选中项改变时单独播放指定时长的指示器动画。
  ///
  /// 默认值 [Duration.zero] 表示跟随控制器逐帧运动。非零时手指拖动
  /// 不直接驱动本行，适合只响应选择事件或需要越界回弹的场景。
  final Duration selectionDuration;

  /// 独立动画的插值曲线，仅在 [selectionDuration] 非零时生效。
  ///
  /// 可传 [MagicOvershootCurve]，指示器会按首尾标题宽度外推越界坐标。
  final Curve selectionCurve;

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  State<MagicIndicator> createState() => _MagicIndicatorState();
}

class _MagicIndicatorState extends State<MagicIndicator> with SingleTickerProviderStateMixin {
  var _frame = ValueNotifier<MagicPosition>(
    const MagicPosition(
      page: 0,
      selectedIndex: 0,
      previousIndex: 0,
      changing: false,
      forward: true,
    ),
  );
  late final _motion = AnimationController.unbounded(vsync: this)..addListener(_publish);
  TabController? _tabs;
  Listenable? _source;
  int _count = -1;
  int _selected = 0;
  int _previous = 0;
  int? _destination;
  ScrollNotificationObserverState? _scrollObserver;
  BuildContext? _dragSource;
  double? _dragPage;
  bool _binding = false;

  bool get _independent => widget.selectionDuration > Duration.zero;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bind();
  }

  @override
  void didUpdateWidget(MagicIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    _bind(force: oldWidget.selectionDuration != widget.selectionDuration);
  }

  void _bind({bool force = false}) {
    final tabs =
        widget.controller ??
        (widget.pageController == null && widget.animation == null
            ? DefaultTabController.maybeOf(context)
            : null);
    final source = widget.animation ?? widget.pageController ?? tabs?.animation;
    final count = widget.navigator.itemCount;
    if (source == null && count != 0) {
      throw FlutterError(
        'MagicIndicator 需要 TabController、PageController、animation 或上层 DefaultTabController。',
      );
    }
    if (tabs != null && tabs.length != count) {
      throw FlutterError('TabController.length 为 ${tabs.length}，导航项数为 $count，两者必须相等。');
    }
    // 标题、圆点和自定义导航使用相同的选中时机，跟手进度仍从控制器动画读取。
    final observer = tabs == null ? null : ScrollNotificationObserver.maybeOf(context);
    if (!force &&
        identical(_source, source) &&
        _tabs == tabs &&
        _count == count &&
        _scrollObserver == observer) {
      return;
    }
    _binding = true;
    _detach();
    _count = count;
    _tabs = tabs;
    _source = source;
    _destination = null;
    _selected = _previous = tabs?.index ?? _bounded(_page.round());
    _motion.value = _selected.toDouble();
    _scrollObserver = observer;
    _scrollObserver?.addListener(_onPageScroll);
    _source?.addListener(_update);
    _tabs?.addListener(_update);
    _binding = false;
    _publish(notify: false);
    // PageStorage 还原的滚动位置在 PageView 第一次布局后才可读。
    if (widget.pageController != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _update();
      });
    }
  }

  void _detach() {
    _scrollObserver?.removeListener(_onPageScroll);
    _scrollObserver = null;
    _dragSource = null;
    _dragPage = null;
    _source?.removeListener(_update);
    _tabs?.removeListener(_update);
  }

  // TabBarView 到 ScrollEnd 才提交相邻页的 index。只观察当前控制器的
  // 分页手势，忽略同一 Scaffold 里的其他分页器、列表及程序切页。
  void _onPageScroll(ScrollNotification event) {
    final metrics = event.metrics;
    final origin = event.context;
    if (event.depth != 0 || metrics is! PageMetrics || origin == null) return;
    if (event is ScrollStartNotification && event.dragDetails != null) {
      final view = origin.findAncestorWidgetOfExactType<TabBarView>();
      if (view == null || (view.controller ?? DefaultTabController.maybeOf(origin)) != _tabs) {
        return;
      }
      _dragSource = origin;
      _dragPage = metrics.page;
      return;
    }
    if (origin != _dragSource) return;
    if (event is ScrollEndNotification) {
      _dragSource = null;
      _dragPage = null;
      _destination = null;
      _update();
    } else if (event is ScrollUpdateNotification) {
      if (event.dragDetails != null) {
        _dragPage = metrics.page;
        return;
      }
      // 松手后第一帧的实际移动方向同时适用于慢拖、短距离甩动和回弹。
      // 用松手时的页码取整，避免第一帧已经越过目标时再多跳一页。
      final page = _dragPage;
      final delta = event.scrollDelta ?? 0;
      if (page == null || delta == 0 || _tabs!.indexIsChanging) return;
      _dragPage = null;
      _destination = _bounded(delta > 0 ? page.ceil() : page.floor());
      _update();
    }
  }

  int _bounded(int n) => n.clamp(0, math.max(0, _count - 1));

  double get _page {
    final pages = widget.pageController;
    if (pages != null) {
      if (pages.positions.length == 1 &&
          pages.position.hasContentDimensions &&
          pages.position.hasPixels &&
          pages.position.viewportDimension > 0) {
        return (pages.page ?? 0).clamp(0.0, math.max(0.0, _count - 1.0));
      }
      return _bounded(pages.initialPage).toDouble();
    }
    return widget.animation?.value ?? _tabs?.animation?.value ?? _selected.toDouble();
  }

  void _update() {
    if (!mounted || _binding || _count < 1) return;
    final pages = widget.pageController;
    if (_destination != null &&
        pages != null &&
        pages.positions.length == 1 &&
        pages.position.userScrollDirection != ScrollDirection.idle) {
      _destination = null;
    }
    if (_tabs?.indexIsChanging ?? false) {
      _dragPage = null;
      _destination = null;
    }
    final next = _destination ?? _tabs?.index ?? _bounded(_page.round());
    if (next != _selected) {
      _previous = _selected;
      _selected = next;
      if (_independent) {
        _motion.animateTo(
          next.toDouble(),
          duration: widget.selectionDuration,
          curve: widget.selectionCurve,
        );
      }
    }
    _publish();
  }

  void _publish({bool notify = true}) {
    if (_binding) return;
    final value = _independent ? _motion.value : _page;
    final old = _frame.value;
    final changing = _independent
        ? _motion.isAnimating
        : (_tabs?.indexIsChanging ?? _destination != null);
    if (notify && old.page == value && old.selectedIndex == _selected && old.changing == changing) {
      return;
    }
    final next = MagicPosition(
      page: value,
      selectedIndex: _selected,
      previousIndex: _previous,
      changing: changing,
      forward: value == old.page ? old.forward : value > old.page,
    );
    if (!notify) {
      // 控制器或标题数量变更时重置订阅。旧标题仍在树中，直接赋值会把
      // 新控制器的初始页当成一次选中事件，并触发旧滚动栏的回调。
      _frame.dispose();
      _frame = ValueNotifier(next);
      return;
    }
    _frame.value = next;
    if (old.selectedIndex != _selected) widget.onSelected?.call(_selected);
    widget.onScrolled?.call(next);
  }

  void _select(int index) {
    if (!widget.interactive || index < 0 || index >= _count) return;
    final duration =
        widget.tapDuration ??
        Duration(milliseconds: math.min(600, (1 + (index - _page).abs().round()) * 100));
    final pages = widget.pageController;
    if (_tabs != null) {
      _tabs!.animateTo(index, duration: duration, curve: widget.tapCurve);
    } else if (pages != null && pages.positions.length == 1) {
      if (duration == Duration.zero) {
        _destination = null;
        pages.jumpToPage(index);
      } else {
        _destination = index;
        final trip = pages.animateToPage(index, duration: duration, curve: widget.tapCurve);
        _update();
        trip.whenComplete(() {
          if (!mounted || widget.pageController != pages || _destination != index) return;
          _destination = null;
          _update();
        });
      }
    }
    widget.onTap?.call(index);
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: widget.height,
    child: widget.navigator.itemCount == 0
        ? const SizedBox.shrink()
        : IgnorePointer(
            ignoring: !widget.interactive,
            child: widget.navigator.build(context, _frame, _select),
          ),
  );

  @override
  void dispose() {
    _detach();
    _motion.dispose();
    _frame.dispose();
    super.dispose();
  }
}
