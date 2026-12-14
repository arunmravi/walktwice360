// Runs the Python pipeline scripts (../scripts) as a local process and streams their output.

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

class PipelineRunner {
  PipelineRunner(this.projectRoot);
  final String projectRoot;

  /// Prefer the project's virtual environment, fall back to python on PATH.
  String get python {
    final venv = p.join(projectRoot, '.venv', 'Scripts', 'python.exe');
    return File(venv).existsSync() ? venv : 'python';
  }

  Future<int> run(String script, List<String> args, void Function(String line) log) async {
    final proc = await Process.start(
      python,
      [p.join(projectRoot, 'scripts', script), ...args],
      workingDirectory: projectRoot,
    );
    proc.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen(log);
    proc.stderr.transform(utf8.decoder).transform(const LineSplitter()).listen((l) => log('! $l'));
    final code = await proc.exitCode;
    log('$script finished with exit code $code');
    return code;
  }

  /// Telemetry for every .insv in the walk folder, then SLAM video + frames from export.mp4.
  Future<void> processWalk(String walkDir, void Function(String) log) async {
    final dir = Directory(walkDir);
    if (!dir.existsSync()) {
      log('Folder not found: $walkDir');
      return;
    }
    final insv = dir.listSync().whereType<File>().where((f) => f.path.toLowerCase().endsWith('.insv'));
    for (final f in insv) {
      await run('extract_telemetry.py', [f.path], log);
    }
    final export = File(p.join(walkDir, 'export.mp4'));
    if (export.existsSync()) {
      await run('prepare_video.py', [export.path], log);
    } else {
      log('No export.mp4 yet: export the walk from Insta360 Studio as a 360 video into this folder.');
    }
  }
}
