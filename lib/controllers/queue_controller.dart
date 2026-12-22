import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/download_task.dart';
import '../services/progress_parser.dart';
import '../services/queue_store.dart';
import '../services/ytdlp_service.dart';

class QueueController extends ChangeNotifier {
  QueueController(
    this._downloader, {
    this._maxActive = 2,
    this.onDone,
    this.onFailed,
    this.store,
    List<DownloadTask> restored = const [],
  }) {
    tasks.addAll(restored);
    for (final task in restored) {
      if (task.id >= _nextId) _nextId = task.id + 1;
    }
    _pump();
  }

  final QueueStore? store;
  bool _closing = false;
  String _saved = '';

  final Downloader _downloader;
  int _maxActive;
  int get maxActive => _maxActive;

  /// Menurunkan batas tidak menghentikan yang sedang berjalan.
  set maxActive(int value) {
    if (value == _maxActive) return;
    _maxActive = value;
    _pump();
    notifyListeners();
  }

  final void Function(DownloadTask task)? onDone;
  final void Function(DownloadTask task)? onFailed;

  final List<DownloadTask> tasks = [];
  final Map<int, DownloadHandle> _handles = {};
  int _nextId = 1;

  void add({
    required String url,
    required String title,
    required Quality quality,
    required String outputDir,
    Extras extras = noExtras,
    bool allParts = false,
  }) {
    // Dua proses yang menulis file yang sama akan saling merusak.
    final duplicate = tasks.any(
      (t) =>
          t.url == url &&
          t.quality == quality &&
          t.outputDir == outputDir &&
          t.extras == extras &&
          (t.status == DownloadStatus.queued ||
              t.status == DownloadStatus.paused ||
              t.isActive),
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
        allParts: allParts,
      ),
    );
    _pump();
    notifyListeners();
  }

  /// Proses dihentikan; file parsial dipakai lagi saat dilanjutkan.
  Future<void> pause(DownloadTask task) async {
    if (task.status != DownloadStatus.queued && !task.isActive) return;
    task.status = DownloadStatus.paused;
    notifyListeners();
    await _handles[task.id]?.cancel();
  }

  Future<void> cancel(DownloadTask task) async {
    if (task.status != DownloadStatus.queued &&
        task.status != DownloadStatus.paused &&
        !task.isActive) {
      return;
    }
    task.status = DownloadStatus.cancelled;
    notifyListeners();
    await _handles[task.id]?.cancel();
  }

  Future<void> cancelAll() => Future.wait([for (final t in tasks) cancel(t)]);

  bool get canPauseAll => tasks.any(_pausable);
  bool get canResumeAll => tasks.any((t) => t.status == DownloadStatus.paused);
  bool get canRetryFailed =>
      tasks.any((t) => t.status == DownloadStatus.failed);

  static bool _pausable(DownloadTask t) =>
      t.status == DownloadStatus.queued || t.isActive;

  Future<void> pauseAll() => Future.wait([
    for (final t in tasks)
      if (_pausable(t)) pause(t),
  ]);

  void resumeAll() => _retryWhere(DownloadStatus.paused);

  void retryFailed() => _retryWhere(DownloadStatus.failed);

  void _retryWhere(DownloadStatus status) {
    for (final t in [...tasks]) {
      if (t.status == status) retry(t);
    }
  }

  /// Menghentikan semua proses saat aplikasi ditutup, tanpa menandai tugas
  /// sebagai dibatalkan di penyimpanan.
  Future<void> shutdown() async {
    await _persist();
    _closing = true;
    await cancelAll();
  }

  Future<void> _persist() async {
    if (_closing || store == null) return;
    final unfinished = [
      for (final t in tasks)
        if (t.status == DownloadStatus.queued ||
            t.status == DownloadStatus.failed ||
            t.status == DownloadStatus.paused ||
            t.isActive)
          t,
    ];
    // Progress memicu notify terus-menerus; tulis hanya bila daftar berubah.
    final signature = [
      for (final t in unfinished)
        '${t.id}${t.status == DownloadStatus.failed}'
            '${t.status == DownloadStatus.paused}',
    ].join(',');
    if (signature == _saved) return;
    _saved = signature;
    await store!.save(unfinished);
  }

  @override
  void notifyListeners() {
    unawaited(_persist());
    super.notifyListeners();
  }

  /// Hanya yang sudah tidak berjalan yang bisa dibuang dari daftar.
  void remove(DownloadTask task) {
    if (task.status == DownloadStatus.queued || task.isActive) return;
    tasks.remove(task);
    notifyListeners();
  }

  bool get hasFinished => tasks.any(_finished);

  /// Yang gagal dibiarkan agar bisa diulang.
  void clearFinished() {
    tasks.removeWhere(_finished);
    notifyListeners();
  }

  static bool _finished(DownloadTask task) =>
      task.status == DownloadStatus.done ||
      task.status == DownloadStatus.cancelled;

  void retry(DownloadTask task) {
    if (task.status != DownloadStatus.failed &&
        task.status != DownloadStatus.paused &&
        task.status != DownloadStatus.cancelled) {
      return;
    }
    task
      ..status = DownloadStatus.queued
      ..percent = null
      ..speed = null
      ..eta = null
      ..stream = 1
      ..part = null
      ..partCount = null
      ..errorMessage = null
      ..errorDetail = null;
    _pump();
    notifyListeners();
  }

  void _pump() {
    if (_closing) return;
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
        onFailed?.call(task);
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
        final part = task.allParts ? event.part : null;
        if (part != null && part != task.part) {
          task
            ..part = part
            ..partCount = event.partCount
            ..percent = null
            ..stream = 1;
        }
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
