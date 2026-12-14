import 'dart:convert';
import 'dart:ui' show FramePhase, FrameTiming;

import 'package:flutter/foundation.dart' show kProfileMode;
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:material_ui/material_ui.dart';

import 'scenes.dart';

/// 在真机上运行 `flutter run --profile -t benchmark/profile.dart`。
///
/// 预热每个场景后，输出三段 MI_PROFILE JSON。UI 与光栅线程分别统计，
/// 不将两者相加。展示刷新率取设备报告值，实际回调间隔单独记录。
void main() {
  if (!kProfileMode) {
    throw StateError('请使用 flutter run --profile -t benchmark/profile.dart');
  }
  runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: _Benchmark()));
}

typedef _Scene = Widget Function(String, Animation<double>);
const _variants = <String, _Scene>{'current': buildScene};

class _Benchmark extends StatefulWidget {
  const _Benchmark();

  @override
  State<_Benchmark> createState() => _BenchmarkState();
}

class _BenchmarkState extends State<_Benchmark> with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );
  final _frames = <FrameTiming>[];
  final _summary = <String>[];
  Widget? _scene;
  String _label = 'Preparing';

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_collect);
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  void _collect(List<FrameTiming> batch) => _frames.addAll(batch);

  Future<void> _run() async {
    for (final scene in ['gallery', 'custom', 'resize']) {
      for (final variant in _variants.entries) {
        if (!mounted) return;
        _animation.value = 0;
        setState(() {
          _label = '${variant.key} / $scene';
          _scene = KeyedSubtree(key: UniqueKey(), child: variant.value(scene, _animation));
        });
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted) return;
        _frames.clear();
        _animation.repeat(reverse: true);
        await Future<void>.delayed(const Duration(milliseconds: 3000));
        if (!mounted) return;
        _animation.stop();
        // Profile 模式批量投递帧记录，等最后一批到达后再截取样本。
        await Future<void>.delayed(const Duration(milliseconds: 300));
        if (!mounted) return;
        _report(scene, variant.key, View.of(context).display.refreshRate);
      }
    }
    if (!mounted) return;
    setState(() {
      _label = 'Finished';
      _scene = null;
    });
    debugPrint('MI_DONE');
  }

  void _report(String scene, String variant, double hz) {
    int stamp(FrameTiming t) => t.timestampInMicroseconds(FramePhase.vsyncStart);
    if (_frames.length < 2) throw StateError('缺少帧样本，请在前台保持运行。');
    final end = stamp(_frames.last);
    // 以时钟过滤启动预热帧，避免 60Hz 与高刷设备采样时长不同。
    final sample = _frames.where((t) => stamp(t) > end - 2000000).toList();
    final ui = [for (final t in sample) t.buildDuration.inMicroseconds]..sort();
    final raster = [for (final t in sample) t.rasterDuration.inMicroseconds]..sort();
    final gaps = [for (int i = 1; i < sample.length; i++) stamp(sample[i]) - stamp(sample[i - 1])]
      ..sort();
    if (gaps.isEmpty) throw StateError('采样期间应用进入了后台。');
    double percentile(List<int> values, double p) => values[(p * values.length).ceil() - 1] / 1000;
    final medianInterval = percentile(gaps, .5);
    final budget = 1000000 / hz;
    final result = {
      'variant': variant,
      'scene': scene,
      'frames': sample.length,
      'displayHz': hz,
      'medianIntervalMs': medianInterval,
      'uiP50': percentile(ui, .5),
      'uiP90': percentile(ui, .9),
      'rasterP50': percentile(raster, .5),
      'rasterP90': percentile(raster, .9),
      'overBudget': sample
          .where(
            (t) =>
                t.buildDuration.inMicroseconds > budget || t.rasterDuration.inMicroseconds > budget,
          )
          .length,
    };
    debugPrint('MI_PROFILE ${jsonEncode(result)}');
    _summary.add(
      '$variant / $scene · ${sample.length} frames\n'
      'P90 UI ${result['uiP90']} ms · raster ${result['rasterP90']} ms',
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          Padding(padding: const EdgeInsets.all(12), child: Text(_label)),
          Expanded(child: _scene ?? SingleChildScrollView(child: Text(_summary.join('\n\n')))),
        ],
      ),
    ),
  );

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_collect);
    _animation.dispose();
    super.dispose();
  }
}
