import 'dart:io';

import 'package:bilibili_downloader/controllers/queue_controller.dart';
import 'package:bilibili_downloader/models/download_task.dart';
import 'package:bilibili_downloader/services/queue_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  test('yang belum selesai pulih dan jalan lagi setelah ditutup', () async {
    final dir = Directory.systemTemp.createTempSync('bili_queue');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = QueueStore(File('${dir.path}/q.json'));

    final first = FakeDownloader();
    final queue = QueueController(first, store: store);
    for (final url in ['1', '2', '3', '4']) {
      queue.add(
        url: url,
        title: url,
        quality: const Quality.video(720),
        outputDir: 'o',
        extras: (subtitles: false, danmaku: true),
      );
    }
    first.handles[0].completer.complete('file');
    first.handles[1].completer.completeError(Exception('rusak'));
    await Future<void>.delayed(Duration.zero);
    await queue.shutdown();
    await Future<void>.delayed(const Duration(milliseconds: 200));

    final restored = await store.load();
    expect(restored.map((t) => t.url), ['2', '3', '4']);
    expect(restored.map((t) => t.status), [
      DownloadStatus.failed,
      DownloadStatus.queued,
      DownloadStatus.queued,
    ]);
    expect(restored.last.quality, const Quality.video(720));
    expect(restored.last.extras.danmaku, isTrue);

    final second = FakeDownloader();
    final again = QueueController(second, store: store, restored: restored);
    expect(second.handles.map((h) => h.task.url), ['3', '4']);
    await again.shutdown();
  });
}
