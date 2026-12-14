part of 'app.dart';

const _channels = [
  'CUPCAKE',
  'DONUT',
  'ECLAIR',
  'GINGERBREAD',
  'HONEYCOMB',
  'ICE_CREAM_SANDWICH',
  'JELLY_BEAN',
  'KITKAT',
  'LOLLIPOP',
  'M',
  'NOUGAT',
];
const _fixed = ['KITKAT', 'NOUGAT', 'DONUT'];
const _noTab = ['CUPCAKE', 'DONUT', 'ECLAIR', 'GINGERBREAD', 'NOUGAT', 'DONUT'];
const _custom = ['NOUGAT', 'DONUT', 'ECLAIR', 'KITKAT'];

const _white = Color(0xffffffff);
const _black = Color(0xff000000);
const _gray = Color(0xff888888);
const _light = Color(0xffcccccc);
const _red = Color(0xffe94220);
const _wine = Color(0xffbc2a2a);
const _green = Color(0xff00c853);
const _orange = Color(0xfff57c00);
const _cyan = Color(0xff40c4ff);
const _slate = Color(0xff455a64);

class _DemoScrollBehavior extends MaterialScrollBehavior {
  const _DemoScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();
}

enum _Example {
  scrollable('scrollable tab', _channels),
  fixed('fixed tab', _fixed),
  dynamicTab('dynamic tab', _channels),
  onlyIndicator('no tab, only indicator', _noTab),
  fragments('work with fragment container', _fixed),
  badge('tab with badge view', _fixed),
  customLayout('load custom layout', _custom),
  customNavigator('custom navigator', _channels);

  const _Example(this.title, this.pages);
  final String title;
  final List<String> pages;
}

// Android TextView 默认保留字体上下留白，基线相对 Flutter 的居中排版略低。
Widget _barTitle(String text) => Transform.translate(
  offset: const Offset(0, .75),
  child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
);

class _Home extends StatelessWidget {
  const _Home();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: _barTitle('magicindicatordemo')),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          vertical: 16,
          horizontal: MediaQuery.sizeOf(context).width >= 820 ? 64 : 16,
        ),
        child: Column(
          children: [
            for (final item in _Example.values)
              _DemoButton(
                label: item.title,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      settings: RouteSettings(name: '/${item.name}'),
                      builder: (_) => _ExampleScreen(item),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    ),
  );
}

class _DemoButton extends StatelessWidget {
  const _DemoButton({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    width: double.infinity,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xffd6d7d7),
          foregroundColor: const Color(0xde000000),
          elevation: 1.5,
          shadowColor: const Color(0x70000000),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(2))),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Transform.translate(
            offset: const Offset(0, .5),
            child: Text(
              label.toUpperCase(),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, letterSpacing: 0),
            ),
          ),
        ),
      ),
    ),
  );
}

// Android ViewPager 起滑前会扣除一次 scaledPagingTouchSlop，通常为系统
// touchSlop 的两倍。只在示例中模拟它，复用组件时保留业务页面的滚动物理。
class _PagerPhysics extends ClampingScrollPhysics {
  const _PagerPhysics(this.consume, {super.parent});

  final double Function(double) consume;

  @override
  _PagerPhysics applyTo(ScrollPhysics? ancestor) =>
      _PagerPhysics(consume, parent: buildParent(ancestor));

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) =>
      super.applyPhysicsToUserOffset(position, consume(offset));
}

class _ExampleScreen extends StatefulWidget {
  const _ExampleScreen(this.example);
  final _Example example;

  @override
  State<_ExampleScreen> createState() => _ExampleScreenState();
}

class _ExampleScreenState extends State<_ExampleScreen> {
  late int _count = widget.example.pages.length;
  final _random = math.Random();
  Timer? _timeout;
  String? _message;

  double? _pendingDrag;
  double _pagingSlop = 16;

  void _startPointer(PointerDownEvent event) {
    // 系统注入的触屏事件可能没有工具类型。鼠标和触控板保留精确位移。
    _pendingDrag = switch (event.kind) {
      PointerDeviceKind.mouse || PointerDeviceKind.trackpad => null,
      _ => 0,
    };
    _pagingSlop = 2 * (MediaQuery.gestureSettingsOf(context).touchSlop ?? 8);
  }

  double _consumeDrag(double delta) {
    final pending = _pendingDrag;
    if (pending == null) return delta;
    final total = pending + delta;
    if (total.abs() <= _pagingSlop) {
      _pendingDrag = total;
      return 0;
    }
    // 扣一次起滑距离后，即使手指折返，也不再扣第二次。
    _pendingDrag = null;
    return total - total.sign * _pagingSlop;
  }

  void _randomPage() {
    _timeout?.cancel();
    setState(() {
      _count = 1 + _random.nextInt(_channels.length);
      _message = '$_count page';
    });
    _timeout = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _message = null);
    });
  }

  @override
  void dispose() {
    _timeout?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.example;
    final pages = item.pages.take(_count).toList(growable: false);
    final pager = Listener(
      onPointerDown: _startPointer,
      child: TabBarView(
        dragStartBehavior: DragStartBehavior.down,
        physics: _PagerPhysics(_consumeDrag),
        children: [
          for (final text in pages)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 24, color: _black, letterSpacing: 0),
                ),
              ),
            ),
        ],
      ),
    );
    final body = switch (item) {
      _Example.scrollable => buildScrollableExample(pager),
      _Example.fixed => _fixedExample(context, pager, badges: false),
      _Example.dynamicTab => _dynamicExample(pager, pages, _randomPage, _message),
      _Example.onlyIndicator => _onlyIndicatorExample(pager),
      _Example.fragments => const _FragmentExample(),
      _Example.badge => _fixedExample(context, pager, badges: true),
      _Example.customLayout => _layoutExample(pager),
      _Example.customNavigator => _navigatorExample(pager),
    };
    // Android 示例通过系统返回键退出，桌面和 Web 额外提供返回按钮。
    final systemBack = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: !systemBack, title: _barTitle(item.title)),
      body: SafeArea(
        child: DefaultTabController(
          length: _count,
          initialIndex: item == _Example.fragments ? 1 : 0,
          child: body,
        ),
      ),
    );
  }
}

// 充足高度下保留原版行距；横屏或分屏的有限高度下仍能滚动访问全部行。
Widget _topRows(List<Widget> rows, Widget pager) => LayoutBuilder(
  builder: (context, box) {
    final maxHeight = math.max(0.0, box.maxHeight - 88);
    return Column(
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SingleChildScrollView(child: Column(children: rows)),
        ),
        Expanded(child: pager),
      ],
    );
  },
);

Widget _row(Widget child, {Color? background, double gap = 5}) => Padding(
  padding: EdgeInsets.only(top: gap),
  child: ColoredBox(color: background ?? const Color(0x00000000), child: child),
);
