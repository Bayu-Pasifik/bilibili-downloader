import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../controllers/analyze_controller.dart';
import '../controllers/history_controller.dart';
import '../controllers/queue_controller.dart';
import '../controllers/settings_controller.dart';
import '../controllers/watch_controller.dart';
import '../models/download_task.dart';
import '../models/history_entry.dart';
import '../models/video_info.dart';
import '../services/app_updater.dart';
import '../services/disk_space.dart';
import '../services/folder_name.dart';
import '../services/open_path.dart';
import '../services/power.dart';
import '../services/queue_store.dart';
import '../services/text_drop.dart';
import '../services/tray.dart';
import '../services/url_validator.dart';
import '../services/ytdlp_service.dart';
import '../widgets/dependency_banner.dart';
import '../widgets/error_detail.dart';
import '../widgets/format.dart';
import '../widgets/power_off_dialog.dart';
import '../widgets/queue_tile.dart';
import '../widgets/url_bar.dart';
import '../widgets/video_card.dart';
import 'history_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';
import 'watch_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.analyzer,
    required this.downloader,
    required this.settings,
    required this.history,
    required this.watch,
    this.searcher,
    this.queueStore,
    this.notify,
    this.open = openPath,
    this.shutDown = powerOff,
    this.restoredTasks = const [],
  });

  final Analyzer analyzer;
  final Downloader downloader;
  final SettingsController settings;
  final HistoryController history;
  final WatchController watch;

  /// Null menyembunyikan tombol cari.
  final Searcher? searcher;
  final QueueStore? queueStore;
  final void Function(String title, String body)? notify;
  final void Function(String path) open;

  /// Mematikan PC.
  final Future<void> Function() shutDown;
  final List<DownloadTask> restoredTasks;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final _analyze = AnalyzeController(widget.analyzer);

  late final _queue = QueueController(
    widget.downloader,
    maxActive: widget.settings.settings.maxActive,
    store: widget.queueStore,
    restored: widget.restoredTasks,
    onDone: (task) {
      widget.notify?.call('Download selesai', task.title);
      widget.history.add(
        HistoryEntry(
          title: task.title,
          filePath: task.filePath!,
          quality: task.quality.label,
          // Potongan tidak dihitung sebagai "sudah diunduh".
          url: task.section == null ? task.url : null,
          finishedAt: DateTime.now(),
        ),
      );
      _afterTask();
    },
    onFailed: (task) {
      widget.notify?.call(
        'Download gagal',
        '${task.title}: ${task.errorMessage}',
      );
      _afterTask();
    },
  );
  late final AppLifecycleListener _lifecycle;
  final _updater = AppUpdater();

  Future<void> _installUpdate(Future<void> Function() install) async {
    if (_queue.tasks.any((t) => t.isActive)) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Perbarui sekarang?'),
          content: const Text(
            'Download yang berjalan dihentikan, lalu diulang setelah '
            'aplikasi terbuka lagi.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Nanti'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Perbarui'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    // Installer dulu: bila gagal dijalankan, antrean tidak ikut terhenti.
    await install();
    await _queue.shutdown();
    exit(0);
  }

  @override
  void initState() {
    super.initState();
    _queue.tasks;
    widget.settings.addListener(_applySettings);
    _queue.addListener(_showProgress);
    setMinimizeToTray(widget.settings.settings.minimizeToTray);
    // Menutup jendela tidak boleh meninggalkan yt-dlp dan ffmpeg hidup.
    _checkClipboard();
    // Link yang diseret dari browser langsung dianalisis.
    listenForDrops(_analyze.analyze);
    _lifecycle = AppLifecycleListener(
      onResume: _checkClipboard,
      onExitRequested: () async {
        await _queue.shutdown();
        return AppExitResponse.exit;
      },
    );
  }

  /// Link di clipboard yang sedang ditawarkan, dan yang terakhir ditangani.
  String? _offered;
  String? _handled;

  Future<void> _checkClipboard() async {
    if (!widget.settings.settings.watchClipboard) return;
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final links = normalizeBilibiliLinks(data?.text ?? '').join('\n');
    if (!mounted) return;
    setState(
      () => _offered = links.isEmpty || links == _handled ? null : links,
    );
  }

  void _takeOffer({required bool analyze}) {
    final links = _offered!;
    setState(() {
      _handled = links;
      _offered = null;
    });
    if (analyze) _analyze.analyze(links);
  }

  /// Hanya berlaku selama aplikasi terbuka, agar PC tidak mati tanpa diminta.
  bool _powerOffWhenDone = false;

  Future<void> _afterTask() async {
    if (!_powerOffWhenDone || _queue.hasPending || !mounted) return;
    widget.notify?.call('Download selesai', 'PC akan dimatikan.');
    final go = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PowerOffDialog(),
    );
    if (!mounted) return;
    setState(() => _powerOffWhenDone = false);
    // Download baru selama hitung mundur membatalkan.
    if (go != true || _queue.hasPending) return;
    await _queue.shutdown();
    await widget.shutDown();
  }

  Future<void> _schedule() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      helpText: 'Mulai download pukul',
    );
    if (picked == null) return;
    final now = DateTime.now();
    var time = DateTime(
      now.year,
      now.month,
      now.day,
      picked.hour,
      picked.minute,
    );
    // Jam yang sudah lewat berarti besok.
    if (!time.isAfter(now)) time = time.add(const Duration(days: 1));
    _queue.schedule(time);
  }

  int _percent = -1;

  void _showProgress() {
    final progress = _queue.progress;
    // Hanya dikirim bila angka bulatnya berubah.
    final percent = progress == null ? -1 : (progress * 100).floor();
    if (percent == _percent) return;
    _percent = percent;
    setTaskbarProgress(progress);
  }

  void _applySettings() {
    final settings = widget.settings.settings;
    _queue.maxActive = settings.maxActive;
    setMinimizeToTray(settings.minimizeToTray);
  }

  Future<void> _openHistory() async {
    final url = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            HistoryScreen(controller: widget.history, open: widget.open),
      ),
    );
    if (url != null) await _analyze.analyze(url);
  }

  Future<void> _openSearch(Searcher searcher) async {
    final url = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => SearchScreen(searcher: searcher)),
    );
    if (url != null) await _analyze.analyze(url);
  }

  Future<void> _openWatch() async {
    final found = await Navigator.push<NewVideos>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            WatchScreen(controller: widget.watch, analyzer: widget.analyzer),
      ),
    );
    if (found != null) _analyze.show(found.url, found.info);
  }

  /// Video hasil analisis yang filenya sudah ada menurut riwayat.
  int _downloadedCount(VideoInfo info) {
    final known = {
      for (final entry in widget.history.entries)
        if (entry.url case final url? when File(entry.filePath).existsSync())
          videoKey(url),
    };
    return info.parts.where((p) => known.contains(videoKey(p.url))).length;
  }

  Future<void> _download(
    VideoInfo info,
    List<VideoPart> parts,
    Quality quality,
    Extras extras,
    String? section,
  ) async {
    final settings = widget.settings.settings;
    // Gabungan beberapa link bukan satu koleksi.
    final outputDir = settings.collectionFolder && info.separate && !info.batch
        ? p.join(settings.outputDir, folderName(info.title))
        : settings.outputDir;
    final needed = info.separate
        ? null
        : info.estimateBytes(
            parts,
            audioOnly: quality.audioOnly,
            maxHeight: quality.maxHeight,
            codec: settings.codec.sort,
          );
    if (!await _enoughSpace(outputDir, needed ?? 0)) return;
    await widget.watch.markKnown(_analyze.link, parts);
    for (final part in parts) {
      _queue.add(
        url: part.url,
        // Koleksi didahulukan: satu video barunya bukan berjudul koleksi.
        title: info.separate
            ? part.title
            : info.parts.length == 1
            ? info.title
            : '${info.title} - ${part.title}',
        quality: quality,
        extras: extras,
        section: section,
        // Entri tanpa ?p= belum dipecah per part.
        allParts:
            info.separate &&
            !(Uri.tryParse(part.url)?.queryParameters.containsKey('p') ??
                false),
        outputDir: outputDir,
      );
    }
  }

  Future<bool> _enoughSpace(String folder, int needed) async {
    final free = await freeSpace(folder);
    if (free == null || free >= needed + spaceMargin) return true;
    if (!mounted) return false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ruang disk hampir habis'),
        content: Text(
          'Sisa ${formatSize(free)} di folder tujuan'
          '${needed > 0 ? ', perkiraan unduhan ${formatSize(needed)}' : ''}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Tetap unduh'),
          ),
        ],
      ),
    );
    return ok == true;
  }

  @override
  void dispose() {
    listenForDrops(null);
    widget.settings.removeListener(_applySettings);
    _lifecycle.dispose();
    _queue.dispose();
    _analyze.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bilibili Downloader'),
        actions: [
          if (widget.searcher case final searcher?)
            IconButton(
              tooltip: 'Cari video',
              icon: const Icon(Icons.search),
              onPressed: () => _openSearch(searcher),
            ),
          IconButton(
            tooltip: 'Pantauan',
            icon: const Icon(Icons.visibility),
            onPressed: _openWatch,
          ),
          IconButton(
            tooltip: 'Riwayat',
            icon: const Icon(Icons.history),
            onPressed: _openHistory,
          ),
          IconButton(
            tooltip: 'Pengaturan',
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => SettingsScreen(
                  controller: widget.settings,
                  updater: _updater,
                  onInstall: _installUpdate,
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          _analyze,
          _queue,
          widget.settings,
          widget.history,
          widget.watch,
        ]),
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.settings.missing case final missing
                when missing.isNotEmpty)
              DependencyBanner(
                missing: missing,
                onRecheck: widget.settings.recheck,
              ),
            UrlBar(loading: _analyze.loading, onSubmit: _analyze.analyze),
            if (_offered case final offered?)
              Card(
                child: ListTile(
                  title: const Text('Link Bilibili ada di clipboard'),
                  subtitle: Text(
                    offered,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: () => _takeOffer(analyze: false),
                        child: const Text('Abaikan'),
                      ),
                      FilledButton(
                        onPressed: _analyze.loading
                            ? null
                            : () => _takeOffer(analyze: true),
                        child: const Text('Analisis link'),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            ..._result(context),
            if (_queue.tasks.isNotEmpty) ..._queueList(context),
          ],
        ),
      ),
    );
  }

  List<Widget> _queueList(BuildContext context) => [
    const SizedBox(height: 16),
    Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('Antrean', style: Theme.of(context).textTheme.titleMedium),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (_queue.hasPending) ...[
              FilterChip(
                label: const Text('Matikan PC setelah selesai'),
                selected: _powerOffWhenDone,
                onSelected: (value) =>
                    setState(() => _powerOffWhenDone = value),
              ),
              if (_queue.startAt case final time?)
                TextButton(
                  onPressed: () => _queue.schedule(null),
                  child: Text(
                    'Terjadwal ${TimeOfDay.fromDateTime(time).format(context)}'
                    ', mulai sekarang',
                  ),
                )
              else
                TextButton(
                  onPressed: _schedule,
                  child: const Text('Jadwalkan'),
                ),
            ],
            if (_queue.canPauseAll)
              TextButton(
                onPressed: _queue.pauseAll,
                child: const Text('Jeda semua'),
              ),
            if (_queue.canResumeAll)
              TextButton(
                onPressed: _queue.resumeAll,
                child: const Text('Lanjutkan semua'),
              ),
            if (_queue.canPauseAll || _queue.canResumeAll)
              TextButton(
                onPressed: _queue.cancelAll,
                child: const Text('Batalkan semua'),
              ),
            if (_queue.canRetryFailed)
              TextButton(
                onPressed: _queue.retryFailed,
                child: const Text('Ulangi yang gagal'),
              ),
            if (_queue.hasFinished)
              TextButton(
                onPressed: _queue.clearFinished,
                child: const Text('Bersihkan yang selesai'),
              ),
          ],
        ),
      ],
    ),
    const SizedBox(height: 8),
    for (final task in _queue.tasks)
      QueueTile(
        key: ValueKey(task.id),
        task: task,
        onCancel: () => _queue.cancel(task),
        onPause: () => _queue.pause(task),
        onRetry: () => _queue.retry(task),
        onOpenFolder: () => widget.open(task.outputDir),
        onOpenFile: () => widget.open(task.filePath!),
        onRemove: () => _queue.remove(task),
        onMoveUp: _queue.canMove(task, -1) ? () => _queue.move(task, -1) : null,
        onMoveDown: _queue.canMove(task, 1) ? () => _queue.move(task, 1) : null,
      ),
  ];

  List<Widget> _result(BuildContext context) {
    if (_analyze.loading) return const [LinearProgressIndicator()];
    if (_analyze.error case final error?) {
      final detail = _analyze.errorDetail;
      return [
        Text(
          error,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
        const SizedBox(height: 8),
        Row(
          spacing: 8,
          children: [
            OutlinedButton(
              onPressed: _analyze.retry,
              child: const Text('Coba lagi'),
            ),
            if (detail.isNotEmpty)
              TextButton(
                onPressed: () => showErrorDetail(context, detail),
                child: const Text('Detail'),
              ),
          ],
        ),
      ];
    }
    if (_analyze.info case final info?) {
      return [
        if (_analyze.notice case final notice?)
          Text(
            notice,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        VideoCard(
          key: ValueKey(info),
          info: info,
          downloaded: _downloadedCount(info),
          onWatch:
              info.separate &&
                  !info.batch &&
                  widget.watch.find(_analyze.link) == null
              ? () => widget.watch.add(_analyze.link, info)
              : null,
          codec: widget.settings.settings.codec.sort,
          onDownload: _download,
          defaultHeight: widget.settings.settings.maxHeight,
        ),
      ];
    }
    return const [Center(child: Text('Tempel link Bilibili untuk mulai.'))];
  }
}
