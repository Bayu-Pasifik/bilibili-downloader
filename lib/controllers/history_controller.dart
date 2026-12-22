import 'package:material_ui/material_ui.dart';

import '../models/history_entry.dart';
import '../services/history_store.dart';

class HistoryController extends ChangeNotifier {
  HistoryController({List<HistoryEntry>? entries, this.store})
    : entries = entries ?? [];

  static const limit = 200;

  /// Terbaru di depan.
  final List<HistoryEntry> entries;
  final HistoryStore? store;

  Future<void> add(HistoryEntry entry) {
    entries
      ..removeWhere((e) => e.filePath == entry.filePath)
      ..insert(0, entry);
    if (entries.length > limit) entries.removeLast();
    return _changed();
  }

  Future<void> remove(HistoryEntry entry) {
    entries.remove(entry);
    return _changed();
  }

  Future<void> clear() {
    entries.clear();
    return _changed();
  }

  Future<void> _changed() async {
    notifyListeners();
    await store?.save(entries);
  }
}
