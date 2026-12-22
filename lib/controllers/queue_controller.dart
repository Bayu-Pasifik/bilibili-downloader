import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/download_task.dart';
import '../services/error_mapper.dart';
import '../services/progress_parser.dart';
import '../services/queue_store.dart';
import '../services/ytdlp_service.dart';

class QueueController extends ChangeNotifier {
  QueueController(
    this._downloader, {
    this._maxActive = 2,
    this.onDone,
    this.retryDelay = const Duration(seconds: 10),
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

  static const maxAttempts = 2;

  /// Jeda sebelum percobaan ulang pertama; yang kedua dua kalinya.
  final Duration retryDelay;
  final Map<int, Timer> _timers = {};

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
    String? section,
  }) {
    // Dua proses yang menulis file yang sama akan saling merusak.
    final duplicate = tasks.any(
      (t) =>
          t.url == url &&
          t.quality == quality &&
          t.outputDir == outputDir &&
          t.extras == extras &&
          t.section == section &&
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
        section: section,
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

  /// Kemajuan 0..1 seluruh antrean, atau null bila tidak ada yang berjalan.
  double? get progress {
    if (!tasks.any((t) => t.isActive)) return null;
    var total = 0.0;
    var count = 0;
    for (final task in tasks) {
      final part = switch (task.status) {
        DownloadStatus.done => 1.0,
        DownloadStatus.queued => 0.0,
        DownloadStatus.downloading ||
        DownloadStatus.merging => task.percent ?? 0.0,
        _ => null,
      };
      if (part == null) continue;
      total += part;
      count++;
    }
    return total / count;
  }

  /// Tetangga sesama antre ke arah [step] (-1 atau 1), atau -1.
  int _neighbor(DownloadTask task, int step) {
    for (
      var i = tasks.indexOf(task) + step;
      i >= 0 && i < tasks.length;
      i += step
    ) {
      if (tasks[i].status == DownloadStatus.queued) return i;
    }
    return -1;
  }

  bool canMove(DownloadTask task, int step) =>
      task.status == DownloadStatus.queued && _neighbor(task, step) >= 0;

  /// Menukar giliran dengan tugas antre sebelum atau sesudahnya.
  void move(DownloadTask task, int step) {
    if (!canMove(task, step)) return;
    final from = tasks.indexOf(task);
    final to = _neighbor(task, step);
    tasks[from] = tasks[to];
    tasks[to] = task;
    notifyListeners();
  }

  /// Antrean ditahan sampai waktu ini; null berarti tidak dijadwalkan.
  DateTime? get startAt => _startAt;
  DateTime? _startAt;
  Timer? _startTimer;

  bool get hasPending =>
      tasks.any((t) => t.status == DownloadStatus.queued || t.isActive);

  /// Yang sedang berjalan dihentikan dan ikut menunggu; null membatalkan
  /// jadwal. Jadwal tidak disimpan setelah aplikasi ditutup.
  void schedule(DateTime? time) {
    _startTimer?.cancel();
    _startAt = time;
    if (time != null) {
      for (final task in tasks) {
        if (!task.isActive) continue;
        unawaited(pause(task));
        task
          ..status = DownloadStatus.queued
          ..percent = null
          ..speed = null
          ..eta = null
          ..stream = 1;
      }
    }
    _waitForStart();
    notifyListeners();
  }

  /// Dicek berkala: timer panjang meleset bila PC sempat tidur.
  void _waitForStart() {
    final time = _startAt;
    if (time == null) return _pump();
    final left = time.difference(DateTime.now());
    if (left <= Duration.zero) {
      _startAt = null;
      _pump();
      notifyListeners();
      return;
    }
    const step = Duration(seconds: 20);
    _startTimer = Timer(left < step ? left : step, _waitForStart);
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
      ..attempts = 0
      ..waiting = false
      ..percent = null
      ..speed = null
      ..eta = null
      ..stream = 1
      ..part = null
      ..partCount = null
      ..errorMessage = null
      ..errorDetail = null;
    _timers.remove(task.id)?.cancel();
    _pump();
    notifyListeners();
  }

  void _pump() {
    if (_closing || _startAt != null) return;
    for (final task in tasks) {
      if (_handles.length >= maxActive) return;
      if (task.status != DownloadStatus.queued || task.waiting) continue;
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
        final message = e is YtDlpException ? e.message : 'Download gagal.';
        if (task.attempts < maxAttempts && isTransientError(message)) {
          _retryLater(task);
        } else {
          task
            ..status = DownloadStatus.failed
            ..errorMessage = message
            ..errorDetail = e is YtDlpException ? e.detail : '$e';
          onFailed?.call(task);
        }
      }
    }
    _handles.remove(task.id);
    _pump();
    notifyListeners();
  }

  void _retryLater(DownloadTask task) {
    task
      ..status = DownloadStatus.queued
      ..attempts += 1
      ..waiting = true
      ..percent = null
      ..speed = null
      ..eta = null
      ..stream = 1;
    _timers[task.id] = Timer(retryDelay * task.attempts, () {
      _timers.remove(task.id);
      task.waiting = false;
      _pump();
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _startTimer?.cancel();
    for (final timer in _timers.values) {
      timer.cancel();
    }
    super.dispose();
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
