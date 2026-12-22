import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app/theme.dart';
import 'screens/home_screen.dart';
import 'services/binary_locator.dart';
import 'services/ytdlp_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final locator = BinaryLocator();
  final downloads = await getDownloadsDirectory();
  final service = YtDlpService(
    ytdlpPath: locator.find('yt-dlp') ?? 'yt-dlp',
    ffmpegPath: locator.find('ffmpeg') ?? 'ffmpeg',
  );
  runApp(
    BiliApp(analyzer: service, downloader: service, outputDir: downloads!.path),
  );
}

class BiliApp extends StatelessWidget {
  const BiliApp({
    super.key,
    required this.analyzer,
    required this.downloader,
    required this.outputDir,
  });

  final Analyzer analyzer;
  final Downloader downloader;
  final String outputDir;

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
        outputDir: outputDir,
      ),
    );
  }
}
