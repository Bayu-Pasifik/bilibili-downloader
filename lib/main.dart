import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app/theme.dart';
import 'controllers/history_controller.dart';
import 'controllers/settings_controller.dart';
import 'screens/home_screen.dart';
import 'services/engine.dart';
import 'services/history_store.dart';
import 'services/settings_store.dart';
import 'services/ytdlp_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final downloads = await getDownloadsDirectory();
  final support = await getApplicationSupportDirectory();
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
  final engine = Engine(settings);
  runApp(
    BiliApp(
      analyzer: engine,
      downloader: engine,
      settings: settings,
      history: history,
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
  });

  final Analyzer analyzer;
  final Downloader downloader;
  final SettingsController settings;
  final HistoryController history;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bilibili Downloader',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      home: HomeScreen(
        analyzer: analyzer,
        downloader: downloader,
        settings: settings,
        history: history,
      ),
    );
  }
}
