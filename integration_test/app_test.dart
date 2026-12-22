// Menjalankan aplikasi asli di Windows terhadap Bilibili. Butuh internet,
// yt-dlp, dan ffmpeg. Data aplikasi ditulis ke folder sementara.
//   flutter test integration_test -d windows
import 'dart:io';

import 'package:bilibili_downloader/controllers/history_controller.dart';
import 'package:bilibili_downloader/controllers/settings_controller.dart';
import 'package:bilibili_downloader/main.dart';
import 'package:bilibili_downloader/models/download_task.dart';
import 'package:bilibili_downloader/models/settings.dart';
import 'package:bilibili_downloader/services/engine.dart';
import 'package:bilibili_downloader/services/notifier.dart';
import 'package:bilibili_downloader/services/queue_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const video = 'https://www.bilibili.com/video/BV1TtUdzGEH1';

/// Menunggu pekerjaan sungguhan (proses, jaringan) sampai [finder] muncul.
Future<void> waitFor(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 600; i++) {
    await tester.pump(const Duration(milliseconds: 300));
    if (finder.evaluate().isNotEmpty) return;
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
    QueueStore? queueStore,
    List<DownloadTask> restored = const [],
    void Function(String, String)? notify,
    void Function(String)? open,
  }) {
    final settings = SettingsController(Settings(outputDir: dir.path));
    final engine = Engine(settings);
    return BiliApp(
      analyzer: engine,
      downloader: engine,
      settings: settings,
      history: history ?? HistoryController(),
      queueStore: queueStore,
      restoredTasks: restored,
      notify: notify,
      open: open ?? (_) {},
    );
  }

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

    await tester.tap(find.text('Buka'));
    await tester.tap(find.byTooltip('Riwayat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka').last);
    expect(opened, List.filled(2, history.entries.single.filePath));
  });
}
