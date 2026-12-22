import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../models/subscription.dart';
import '../models/video_info.dart';
import '../services/url_validator.dart';

class WatchController extends ChangeNotifier {
  WatchController({this.file, List<Subscription>? items}) : items = items ?? [];

  static Future<WatchController> load(File file) async {
    var items = <Subscription>[];
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is List) {
        items = [for (final item in decoded) ?Subscription.fromJson(item)];
      }
    } on FileSystemException {
      // Belum pernah disimpan.
    } on FormatException {
      // File rusak; mulai kosong.
    }
    return WatchController(file: file, items: items);
  }

  final File? file;
  final List<Subscription> items;
  Future<void> _last = Future.value();

  Subscription? find(String url) {
    for (final item in items) {
      if (item.url == url) return item;
    }
    return null;
  }

  Future<void> add(String url, VideoInfo info) {
    if (find(url) != null) return _last;
    items.add(
      Subscription(
        url: url,
        title: info.title,
        known: {for (final part in info.parts) videoKey(part.url)},
      ),
    );
    return _changed();
  }

  Future<void> remove(Subscription item) {
    items.remove(item);
    return _changed();
  }

  /// Tidak berefek bila [url] tidak dipantau.
  Future<void> markKnown(String url, Iterable<VideoPart> parts) {
    final item = find(url);
    if (item == null) return _last;
    item.known.addAll(parts.map((p) => videoKey(p.url)));
    return _changed();
  }

  Future<void> _changed() {
    notifyListeners();
    final target = file;
    if (target == null) return _last;
    final json = jsonEncode([for (final item in items) item.toJson()]);
    return _last = _last.catchError((_) {}).then((_) async {
      await target.parent.create(recursive: true);
      await target.writeAsString(json);
    });
  }
}
