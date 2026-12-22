import 'dart:io';

import '../controllers/settings_controller.dart';
import '../models/download_task.dart';
import '../models/search_result.dart';
import '../models/video_info.dart';
import 'progress_parser.dart';
import 'ytdlp_service.dart';

/// Memakai path binary terbaru dari Pengaturan pada setiap pemanggilan.
class Engine implements Analyzer, Downloader, Searcher {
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
    final s = _settings.settings;
    final file = s.cookiesFile;
    // yt-dlp diam-diam membuat file kosong bila path-nya tidak ada.
    if (file != null && !File(file).existsSync()) {
      throw YtDlpException('File cookies tidak ditemukan. Cek Pengaturan.');
    }
    return YtDlpService(
      ytdlpPath: ytdlp,
      ffmpegPath: ffmpeg,
      network: [
        ...cookieArgs(file: file, firefox: s.firefoxCookies),
        if (s.proxy case final proxy?) ...['--proxy', proxy],
      ],
      options: DownloadOptions(
        rateLimit: s.rateLimit,
        saveCover: s.saveCover,
        embed: s.embed,
        mkv: s.mkv,
        m4a: s.m4a,
        codec: s.codec.sort,
        nameTemplate: s.namePattern.template,
      ),
    );
  }

  @override
  Future<List<SearchResult>> search(String query) async =>
      _service.search(query);

  @override
  Future<VideoInfo> analyze(String url) async => _service.analyze(url);

  @override
  DownloadHandle start(DownloadTask task, void Function(OutputEvent) onEvent) =>
      _service.start(task, onEvent);
}
