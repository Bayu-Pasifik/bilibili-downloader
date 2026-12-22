// Menjalankan aplikasi asli di Windows terhadap Bilibili. Butuh internet,
// yt-dlp, dan ffmpeg. Data aplikasi ditulis ke folder sementara.
//   flutter test integration_test -d windows
import 'dart:convert';
import 'dart:io';

import 'package:bilibili_downloader/controllers/history_controller.dart';
import 'package:bilibili_downloader/controllers/settings_controller.dart';
import 'package:bilibili_downloader/controllers/watch_controller.dart';
import 'package:bilibili_downloader/main.dart';
import 'package:bilibili_downloader/models/download_task.dart';
import 'package:bilibili_downloader/models/settings.dart';
import 'package:bilibili_downloader/services/disk_space.dart';
import 'package:bilibili_downloader/services/engine.dart';
import 'package:bilibili_downloader/services/notifier.dart';
import 'package:bilibili_downloader/services/queue_store.dart';
import 'package:bilibili_downloader/services/tray.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

const video = 'https://www.bilibili.com/video/BV1TtUdzGEH1';

/// Menunggu pekerjaan sungguhan (proses, jaringan) sampai [finder] muncul.
Future<void> waitFor(
  WidgetTester tester,
  Finder finder, {
  int count = 1,
}) async {
  for (var i = 0; i < 600; i++) {
    await tester.pump(const Duration(milliseconds: 300));
    if (finder.evaluate().length >= count) return;
  }
  fail('Tidak muncul: $finder');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;

  testWidgets('Windows menampilkan notifikasi', (tester) async {
    final notifier = Notifier();
    await notifier.setup();
    var shown = false;
    await notifier.show('Uji', 'Notifikasi', onShow: () => shown = true);
    for (var i = 0; i < 20 && !shown; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(shown, isTrue);
  });

  setUp(() => dir = Directory.systemTemp.createTempSync('bili_app'));
  tearDown(() => dir.deleteSync(recursive: true));

  BiliApp app({
    HistoryController? history,
    WatchController? watch,
    SettingsController? settings,
    QueueStore? queueStore,
    List<DownloadTask> restored = const [],
    void Function(String, String)? notify,
    void Function(String)? open,
  }) {
    settings ??= SettingsController(Settings(outputDir: dir.path));
    final engine = Engine(settings);
    return BiliApp(
      analyzer: engine,
      downloader: engine,
      searcher: engine,
      settings: settings,
      history: history ?? HistoryController(),
      watch: watch,
      queueStore: queueStore,
      restoredTasks: restored,
      notify: notify,
      open: open ?? (_) {},
    );
  }

  testWidgets('dua link ditempel lalu diunduh sekaligus', (tester) async {
    final history = HistoryController();
    await tester.pumpWidget(app(history: history));
    await tester.enterText(
      find.byType(TextField),
      '$video\nhttps://www.bilibili.com/en/video/BV1P24y1a7Lt',
    );
    await tester.tap(find.text('Analisis'));
    await waitFor(tester, find.text('2 link'));

    // Kualitas terendah yang tersedia agar uji tidak lama.
    await tester.tap(find.byType(DropdownButton<Quality>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Audio saja').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Danmaku'));
    await tester.tap(find.text('Download'));
    await waitFor(tester, find.text('Selesai'), count: 2);

    final paths = history.entries.map((e) => e.filePath).toList();
    expect(paths, hasLength(2));
    for (final path in paths) {
      expect(path, endsWith('.mp3'));
      expect(File(path).existsSync(), isTrue);
      final ass = path.replaceFirst(RegExp(r'mp3$'), 'ass');
      expect(File(ass).readAsStringSync(), contains('Dialogue:'));
    }
  });

  testWidgets('entri multi-part mengunduh semua part', (tester) async {
    final store = QueueStore(File('${dir.path}/queue.json'));
    await store.save([
      DownloadTask(
        id: 1,
        url: 'https://www.bilibili.com/video/BV1VJU5ziEed',
        title: 'Multi-part',
        quality: const Quality.audio(),
        outputDir: dir.path,
        allParts: true,
      ),
    ]);
    final history = HistoryController();
    await tester.pumpWidget(
      app(history: history, queueStore: store, restored: await store.load()),
    );
    await waitFor(tester, find.text('Selesai'));
    expect(dir.listSync().where((f) => f.path.endsWith('.mp3')), hasLength(2));
    expect(File(history.entries.single.filePath).existsSync(), isTrue);
  });

  testWidgets('batas download bersamaan diubah dari Pengaturan', (
    tester,
  ) async {
    final restored = [
      for (final (i, id) in ['BV1TtUdzGEH1', 'BV1P24y1a7Lt'].indexed)
        DownloadTask(
          id: i + 1,
          url: 'https://www.bilibili.com/video/$id',
          title: id,
          quality: const Quality.audio(),
          outputDir: dir.path,
        ),
    ];
    final settings = SettingsController(
      Settings(outputDir: dir.path, maxActive: 1),
    );
    await tester.pumpWidget(app(settings: settings, restored: restored));
    await tester.pump();
    expect(find.text('Menunggu giliran'), findsOneWidget);

    // pumpAndSettle tidak dipakai: progress bar bisa beranimasi terus.
    Future<void> settle() => tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byTooltip('Pengaturan'));
    await settle();
    await settle();
    await tester.tap(find.byKey(const ValueKey('maxActive')));
    await settle();
    await tester.tap(find.text('2').last);
    await settle();
    expect(settings.settings.maxActive, 2);
    await tester.tap(find.byType(BackButton));
    await settle();
    await settle();
    expect(find.text('Menunggu giliran'), findsNothing);
    await waitFor(tester, find.text('Selesai'), count: 2);
  });

  testWidgets('link di clipboard Windows ditawarkan', (tester) async {
    final before = await Clipboard.getData(Clipboard.kTextPlain);
    addTearDown(
      () => Clipboard.setData(ClipboardData(text: before?.text ?? '')),
    );
    await Clipboard.setData(const ClipboardData(text: 'lihat $video ya'));
    await tester.pumpWidget(app());
    await waitFor(tester, find.text('Link Bilibili ada di clipboard'));
    await tester.tap(find.text('Analisis link'));
    await waitFor(tester, find.byType(DropdownButton<Quality>));
    expect(find.text('Link Bilibili ada di clipboard'), findsNothing);
  });

  testWidgets('jeda lalu lanjutkan sampai selesai', (tester) async {
    await tester.pumpWidget(
      app(
        restored: [
          DownloadTask(
            id: 1,
            url: video,
            title: 'Jeda',
            quality: const Quality.video(360),
            outputDir: dir.path,
          ),
        ],
      ),
    );
    await waitFor(tester, find.textContaining('%'));
    await tester.tap(find.text('Jeda'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Dijeda'), findsOneWidget);
    final running = await Process.run('tasklist', []);
    expect(running.stdout, isNot(contains('yt-dlp.exe')));

    await tester.tap(find.text('Lanjutkan'));
    await waitFor(tester, find.text('Selesai'));
    expect(dir.listSync().where((f) => f.path.endsWith('.mp4')), hasLength(1));
  });

  testWidgets('jeda semua lalu lanjutkan semua', (tester) async {
    await tester.pumpWidget(
      app(
        restored: [
          for (final (i, id) in ['BV1TtUdzGEH1', 'BV1P24y1a7Lt'].indexed)
            DownloadTask(
              id: i + 1,
              url: 'https://www.bilibili.com/video/$id',
              title: id,
              quality: const Quality.audio(),
              outputDir: dir.path,
            ),
        ],
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Jeda semua'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Dijeda'), findsNWidgets(2));
    final running = await Process.run('tasklist', []);
    expect(running.stdout, isNot(contains('yt-dlp.exe')));

    await tester.tap(find.text('Lanjutkan semua'));
    await waitFor(tester, find.text('Selesai'), count: 2);
  });

  testWidgets('host yang tidak bisa dihubungi dicoba ulang', (tester) async {
    await tester.pumpWidget(
      app(
        restored: [
          DownloadTask(
            id: 1,
            url: 'https://nonexistent.invalid/video',
            title: 'Putus',
            quality: const Quality.audio(),
            outputDir: dir.path,
          ),
        ],
      ),
    );
    await waitFor(tester, find.textContaining('mencoba lagi (1/2)'));
    await waitFor(tester, find.textContaining('mencoba lagi (2/2)'));
    await waitFor(tester, find.textContaining('Gagal: Gagal terhubung'));
  });

  testWidgets('giliran dinaikkan lalu disimpan', (tester) async {
    final store = QueueStore(File('${dir.path}/queue.json'));
    await tester.pumpWidget(
      app(
        queueStore: store,
        settings: SettingsController(
          Settings(outputDir: dir.path, maxActive: 1),
        ),
        restored: [
          for (var i = 1; i <= 3; i++)
            DownloadTask(
              id: i,
              url: '$video?p=1&n=$i',
              title: 'T$i',
              quality: const Quality.audio(),
              outputDir: dir.path,
            ),
        ],
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byTooltip('Naikkan giliran').last);
    await tester.pump(const Duration(seconds: 1));
    expect((await store.load()).map((t) => t.title), ['T1', 'T3', 'T2']);
    await tester.tap(find.text('Batalkan semua'));
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('codec pilihan dipakai pada file hasil', (tester) async {
    for (final (codec, name) in [
      (VideoCodec.h264, 'h264'),
      (VideoCodec.hevc, 'hevc'),
      (VideoCodec.av1, 'av1'),
    ]) {
      final out = Directory('${dir.path}/$name')..createSync();
      final settings = SettingsController(
        Settings(outputDir: out.path, codec: codec),
      );
      await tester.pumpWidget(
        KeyedSubtree(
          key: ValueKey(codec),
          child: app(
            settings: settings,
            restored: [
              DownloadTask(
                id: 1,
                url: video,
                title: name,
                quality: const Quality.video(360),
                outputDir: out.path,
              ),
            ],
          ),
        ),
      );
      await waitFor(tester, find.text('Selesai'));
      final file = out.listSync().singleWhere((f) => f.path.endsWith('.mp4'));
      final probe = await Process.run('ffprobe', [
        '-v', 'error', '-select_streams', 'v', //
        '-show_entries', 'stream=codec_name', '-of', 'csv=p=0', file.path,
      ]);
      expect('${probe.stdout}'.trim(), name);
    }
  });

  testWidgets('perkiraan ukuran mendekati file hasil', (tester) async {
    final history = HistoryController();
    await tester.pumpWidget(app(history: history));
    await tester.enterText(find.byType(TextField), video);
    await tester.tap(find.text('Analisis'));
    await waitFor(tester, find.textContaining('±'));
    await tester.tap(find.byType(DropdownButton<Quality>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('360p').last);
    await tester.pumpAndSettle();
    final shown = tester.widget<Text>(find.textContaining('±')).data!;
    final estimate = double.parse(RegExp(r'[\d.]+').firstMatch(shown)![0]!);
    await tester.tap(find.text('Download'));
    await waitFor(tester, find.text('Selesai'));
    final actual =
        File(history.entries.single.filePath).lengthSync() / (1 << 20);
    expect(actual, closeTo(estimate, estimate * 0.15), reason: shown);
  });

  testWidgets('Windows melaporkan sisa ruang disk', (tester) async {
    final free = await freeSpace('${dir.path}/belum/ada 狗');
    final ps = await Process.run('powershell', [
      '-NoProfile',
      '-Command',
      '(Get-PSDrive ${dir.path[0]}).Free',
    ]);
    expect(free, closeTo(int.parse('${ps.stdout}'.trim()), 200 << 20));
  });

  testWidgets('taskbar menerima progress', (tester) async {
    await tester.pumpWidget(app());
    expect(await setTaskbarProgress(0.6), isTrue);
    expect(await setTaskbarProgress(null), isTrue);
  });

  testWidgets('analisis dan unduhan lewat proxy dari Pengaturan', (
    tester,
  ) async {
    // Proxy CONNECT kecil yang mencatat tujuan yang dilewatkan.
    final hosts = <String>[];
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    server.listen((client) {
      Socket? remote;
      client.listen(
        (data) async {
          if (remote case final socket?) return socket.add(data);
          final line = String.fromCharCodes(data).split('\r\n').first;
          final target = line.split(' ')[1].split(':');
          hosts.add(target[0]);
          final socket = remote = await Socket.connect(
            target[0],
            int.parse(target[1]),
          );
          socket.listen(
            client.add,
            onDone: client.destroy,
            onError: (_) => client.destroy(),
          );
          client.add('HTTP/1.1 200 OK\r\n\r\n'.codeUnits);
        },
        onDone: () => remote?.destroy(),
        onError: (_) => remote?.destroy(),
      );
    });

    final settings = SettingsController(Settings(outputDir: dir.path));
    final history = HistoryController();
    await tester.pumpWidget(app(settings: settings, history: history));
    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Proxy'), 200);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Atur'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      'http://127.0.0.1:${server.port}',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), video);
    await tester.tap(find.text('Analisis'));
    await waitFor(tester, find.byType(DropdownButton<Quality>));
    expect(hosts, contains('www.bilibili.com'));
    final analyzed = hosts.length;
    await tester.tap(find.byType(DropdownButton<Quality>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('360p').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Download'));
    await waitFor(tester, find.text('Selesai'));
    expect(hosts.length, greaterThan(analyzed));
  });

  testWidgets('judul dan cover ditanam ke semua format', (tester) async {
    for (final (name, ext, mkv, m4a, quality) in [
      ('mp4', 'mp4', false, false, const Quality.video(360)),
      ('mkv', 'mkv', true, false, const Quality.video(360)),
      ('mp3', 'mp3', false, false, const Quality.audio()),
      ('m4a', 'm4a', false, true, const Quality.audio()),
    ]) {
      final out = Directory('${dir.path}/$name')..createSync();
      await tester.pumpWidget(
        KeyedSubtree(
          key: ValueKey(name),
          child: app(
            settings: SettingsController(
              Settings(outputDir: out.path, embed: true, mkv: mkv, m4a: m4a),
            ),
            restored: [
              DownloadTask(
                id: 1,
                url: video,
                title: name,
                quality: quality,
                outputDir: out.path,
                extras: (subtitles: false, danmaku: true),
              ),
            ],
          ),
        ),
      );
      await waitFor(tester, find.text('Selesai'));
      final file = out.listSync().singleWhere((f) => f.path.endsWith('.$ext'));
      final probe = await Process.run('ffprobe', [
        '-v', 'error', '-show_entries', //
        'format_tags=title:stream=codec_name:stream_tags=mimetype',
        '-of', 'json', file.path,
      ], stdoutEncoding: utf8);
      final text = '${probe.stdout}';
      expect(text.toLowerCase(), contains('"title"'), reason: '$name $text');
      expect(text, matches(RegExp('mjpeg|png|image/')), reason: '$name $text');
    }
  });

  testWidgets('hanya rentang waktu yang diminta diunduh', (tester) async {
    final history = HistoryController();
    await tester.pumpWidget(app(history: history));
    await tester.enterText(find.byType(TextField), video);
    await tester.tap(find.text('Analisis'));
    await waitFor(tester, find.byType(DropdownButton<Quality>));
    await tester.tap(find.byType(DropdownButton<Quality>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('360p').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Potong'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('Mulai')), '0:10');
    await tester.enterText(find.byKey(const ValueKey('Selesai')), '0:25');
    await tester.tap(find.text('Download'));
    // "Selesai" juga label isian waktu, jadi ditunggu tombolnya.
    await waitFor(tester, find.text('Buka folder'));
    final path = history.entries.single.filePath;
    expect(path, endsWith('[clip 10-25].mp4'));
    expect(dir.listSync(), hasLength(1), reason: 'file utuh harus dibuang');
    final probe = await Process.run('ffprobe', [
      '-v', 'error', '-show_entries', 'format=duration', //
      '-of', 'csv=p=0', path,
    ]);
    expect(double.parse('${probe.stdout}'.trim()), closeTo(15, 1));
  });

  testWidgets('koleksi asli dipantau, disimpan, dan video barunya dicek', (
    tester,
  ) async {
    const season =
        'https://space.bilibili.com/470842117/lists/8284753?type=season';
    final file = File('${dir.path}/watch.json');
    final watch = WatchController(file: file);
    await tester.pumpWidget(app(watch: watch));
    await tester.enterText(find.byType(TextField), season);
    await tester.tap(find.text('Analisis'));
    await waitFor(tester, find.text('Pantau'));
    await tester.tap(find.text('Pantau'));
    await tester.pumpAndSettle();

    final saved = (await WatchController.load(file)).items.single;
    expect(saved.url, season);
    expect(saved.known.length, greaterThan(1));
    // Satu video dilupakan agar terhitung baru.
    watch.items.single.known.remove(watch.items.single.known.first);

    await tester.tap(find.byTooltip('Pantauan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cek video baru'));
    await waitFor(tester, find.text('Download'));
    expect(
      find.text('Video multi-part diunduh semua part-nya.'),
      findsOneWidget,
    );
  });

  testWidgets('pencarian memberi hasil atau pesan yang jelas', (tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.byTooltip('Cari video'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'flutter');
    await tester.tap(find.text('Cari'));
    await tester.pump();
    for (var i = 0; i < 400; i++) {
      await tester.pump(const Duration(milliseconds: 300));
      if (find.byType(LinearProgressIndicator).evaluate().isEmpty) break;
    }
    final found = find.byType(ListTile).evaluate().length;
    // Bilibili kadang menolak (412); keduanya perilaku yang sah.
    debugPrint('PENCARIAN: $found hasil');
    if (found == 0) {
      expect(find.textContaining('Cari di browser'), findsWidgets);
      expect(find.text('Detail'), findsOneWidget);
    }
  });

  testWidgets('antrean tersimpan dipulihkan dan diunduh', (tester) async {
    final store = QueueStore(File('${dir.path}/queue.json'));
    await store.save([
      DownloadTask(
        id: 1,
        url: video,
        title: 'Pulihan',
        quality: const Quality.video(360),
        outputDir: dir.path,
      ),
    ]);
    final history = HistoryController();
    final notices = <String>[];
    final opened = <String>[];
    await tester.pumpWidget(
      app(
        history: history,
        queueStore: store,
        restored: await store.load(),
        notify: (title, _) => notices.add(title),
        open: opened.add,
      ),
    );
    await waitFor(tester, find.text('Selesai'));
    expect(File(history.entries.single.filePath).existsSync(), isTrue);
    expect(await store.load(), isEmpty);
    expect(notices, ['Download selesai']);
    expect(find.text('Bersihkan yang selesai'), findsOneWidget);

    await tester.tap(find.text('Buka'));
    await tester.tap(find.byTooltip('Riwayat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka').last);
    expect(opened, List.filled(2, history.entries.single.filePath));
    expect((await store.load()), isEmpty);
    expect(history.entries.single.url, video);

    // Unduh lagi menganalisis link dan menandai yang sudah ada.
    await tester.tap(find.byTooltip('Unduh lagi'));
    await waitFor(tester, find.text('Sudah pernah diunduh.'));
    await tester.tap(find.byTooltip('Riwayat'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bersihkan yang selesai'));
    await tester.pumpAndSettle();
    expect(find.text('Antrean'), findsNothing);
    // Membersihkan antrean tidak menghapus file.
    expect(File(history.entries.single.filePath).existsSync(), isTrue);
  });
}
