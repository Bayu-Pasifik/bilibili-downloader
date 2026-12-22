import 'dart:convert';
import 'dart:io';

import '../models/download_task.dart';

/// Menyimpan download yang belum selesai agar tidak hilang saat ditutup.
class QueueStore {
  QueueStore(this.file);

  final File file;
  Future<void> _last = Future.value();

  Future<List<DownloadTask>> load() async {
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is List) {
        return [
          for (final (i, item) in decoded.indexed)
            ?DownloadTask.fromJson(item, id: i + 1),
        ];
      }
    } on FileSystemException {
      // Belum pernah disimpan.
    } on FormatException {
      // File rusak; mulai kosong.
    }
    return [];
  }

  Future<void> save(List<DownloadTask> tasks) {
    final json = jsonEncode([for (final t in tasks) t.toJson()]);
    return _last = _last.catchError((_) {}).then((_) async {
      await file.parent.create(recursive: true);
      await file.writeAsString(json);
    });
  }
}
