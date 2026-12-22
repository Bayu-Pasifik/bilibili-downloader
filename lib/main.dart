import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app/theme.dart';
import 'controllers/history_controller.dart';
import 'controllers/settings_controller.dart';
import 'controllers/watch_controller.dart';
import 'models/download_task.dart';
import 'screens/home_screen.dart';
import 'services/app_updater.dart';
import 'services/engine.dart';
import 'services/history_store.dart';
import 'services/migrate_data.dart';
import 'services/notifier.dart';
import 'services/open_path.dart';
import 'services/power.dart';
import 'services/queue_store.dart';
import 'services/settings_store.dart';
import 'services/ytdlp_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final downloads = await getDownloadsDirectory();
  final support = await getApplicationSupportDirectory();
  // %APPDATA%\<CompanyName>\<ProductName>; dulu CompanyName = com.example.
  await migrateData(
    Directory(
      p.join(
        support.parent.parent.path,
        'com.example',
        p.basename(support.path),
      ),
    ),
    support,
  );
  final store = SettingsStore(
    File(p.join(support.path, 'settings.json')),
    defaultOutputDir: downloads!.path,
  );
  final settings = SettingsController(await store.load(), store: store);
  final historyStore = HistoryStore(File(p.join(support.path, 'history.json')));
  final history = HistoryController(
    entries: await historyStore.load(),
    store: historyStore,
  );
  final watch = await WatchController.load(
    File(p.join(support.path, 'watch.json')),
  );
  final engine = Engine(settings);
  final queueStore = QueueStore(File(p.join(support.path, 'queue.json')));
  final restoredTasks = await queueStore.load();
  final notifier = Notifier();
  await notifier.setup();
  // Ditunda: sesaat setelah update, installer masih memegang filenya.
  Timer(const Duration(seconds: 15), removeOldDownloads);
  runApp(
    BiliApp(
      analyzer: engine,
      downloader: engine,
      searcher: engine,
      settings: settings,
      history: history,
      watch: watch,
      queueStore: queueStore,
      restoredTasks: restoredTasks,
      notify: notifier.show,
    ),
  );
}

class BiliApp extends StatelessWidget {
  const BiliApp({
    super.key,
    required this.analyzer,
    required this.downloader,
    required this.settings,
    required this.history,
    this.watch,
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
  final WatchController? watch;
  final Searcher? searcher;
  final QueueStore? queueStore;
  final void Function(String title, String body)? notify;
  final void Function(String path) open;
  final Future<void> Function() shutDown;
  final List<DownloadTask> restoredTasks;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bilibili Downloader',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: HomeScreen(
        analyzer: analyzer,
        downloader: downloader,
        settings: settings,
        history: history,
        watch: watch ?? WatchController(),
        searcher: searcher,
        queueStore: queueStore,
        restoredTasks: restoredTasks,
        notify: notify,
        open: open,
        shutDown: shutDown,
      ),
    );
  }
}
