import 'package:bilibili_downloader/controllers/history_controller.dart';
import 'package:bilibili_downloader/controllers/settings_controller.dart';
import 'package:bilibili_downloader/main.dart';
import 'package:bilibili_downloader/models/settings.dart';
import 'package:bilibili_downloader/models/video_info.dart';
import 'package:bilibili_downloader/services/binary_locator.dart';
import 'package:bilibili_downloader/services/text_drop.dart';
import 'package:bilibili_downloader/services/tray.dart';
import 'package:bilibili_downloader/services/ytdlp_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'fakes.dart';

SettingsController settings({bool installed = true}) => SettingsController(
  const Settings(outputDir: 'out'),
  locator: BinaryLocator(
    appDir: 'app',
    pathVariable: 'bin',
    exists: (_) => installed,
  ),
);

BiliApp app(
  Analyzer analyzer, [
  Downloader? downloader,
  SettingsController? controller,
  Future<void> Function()? shutDown,
]) => BiliApp(
  shutDown: shutDown ?? () async => fail('PC tidak boleh dimatikan'),
  history: HistoryController(),
  analyzer: analyzer,
  downloader: downloader ?? FakeDownloader(),
  settings: controller ?? settings(),
);

Future<void> analyze(WidgetTester tester, String input) async {
  await tester.enterText(find.byType(TextField), input);
  await tester.tap(find.text('Analisis'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('koleksi dipantau dan hanya video barunya ditampilkan', (
    tester,
  ) async {
    VideoInfo collection(List<String> ids) => VideoInfo(
      id: 'c',
      title: 'Seri',
      heights: const [360],
      parts: [
        for (final (i, id) in ids.indexed)
          VideoPart(
            index: i + 1,
            title: 'ep $id',
            url: 'https://www.bilibili.com/video/BV$id',
          ),
      ],
    );
    final analyzer = FakeAnalyzer(collection(['aaaaaaaaaa', 'bbbbbbbbbb']));
    final downloader = FakeDownloader();
    await tester.pumpWidget(app(analyzer, downloader));
    await analyze(tester, 'https://space.bilibili.com/1/lists/2?type=season');
    await tester.tap(find.text('Pantau'));
    await tester.pumpAndSettle();
    expect(find.text('Pantau'), findsNothing);

    Future<void> check() async {
      await tester.tap(find.byTooltip('Pantauan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cek video baru'));
      await tester.pumpAndSettle();
    }

    await check();
    expect(find.textContaining('Belum ada video baru'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    analyzer.info = collection(['aaaaaaaaaa', 'bbbbbbbbbb', 'cccccccccc']);
    await check();
    await tester.tap(find.text('Download'));
    await tester.pump(const Duration(seconds: 1));
    expect(downloader.handles.single.task.title, 'ep cccccccccc');

    await tester.tap(find.byTooltip('Pantauan'));
    // Transisi halaman butuh dua frame; progress bar mencegah settle.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('3 video dikenal'), findsOneWidget);
  });

  testWidgets('PC dimatikan setelah antrean selesai, bisa dibatalkan', (
    tester,
  ) async {
    var off = 0;
    final downloader = FakeDownloader();
    await tester.pumpWidget(
      app(FakeAnalyzer(sampleInfo), downloader, null, () async => off++),
    );
    await analyze(tester, 'BV1TtUdzGEH1');

    Future<void> run({required bool cancel}) async {
      await tester.tap(find.text('Download'));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Matikan PC setelah selesai'));
      await tester.pump();
      downloader.handles.last.completer.complete('file');
      await tester.pump(const Duration(seconds: 1));
      if (cancel) await tester.tap(find.text('Jangan matikan'));
      await tester.pump(const Duration(seconds: 61));
      await tester.pumpAndSettle();
    }

    await run(cancel: true);
    expect(off, 0);
    await run(cancel: false);
    expect(off, 1);
  });

  testWidgets('alamat proxy yang salah ditolak', (tester) async {
    final controller = settings();
    await tester.pumpWidget(app(FakeAnalyzer(), null, controller));
    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Proxy'), 200);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Atur'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'salah');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Contoh:'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'socks5://127.0.0.1:1080');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(controller.settings.proxy, 'socks5://127.0.0.1:1080');
  });

  // Tanpa ini jawaban kanal native tidak pernah tiba di dalam uji.
  setUp(
    () => TestWidgetsFlutterBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(windowChannel, (_) async => null),
  );

  testWidgets('disk hampir penuh ditanyakan dulu', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      windowChannel,
      (call) async => call.method == 'freeSpace' ? 1024 : null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        windowChannel,
        null,
      ),
    );
    final downloader = FakeDownloader();
    await tester.pumpWidget(app(FakeAnalyzer(sampleInfo), downloader));
    await analyze(tester, 'BV1TtUdzGEH1');
    await tester.tap(find.text('Download'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(downloader.handles, isEmpty);
    await tester.tap(find.text('Download'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tetap unduh'));
    // Progress bar antrean beranimasi terus, jadi tidak pakai settle.
    await tester.pump(const Duration(seconds: 1));
    expect(downloader.handles, hasLength(1));
  });

  testWidgets('menampilkan layar awal', (tester) async {
    await tester.pumpWidget(app(FakeAnalyzer()));

    expect(find.text('Bilibili Downloader'), findsOneWidget);
    expect(find.text('Tempel link Bilibili untuk mulai.'), findsOneWidget);
  });

  testWidgets('menampilkan hasil analisis dan kualitas', (tester) async {
    await tester.pumpWidget(app(FakeAnalyzer(sampleInfo)));
    await analyze(tester, 'BV1TtUdzGEH1');

    expect(find.text('Judul contoh'), findsOneWidget);
    expect(find.text('Pengunggah - 12:34'), findsOneWidget);
    expect(find.text('1080p'), findsOneWidget);
  });

  testWidgets('menolak link tidak valid', (tester) async {
    await tester.pumpWidget(app(FakeAnalyzer()));
    await analyze(tester, 'https://youtube.com/x');

    expect(find.textContaining('Masukkan link video'), findsOneWidget);
  });

  testWidgets('menampilkan error analisis', (tester) async {
    await tester.pumpWidget(
      app(FakeAnalyzer(null, YtDlpException('Video dibatasi.'))),
    );
    await analyze(tester, 'BV1TtUdzGEH1');

    expect(find.text('Video dibatasi.'), findsOneWidget);
  });

  testWidgets('download masuk antrean dan bisa dibatalkan', (tester) async {
    final downloader = FakeDownloader();
    await tester.pumpWidget(app(FakeAnalyzer(sampleInfo), downloader));
    await analyze(tester, 'BV1TtUdzGEH1');

    await tester.tap(find.text('Download'));
    await tester.pump();
    expect(find.text('Antrean'), findsOneWidget);
    expect(find.text('Judul contoh (1080p)'), findsOneWidget);
    expect(downloader.handles, hasLength(1));

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Dibatalkan'), findsOneWidget);
    expect(find.text('Ulangi'), findsOneWidget);
  });

  testWidgets('banner muncul bila dependensi hilang', (tester) async {
    await tester.pumpWidget(
      app(FakeAnalyzer(), null, settings(installed: false)),
    );

    expect(find.textContaining('belum terpasang'), findsOneWidget);
    expect(find.textContaining('winget install yt-dlp'), findsOneWidget);
    expect(find.text('Cek ulang'), findsOneWidget);
  });

  testWidgets('error analisis bisa dicoba lagi dan dilihat detailnya', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(FakeAnalyzer(null, YtDlpException('Gagal.', 'log asli'))),
    );
    await analyze(tester, 'BV1TtUdzGEH1');

    expect(find.text('Coba lagi'), findsOneWidget);
    await tester.tap(find.text('Detail'));
    await tester.pumpAndSettle();
    expect(find.text('log asli'), findsOneWidget);
  });

  testWidgets('koleksi masuk subfolder bernama judulnya', (tester) async {
    const collection = VideoInfo(
      id: 'c',
      title: 'Seri: satu',
      heights: [360],
      parts: [
        VideoPart(index: 1, title: 'a', url: 'https://x/video/BV1'),
        VideoPart(index: 2, title: 'b', url: 'https://x/video/BV2'),
      ],
    );
    final downloader = FakeDownloader();
    await tester.pumpWidget(
      app(
        FakeAnalyzer(collection),
        downloader,
        SettingsController(
          const Settings(outputDir: 'out', collectionFolder: true),
          locator: BinaryLocator(
            appDir: 'app',
            pathVariable: 'bin',
            exists: (_) => true,
          ),
        ),
      ),
    );
    await analyze(tester, 'BV1TtUdzGEH1');
    await tester.tap(find.text('Download'));
    await tester.pump();
    expect(
      downloader.handles.first.task.outputDir,
      p.join('out', 'Seri_ satu'),
    );
  });

  testWidgets('link yang diseret langsung dianalisis', (tester) async {
    await tester.pumpWidget(app(FakeAnalyzer(sampleInfo)));
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      dropChannel.name,
      dropChannel.codec.encodeMethodCall(
        const MethodCall('drop', 'https://www.bilibili.com/video/BV1TtUdzGEH1'),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(find.text('Judul contoh'), findsOneWidget);
  });
}
