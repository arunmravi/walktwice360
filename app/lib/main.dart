import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import 'services/card_import.dart';
import 'services/osc_client.dart';
import 'services/pipeline_runner.dart';

void main() => runApp(const WalkTwiceApp());

class WalkTwiceApp extends StatelessWidget {
  const WalkTwiceApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'WalkTwice360',
        theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
        home: const HomePage(),
      );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // During development the app runs from <project>/app, so the project root is one level up.
  final projectRoot = TextEditingController(text: Directory.current.parent.path);
  final routeId = TextEditingController(text: 'r01');
  final walkDir = TextEditingController();

  final osc = OscClient();
  final logLines = <String>[];
  List<File> cardFiles = [];
  String cameraStatus = 'Not connected';
  bool busy = false;

  void log(String line) => setState(() {
        logLines.add(line);
        if (logLines.length > 500) logLines.removeAt(0);
      });

  Future<void> guard(Future<void> Function() job) async {
    setState(() => busy = true);
    try {
      await job();
    } catch (e) {
      log('Error: $e');
    } finally {
      setState(() => busy = false);
    }
  }

  // ---- USB / SD card ----
  Future<void> scanCard() => guard(() async {
        final folders = CardImporter.findCameraFolders();
        cardFiles = [for (final d in folders) ...CardImporter.listInsv(d)];
        log(folders.isEmpty
            ? 'No camera or SD card found. Connect the camera by USB (USB drive mode) or insert the card.'
            : 'Found ${cardFiles.length} .insv files in ${folders.map((d) => d.path).join(', ')}');
      });

  Future<void> importCard() => guard(() async {
        for (final f in cardFiles) {
          var lastPct = -1;
          final dest = await CardImporter.importFile(f, projectRoot.text, routeId.text,
              onProgress: (c, t) {
            final pct = (100 * c / t).floor();
            if (pct % 10 == 0 && pct != lastPct) {
              lastPct = pct;
              log('${p.basename(f.path)}: $pct%');
            }
          });
          walkDir.text = dest.parent.path;
          log('Imported -> ${dest.path}');
        }
      });

  // ---- Wi-Fi (OSC) ----
  Future<void> connectWifi() => guard(() async {
        final i = await osc.info();
        setState(() => cameraStatus = '${i['model'] ?? 'Insta360'} · firmware ${i['firmwareVersion'] ?? '?'}');
        log('Connected over Wi-Fi: $cameraStatus');
      });

  Future<void> startRec() => guard(() async {
        await osc.startRecording();
        log('Recording started');
      });

  Future<void> stopRec() => guard(() async {
        await osc.stopRecording();
        log('Recording stopped');
      });

  Future<void> listWifiFiles() => guard(() async {
        final files = await osc.listVideos();
        log('Camera has ${files.length} videos:');
        for (final f in files) {
          log('  ${f.name}');
        }
      });

  // ---- Pipeline ----
  Future<void> processWalk() =>
      guard(() => PipelineRunner(projectRoot.text).processWalk(walkDir.text, log));

  @override
  void dispose() {
    osc.close();
    super.dispose();
  }

  Widget section(String title, List<Widget> children) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            ...children,
          ]),
        ),
      );

  Widget buttons(List<Widget> b) => Wrap(spacing: 8, runSpacing: 8, children: b);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('WalkTwice360'),
        bottom: busy ? const PreferredSize(preferredSize: Size.fromHeight(4), child: LinearProgressIndicator()) : null,
      ),
      body: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 460,
          child: ListView(padding: const EdgeInsets.all(12), children: [
            section('Project', [
              TextField(controller: projectRoot, decoration: const InputDecoration(labelText: 'Project folder')),
              TextField(controller: routeId, decoration: const InputDecoration(labelText: 'Route ID')),
            ]),
            section('1 · Import from camera (USB or SD card)', [
              buttons([
                FilledButton(onPressed: busy ? null : scanCard, child: const Text('Scan')),
                FilledButton.tonal(
                    onPressed: busy || cardFiles.isEmpty ? null : importCard,
                    child: Text('Import ${cardFiles.length} files')),
              ]),
            ]),
            section('Camera over Wi-Fi (OSC)', [
              Text('Join the camera\'s Wi-Fi first. Status: $cameraStatus'),
              const SizedBox(height: 8),
              buttons([
                OutlinedButton(onPressed: busy ? null : connectWifi, child: const Text('Connect')),
                OutlinedButton(onPressed: busy ? null : startRec, child: const Text('Start recording')),
                OutlinedButton(onPressed: busy ? null : stopRec, child: const Text('Stop')),
                OutlinedButton(onPressed: busy ? null : listWifiFiles, child: const Text('List videos')),
              ]),
            ]),
            section('2 · Process a walk', [
              const Text('Export the walk from Insta360 Studio as export.mp4 into its folder, then:'),
              TextField(controller: walkDir, decoration: const InputDecoration(labelText: 'Walk folder')),
              const SizedBox(height: 8),
              FilledButton(onPressed: busy ? null : processWalk, child: const Text('Extract telemetry + prepare video')),
            ]),
          ]),
        ),
        const VerticalDivider(width: 1),
        Expanded(
          child: Container(
            color: Colors.black,
            padding: const EdgeInsets.all(12),
            child: ListView.builder(
              itemCount: logLines.length,
              itemBuilder: (_, i) => Text(logLines[i],
                  style: const TextStyle(fontFamily: 'Consolas', fontSize: 12, color: Colors.white70)),
            ),
          ),
        ),
      ]),
    );
  }
}
