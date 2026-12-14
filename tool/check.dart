import 'dart:io';

/// 在库根目录执行 `dart tool/check.dart`，检查组件和示例两个工程。
///
/// 传入 `--offline` 可只使用本地 pub 缓存。只检查格式，不改写源码。
/// 任一步失败即保留该进程的退出码，便于在 CI 和本地使用同一命令。
Future<void> main(List<String> arguments) async {
  if (arguments.isNotEmpty && (arguments.length != 1 || arguments.first != '--offline')) {
    stderr.writeln('用法  dart tool/check.dart [--offline]');
    exitCode = 64;
    return;
  }

  final root = File.fromUri(Platform.script).parent.parent;
  final example = Directory.fromUri(root.uri.resolve('example/'));
  // Flutter 在根包解析依赖时会一并解析 example/pubspec.yaml。
  final checks = [
    (root, ['flutter', 'pub', 'get', ...arguments]),
    (
      root,
      [
        'dart',
        'format',
        '--output=none',
        '--set-exit-if-changed',
        'lib',
        'test',
        'tool',
        'example/lib',
        'example/test',
        'example/benchmark',
      ],
    ),
    (root, ['dart', 'analyze', '--fatal-infos']),
    (root, ['flutter', 'test', '--no-pub']),
    (example, ['flutter', 'test', '--no-pub']),
  ];
  for (final (directory, command) in checks) {
    final area = directory == root ? 'package' : 'example';
    stdout.writeln('\n[$area] ${command.join(' ')}');
    final process = await Process.start(
      command.first,
      command.sublist(1),
      workingDirectory: directory.path,
      runInShell: Platform.isWindows,
      mode: ProcessStartMode.inheritStdio,
    );
    final result = await process.exitCode;
    if (result != 0) {
      exitCode = result;
      return;
    }
  }
}
