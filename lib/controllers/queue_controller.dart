import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/download_task.dart';
import '../services/progress_parser.dart';
import '../services/ytdlp_service.dart';

class QueueController extends ChangeNotifier {
  QueueController(this._downloader, {this.maxActive = 2, this.onDone});

  final Downloader _downloader;
  final int maxActive;
  final void Function(DownloadTask task)? onDone;

  final List<DownloadTask> tasks = [];
  final Map<int, DownloadHandle> _handles = {};
  int _nextId = 1;

  void add({
    required String url,
    required String title,
    required Quality quality,
    required String outputDir,
    Extras extras = noExtras,
  }) {
    // Dua proses yang menulis file yang sama akan saling merusak.
    final duplicate = tasks.any(
      (t) =>
          t.url == url &&
          t.quality == quality &&
          t.outputDir == outputDir &&
          t.extras == extras &&
          (t.status == DownloadStatus.queued || t.isActive),
    );
    if (duplicate) return;
    tasks.add(
      DownloadTask(
        id: _nextId++,
        url: url,
        title: title,
        quality: quality,
        outputDir: outputDir,
        extras: extras,
      ),
    );
    _pump();
    notifyListeners();
  }

  Future<void> cancel(DownloadTask task) async {
    if (task.status != DownloadStatus.queued && !task.isActive) return;
    task.status = DownloadStatus.cancelled;
    notifyListeners();
    await _handles[task.id]?.cancel();
  }

  Future<void> cancelAll() => Future.wait([for (final t in tasks) cancel(t)]);

  void retry(DownloadTask task) {
    if (task.status != DownloadStatus.failed &&
        task.status != DownloadStatus.cancelled) {
      return;
    }
    task
      ..status = DownloadStatus.queued
      ..percent = null
      ..speed = null
      ..eta = null
      ..stream = 1
      ..errorMessage = null
      ..errorDetail = null;
    _pump();
    notifyListeners();
  }

  void _pump() {
    for (final task in tasks) {
      if (_handles.length >= maxActive) return;
      if (task.status != DownloadStatus.queued) continue;
      // Proses lama dari tugas ini belum selesai berhenti.
      if (_handles.containsKey(task.id)) continue;
      unawaited(_run(task));
    }
  }

  Future<void> _run(DownloadTask task) async {
    task.status = DownloadStatus.downloading;
    try {
      final handle = _downloader.start(task, (event) => _apply(task, event));
      _handles[task.id] = handle;
      final path = await handle.result;
      if (task.isActive) {
        task
          ..status = DownloadStatus.done
          ..percent = 1
          ..filePath = path;
        onDone?.call(task);
      }
    } on Object catch (e) {
      // Tugas yang dibatalkan atau diulang tidak ditandai gagal.
      if (task.isActive) {
        task
          ..status = DownloadStatus.failed
          ..errorMessage = e is YtDlpException ? e.message : 'Download gagal.'
          ..errorDetail = e is YtDlpException ? e.detail : '$e';
      }
    }
    _handles.remove(task.id);
    _pump();
    notifyListeners();
  }

  void _apply(DownloadTask task, OutputEvent event) {
    if (!task.isActive) return;
    switch (event) {
      case ProgressEvent(:final percent, :final speed, :final eta):
        // Persentase turun setelah penuh berarti stream audio dimulai.
        if (percent != null &&
            (task.percent ?? 0) >= 0.999 &&
            percent < 0.999) {
          task.stream = 2;
        }
        task
          ..status = DownloadStatus.downloading
          ..percent = percent
          ..speed = speed
          ..eta = eta;
      case ProcessingEvent():
        task.status = DownloadStatus.merging;
      case FileEvent():
        return;
    }
    notifyListeners();
  }
}
