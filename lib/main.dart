import 'package:material_ui/material_ui.dart';

import 'app/theme.dart';
import 'screens/home_screen.dart';
import 'services/binary_locator.dart';
import 'services/ytdlp_service.dart';

void main() {
  final locator = BinaryLocator();
  runApp(
    BiliApp(
      analyzer: YtDlpService(
        ytdlpPath: locator.find('yt-dlp') ?? 'yt-dlp',
        ffmpegPath: locator.find('ffmpeg') ?? 'ffmpeg',
      ),
    ),
  );
}

class BiliApp extends StatelessWidget {
  const BiliApp({super.key, required this.analyzer});

  final Analyzer analyzer;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bilibili Downloader',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      home: HomeScreen(analyzer: analyzer),
    );
  }
}
