import 'dart:io';

import 'package:bilibili_downloader/models/settings.dart';
import 'package:bilibili_downloader/services/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late SettingsStore store;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('bili_settings');
    store = SettingsStore(
      File('${dir.path}/sub/settings.json'),
      defaultOutputDir: 'bawaan',
    );
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('belum ada file memakai bawaan', () async {
    final settings = await store.load();
    expect(settings.outputDir, 'bawaan');
    expect(settings.maxHeight, isNull);
  });

  test('tersimpan dan terbaca lagi', () async {
    await store.save(const Settings(outputDir: r'D:\v', maxHeight: 720));
    final settings = await store.load();
    expect(settings.outputDir, r'D:\v');
    expect(settings.maxHeight, 720);
  });

  test('pilihan login tersimpan dan bisa dikosongkan', () async {
    const base = Settings(outputDir: 'x');
    await store.save(base.copyWith(cookiesFile: () => 'c.txt'));
    final settings = await store.load();
    expect(settings.cookiesFile, 'c.txt');
    expect(settings.copyWith(cookiesFile: () => null).cookiesFile, isNull);
  });

  test('file rusak memakai bawaan', () async {
    await store.save(const Settings(outputDir: 'x'));
    store.file.writeAsStringSync('{rusak');
    expect((await store.load()).outputDir, 'bawaan');
  });
}
