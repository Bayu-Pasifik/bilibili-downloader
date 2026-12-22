import 'dart:convert';
import 'dart:io';

import '../models/history_entry.dart';

class HistoryStore {
  HistoryStore(this.file);

  final File file;
  Future<void> _last = Future.value();

  Future<List<HistoryEntry>> load() async {
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is List) {
        return [for (final item in decoded) ?HistoryEntry.fromJson(item)];
      }
    } on FileSystemException {
      // Belum pernah disimpan.
    } on FormatException {
      // File rusak; mulai kosong.
    }
    return [];
  }

  /// Penulisan diantrekan agar dua download yang selesai bersamaan tidak
  /// saling menimpa setengah jalan.
  Future<void> save(List<HistoryEntry> entries) {
    final json = jsonEncode([for (final e in entries) e.toJson()]);
    return _last = _last.catchError((_) {}).then((_) async {
      await file.parent.create(recursive: true);
      await file.writeAsString(json);
    });
  }
}
