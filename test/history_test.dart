import 'dart:io';

import 'package:bilibili_downloader/controllers/history_controller.dart';
import 'package:bilibili_downloader/controllers/queue_controller.dart';
import 'package:bilibili_downloader/models/download_task.dart';
import 'package:bilibili_downloader/models/history_entry.dart';
import 'package:bilibili_downloader/services/history_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

HistoryEntry entry(String path) => HistoryEntry(
  title: path,
  filePath: path,
  quality: 'Terbaik',
  finishedAt: DateTime(2026, 12, 22, 8),
);

void main() {
  test('tersimpan, terbaru di depan, tanpa duplikat', () async {
    final dir = Directory.systemTemp.createTempSync('bili_history');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = HistoryStore(File('${dir.path}/h.json'));
    expect(await store.load(), isEmpty);

    final history = HistoryController(store: store);
    await Future.wait([
      history.add(entry('a')),
      history.add(entry('b')),
      history.add(entry('a')),
    ]);
    expect((await store.load()).map((e) => e.filePath), ['a', 'b']);

    await history.clear();
    expect(await store.load(), isEmpty);
    store.file.writeAsStringSync('[1, {"title": 2}]');
    expect(await store.load(), isEmpty);
  });

  test('hanya download yang selesai dilaporkan', () async {
    final downloader = FakeDownloader();
    final done = <DownloadTask>[];
    final failed = <DownloadTask>[];
    final queue = QueueController(
      downloader,
      onDone: done.add,
      onFailed: failed.add,
    );
    for (final url in ['1', '2']) {
      queue.add(
        url: url,
        title: url,
        quality: const Quality.video(),
        outputDir: 'o',
      );
    }
    downloader.handles[0].completer.complete('file');
    await queue.cancel(queue.tasks[1]);
    await Future<void>.delayed(Duration.zero);
    expect(done.map((t) => t.filePath), ['file']);
    // Yang dibatalkan bukan kegagalan.
    expect(failed, isEmpty);
  });
}
