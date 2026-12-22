import 'dart:convert';
import 'dart:io';

import '../models/settings.dart';

class SettingsStore {
  SettingsStore(this.file, {required this.defaultOutputDir});

  final File file;
  final String defaultOutputDir;

  Future<Settings> load() async {
    Map<String, dynamic> json = const {};
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is Map<String, dynamic>) json = decoded;
    } on FileSystemException {
      // Belum pernah disimpan.
    } on FormatException {
      // File rusak; pakai bawaan.
    }
    return Settings.fromJson(json, defaultOutputDir: defaultOutputDir);
  }

  Future<void> save(Settings settings) async {
    await file.parent.create(recursive: true);
    await file.writeAsString(jsonEncode(settings.toJson()));
  }
}
