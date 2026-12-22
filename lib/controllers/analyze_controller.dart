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

  Future<void> retry() => analyze(_input);

  Future<void> analyze(String input) async {
    if (loading) return;
    _input = input;
    final url = normalizeBilibiliUrl(input);
    info = null;
    errorDetail = '';
    if (url == null) {
      error = 'Masukkan link video Bilibili, b23.tv, atau ID BV/av.';
      notifyListeners();
      return;
    }
    error = null;
    loading = true;
    notifyListeners();
    try {
      info = await _analyzer.analyze(url);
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
}
