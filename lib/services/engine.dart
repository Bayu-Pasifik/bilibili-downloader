import '../controllers/settings_controller.dart';
import '../models/download_task.dart';
import '../models/video_info.dart';
import 'progress_parser.dart';
import 'ytdlp_service.dart';

/// Memakai path binary terbaru dari Pengaturan pada setiap pemanggilan.
class Engine implements Analyzer, Downloader {
  Engine(this._settings);

  final SettingsController _settings;

  YtDlpService get _service {
    final ytdlp = _settings.ytdlpPath;
    final ffmpeg = _settings.ffmpegPath;
    if (ytdlp == null || ffmpeg == null) {
      throw YtDlpException(
        '${_settings.missing.join(' dan ')} tidak ditemukan.',
      );
    }
    return YtDlpService(ytdlpPath: ytdlp, ffmpegPath: ffmpeg);
  }

  @override
  Future<VideoInfo> analyze(String url) async => _service.analyze(url);

  @override
  DownloadHandle start(DownloadTask task, void Function(OutputEvent) onEvent) =>
      _service.start(task, onEvent);
}
