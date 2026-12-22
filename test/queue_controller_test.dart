import 'package:bilibili_downloader/controllers/queue_controller.dart';
import 'package:bilibili_downloader/models/download_task.dart';
import 'package:bilibili_downloader/services/error_mapper.dart';
import 'package:bilibili_downloader/services/progress_parser.dart';
import 'package:bilibili_downloader/services/ytdlp_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  late FakeDownloader downloader;
  late QueueController queue;

  setUp(() {
    downloader = FakeDownloader();
    queue = QueueController(downloader);
  });

  void add(String url) => queue.add(
    url: url,
    title: url,
    quality: const Quality.video(720),
    outputDir: 'out',
  );

  test('maksimal dua berjalan, berikutnya menyusul', () async {
    for (final url in ['a', 'b', 'c']) {
      add(url);
    }
    expect(downloader.handles, hasLength(2));
    expect(queue.tasks.last.status, DownloadStatus.queued);

    downloader.handles.first.completer.complete('a.mp4');
    await pumpEventQueue();

    expect(queue.tasks.first.status, DownloadStatus.done);
    expect(queue.tasks.first.filePath, 'a.mp4');
    expect(downloader.handles, hasLength(3));
  });

  test('jeda, lanjutkan, batalkan, dan ulangi sekaligus', () async {
    for (final url in ['a', 'b', 'c']) {
      add(url);
    }
    await queue.pauseAll();
    await pumpEventQueue();
    expect(queue.tasks.map((t) => t.status).toSet(), {DownloadStatus.paused});
    expect(downloader.handles, hasLength(2));

    queue.resumeAll();
    expect(queue.tasks.where((t) => t.isActive), hasLength(2));
    downloader.handles.last.completer.completeError(YtDlpException('x'));
    await pumpEventQueue();
    expect(queue.canRetryFailed, isTrue);
    queue.retryFailed();
    expect(queue.canRetryFailed, isFalse);

    await queue.cancelAll();
    await pumpEventQueue();
    expect(queue.tasks.map((t) => t.status).toSet(), {
      DownloadStatus.cancelled,
    });
  });

  test('gangguan jaringan diulang otomatis, lalu menyerah', () async {
    queue = QueueController(downloader, retryDelay: Duration.zero);
    add('a');
    final task = queue.tasks.single;
    for (var i = 0; i < 3; i++) {
      downloader.handles.last.completer.completeError(
        YtDlpException(describeError('connection reset')),
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(downloader.handles, hasLength(3));
    expect(task.status, DownloadStatus.failed);
  });

  test('urutan antrean bisa ditukar', () async {
    for (final url in ['a', 'b', 'c', 'd']) {
      add(url);
    }
    final last = queue.tasks.last;
    expect(queue.canMove(queue.tasks.first, 1), isFalse);
    expect(queue.canMove(last, 1), isFalse);
    queue.move(last, -1);
    expect(queue.tasks.map((t) => t.url), ['a', 'b', 'd', 'c']);
    downloader.handles.first.completer.complete('a.mp4');
    await pumpEventQueue();
    expect(downloader.handles.last.task.url, 'd');
  });

  test('progress gabungan antrean', () async {
    expect(queue.progress, isNull);
    for (final url in ['a', 'b', 'c']) {
      add(url);
    }
    downloader.handles.first.completer.complete('a.mp4');
    await pumpEventQueue();
    downloader.handles[1].emit(const ProgressEvent(percent: 0.5));
    expect(queue.progress, closeTo(0.5, 0.001));
    await queue.cancelAll();
    expect(queue.progress, isNull);
  });

  test('jadwal menahan antrean sampai waktunya', () async {
    add('a');
    final task = queue.tasks.single;
    queue.schedule(DateTime.now().add(const Duration(milliseconds: 100)));
    await pumpEventQueue();
    expect(task.status, DownloadStatus.queued);
    add('b');
    expect(downloader.handles, hasLength(1));
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(queue.startAt, isNull);
    expect(downloader.handles, hasLength(3));
  });

  test('tugas ganda diabaikan', () {
    add('a');
    add('a');
    expect(queue.tasks, hasLength(1));
  });

  test('batal lalu ulangi', () async {
    add('a');
    final task = queue.tasks.single;

    await queue.cancel(task);
    await pumpEventQueue();
    expect(task.status, DownloadStatus.cancelled);

    queue.retry(task);
    expect(task.status, DownloadStatus.downloading);
    expect(downloader.handles, hasLength(2));
  });

  test('ulangi sebelum proses lama berhenti tetap dijalankan lagi', () async {
    add('a');
    final task = queue.tasks.single;

    final cancelling = queue.cancel(task);
    queue.retry(task);
    await cancelling;
    await pumpEventQueue();

    expect(task.status, DownloadStatus.downloading);
    expect(downloader.handles, hasLength(2));
  });

  test('batal tugas yang masih antre tidak memulainya', () async {
    for (final url in ['a', 'b', 'c']) {
      add(url);
    }
    await queue.cancel(queue.tasks.last);
    downloader.handles.first.completer.complete('a.mp4');
    await pumpEventQueue();

    expect(downloader.handles, hasLength(2));
  });

  test('progress, stream kedua, penggabungan, dan gagal', () async {
    add('a');
    final task = queue.tasks.single;
    final handle = downloader.handles.single;

    handle.emit(const ProgressEvent(percent: 1));
    handle.emit(const ProgressEvent(percent: 0.1, speed: 5));
    expect(task.stream, 2);
    expect(task.speed, 5);

    handle.emit(const ProcessingEvent());
    expect(task.status, DownloadStatus.merging);

    handle.completer.completeError(YtDlpException('Disk penuh.', 'x'));
    await pumpEventQueue();
    expect(task.status, DownloadStatus.failed);
    expect(task.errorMessage, 'Disk penuh.');
  });

  test('batas bisa diubah saat berjalan', () {
    final downloader = FakeDownloader();
    final queue = QueueController(downloader, maxActive: 1);
    for (final url in ['a', 'b', 'c']) {
      queue.add(
        url: url,
        title: url,
        quality: const Quality.video(),
        outputDir: 'o',
      );
    }
    expect(downloader.handles, hasLength(1));
    queue.maxActive = 3;
    expect(downloader.handles, hasLength(3));
    queue.maxActive = 1;
    expect(queue.tasks.where((t) => t.isActive), hasLength(3));
  });

  test('hapus dan bersihkan hanya yang sudah berhenti', () async {
    final downloader = FakeDownloader();
    final queue = QueueController(downloader, maxActive: 1);
    for (final url in ['a', 'b']) {
      queue.add(
        url: url,
        title: url,
        quality: const Quality.video(),
        outputDir: 'o',
      );
    }
    queue.remove(queue.tasks.first);
    queue.remove(queue.tasks.last);
    expect(queue.tasks, hasLength(2));
    await queue.cancel(queue.tasks.last);
    queue.clearFinished();
    expect(queue.tasks.map((t) => t.url), ['a']);
  });

  test('jeda, simpan, lalu lanjutkan', () async {
    final downloader = FakeDownloader();
    final queue = QueueController(downloader, maxActive: 1);
    for (final url in ['a', 'b']) {
      queue.add(
        url: url,
        title: url,
        quality: const Quality.video(),
        outputDir: 'o',
      );
    }
    final first = queue.tasks.first;
    await queue.pause(first);
    await Future<void>.delayed(Duration.zero);
    expect(first.status, DownloadStatus.paused);
    // Yang antre menggantikan tempatnya.
    expect(downloader.handles.map((h) => h.task.url), ['a', 'b']);
    final restored = DownloadTask.fromJson(first.toJson(), id: 9)!;
    expect(restored.status, DownloadStatus.paused);
    queue.retry(first);
    expect(first.status, DownloadStatus.queued);
  });
}
