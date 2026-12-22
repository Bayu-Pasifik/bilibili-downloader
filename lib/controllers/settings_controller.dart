import 'package:material_ui/material_ui.dart';

import '../models/settings.dart';
import '../services/binary_locator.dart';
import '../services/settings_store.dart';

class SettingsController extends ChangeNotifier {
  SettingsController(this.settings, {this.store, BinaryLocator? locator})
    : locator = locator ?? BinaryLocator();

  Settings settings;
  final SettingsStore? store;
  final BinaryLocator locator;

  String? get ytdlpPath =>
      locator.find('yt-dlp', manualPath: settings.ytdlpPath);
  String? get ffmpegPath =>
      locator.find('ffmpeg', manualPath: settings.ffmpegPath);

  List<String> get missing => [
    if (ytdlpPath == null) 'yt-dlp',
    if (ffmpegPath == null) 'ffmpeg',
  ];

  Future<void> update(Settings value) async {
    settings = value;
    notifyListeners();
    await store?.save(value);
  }

  /// Cari ulang binary setelah pengguna memasangnya.
  void recheck() => notifyListeners();
}
