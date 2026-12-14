import 'package:flutter_magic_indicator/flutter_magic_indicator.dart';
import 'package:flutter_magic_indicator_example/demo/app.dart' show buildScrollableExample;
import 'package:material_ui/material_ui.dart';

/// 真机测试的固定负载，分别覆盖原版九行、自定义标题和重复测量场景。
///
/// [scene] 指定测试内容。[progress] 在前两页间往返，所有场景使用同一个
/// 驱动信号，避免把触摸采样或手势速度差异混入对照结果。
Widget buildScene(String scene, Animation<double> progress) {
  switch (scene) {
    case 'gallery':
      return DefaultTabController(length: 11, child: _Gallery(progress));
    case 'custom':
      return Column(
        children: [
          for (var i = 0; i < 9; ++i)
            MagicIndicator(
              animation: progress,
              navigator: CommonNavigator(
                titles: List.generate(
                  11,
                  (i) => MagicTitle.custom(
                    contentSize: const Size(70, 36),
                    builder: (context, state) => Center(
                      child: Transform.scale(
                        scale: .75 + .25 * state.progress,
                        child: Text(
                          'Tab $i',
                          style: TextStyle(
                            color: state.isSelected
                                ? const Color(0xff3f51b5)
                                : const Color(0xff777777),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    case 'resize':
      // 即使业务组件每帧创建新列表，排版内容相同时也应能复用测量值。
      return AnimatedBuilder(
        animation: progress,
        builder: (context, _) => FractionallySizedBox(
          widthFactor: .75 + .25 * progress.value,
          child: MagicIndicator(
            animation: progress,
            navigator: CommonNavigator(
              titles: List.generate(60, (i) => MagicTitle('Channel $i')),
              indicator: const LinePagerIndicator(mode: LineMode.wrapContent),
            ),
          ),
        ),
      );
    default:
      throw ArgumentError.value(scene, 'scene');
  }
}

class _Gallery extends StatefulWidget {
  const _Gallery(this.progress);
  final Animation<double> progress;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  late TabController _tabs;

  void _move() => _tabs.offset = widget.progress.value;

  @override
  void initState() {
    super.initState();
    widget.progress.addListener(_move);
  }

  @override
  void didUpdateWidget(_Gallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress != widget.progress) {
      oldWidget.progress.removeListener(_move);
      widget.progress.addListener(_move);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tabs = DefaultTabController.of(context);
  }

  @override
  Widget build(BuildContext context) =>
      buildScrollableExample(const Center(child: Text('CUPCAKE')));

  @override
  void dispose() {
    widget.progress.removeListener(_move);
    super.dispose();
  }
}
