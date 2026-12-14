// Find an Insta360 camera or SD card plugged into this PC and copy its .insv files
// into data/routes/<route>/<yyyy-mm-dd>/.
// Insta360 cards keep videos in <drive>:\DCIM\Camera01 (and Camera02... when full).

import 'dart:io';

import 'package:path/path.dart' as p;

class CardImporter {
  /// Every DCIM\Camera* folder on drives D: to Z:.
  static List<Directory> findCameraFolders() {
    final found = <Directory>[];
    for (var c = 'D'.codeUnitAt(0); c <= 'Z'.codeUnitAt(0); c++) {
      final dcim = Directory('${String.fromCharCode(c)}:\\DCIM');
      try {
        if (!dcim.existsSync()) continue;
        found.addAll(dcim
            .listSync()
            .whereType<Directory>()
            .where((d) => p.basename(d.path).toLowerCase().startsWith('camera')));
      } on FileSystemException {
        // drive not ready (empty card reader etc.)
      }
    }
    return found;
  }

  static List<File> listInsv(Directory folder) {
    final files = folder
        .listSync()
        .whereType<File>()
        .where((f) => f.path.toLowerCase().endsWith('.insv'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    return files;
  }

  static String dayFolder(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Copies [src] into the walk folder named after its recording day. Skips files already there.
  static Future<File> importFile(File src, String projectRoot, String routeId,
      {void Function(int copied, int total)? onProgress}) async {
    final day = dayFolder(src.lastModifiedSync());
    final dest = File(p.join(projectRoot, 'data', 'routes', routeId, day, p.basename(src.path)));
    final total = src.lengthSync();
    if (dest.existsSync() && dest.lengthSync() == total) return dest;
    await dest.parent.create(recursive: true);

    final tmp = File('${dest.path}.part');
    final sink = tmp.openWrite();
    var copied = 0;
    await for (final chunk in src.openRead()) {
      sink.add(chunk);
      copied += chunk.length;
      onProgress?.call(copied, total);
    }
    await sink.close();
    return tmp.rename(dest.path);
  }
}
