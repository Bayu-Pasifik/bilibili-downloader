import 'package:material_ui/material_ui.dart';

import '../models/video_info.dart';
import '../services/url_validator.dart';
import '../services/ytdlp_service.dart';

class AnalyzeController extends ChangeNotifier {
  AnalyzeController(this._analyzer);

  final Analyzer _analyzer;

  bool loading = false;
  VideoInfo? info;
  String? error;
  String errorDetail = '';
  String _input = '';

  /// Sebagian link gagal; yang berhasil tetap ditampilkan.
  String? notice;
  static const maxLinks = 20;

  Future<void> retry() => analyze(_input);

  /// Link yang sedang ditampilkan.
  String link = '';

  /// Menampilkan hasil yang sudah dianalisis di tempat lain.
  void show(String url, VideoInfo value) {
    if (loading) return;
    link = _input = url;
    info = value;
    error = null;
    notice = null;
    errorDetail = '';
    notifyListeners();
  }

  Future<void> analyze(String input) async {
    if (loading) return;
    _input = input;
    final links = normalizeBilibiliLinks(input);
    info = null;
    link = links.length == 1 ? links.single : '';
    notice = null;
    errorDetail = '';
    if (links.isEmpty) {
      error = 'Masukkan link video Bilibili, b23.tv, atau ID BV/av.';
      notifyListeners();
      return;
    }
    error = null;
    loading = true;
    notifyListeners();
    try {
      info = links.length == 1
          ? await _analyzer.analyze(links.single)
          : await _analyzeMany(links);
    } on YtDlpException catch (e) {
      error = e.message;
      errorDetail = e.detail;
    } catch (e) {
      error = 'Analisis gagal.';
      errorDetail = '$e';
    }
    loading = false;
    notifyListeners();
  }

  Future<VideoInfo> _analyzeMany(List<String> links) async {
    final results = <VideoInfo>[];
    YtDlpException? failure;
    var failed = 0;
    // Satu per satu agar Bilibili tidak menolak permintaan beruntun.
    for (final link in links.take(maxLinks)) {
      try {
        results.add(await _analyzer.analyze(link));
      } on YtDlpException catch (e) {
        failure ??= e;
        failed++;
      }
    }
    if (results.isEmpty) throw failure!;
    final skipped = links.length - maxLinks;
    final messages = [
      if (failed > 0) '$failed link gagal dianalisis: ${failure!.message}',
      if (skipped > 0)
        '$skipped link dilewati, maksimal $maxLinks sekali tempel.',
    ];
    if (messages.isNotEmpty) notice = messages.join('\n');
    return VideoInfo.fromMany(results);
  }
}
