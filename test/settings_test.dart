import 'dart:io';

import 'package:bilibili_downloader/models/settings.dart';
import 'package:bilibili_downloader/services/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('codec tersimpan, nilai asing jatuh ke H.264', () {
    Settings load(Map<String, dynamic> json) =>
        Settings.fromJson(json, defaultOutputDir: 'o');
    const hevc = Settings(outputDir: 'o', codec: VideoCodec.hevc);
    expect(load(hevc.toJson()).codec, VideoCodec.hevc);
    expect(load({'codec': 'vp8'}).codec, VideoCodec.h264);
  });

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

  test('jumlah download bersamaan dibatasi 1 sampai 5', () {
    int load(Object? value) => Settings.fromJson({
      'maxActive': value,
    }, defaultOutputDir: 'o').maxActive;
    expect([load(null), load(0), load(4), load(99)], [2, 1, 4, 5]);
    expect(
      const Settings(outputDir: 'o', maxActive: 3).toJson()['maxActive'],
      3,
    );
  });

  test('batas kecepatan', () {
    final limited = Settings.fromJson({
      'rateLimit': 512,
    }, defaultOutputDir: 'o');
    expect(limited.rateLimit, 512);
    expect(limited.toJson()['rateLimit'], 512);
    expect(limited.copyWith(rateLimit: () => null).rateLimit, isNull);
  });

  test('simpan cover tersimpan', () {
    final on = const Settings(outputDir: 'o').copyWith(saveCover: true);
    expect(
      Settings.fromJson(on.toJson(), defaultOutputDir: 'o').saveCover,
      isTrue,
    );
  });

  test('format tersimpan', () {
    final other = const Settings(outputDir: 'o').copyWith(mkv: true, m4a: true);
    final loaded = Settings.fromJson(other.toJson(), defaultOutputDir: 'o');
    expect((loaded.mkv, loaded.m4a), (true, true));
  });

  test('pola nama file tersimpan', () {
    final other = const Settings(outputDir: 'o')
        .copyWith(namePattern: NamePattern.date);
    expect(
      Settings.fromJson(other.toJson(), defaultOutputDir: 'o').namePattern,
      NamePattern.date,
    );
  });

  test('minimize ke tray tersimpan', () {
    final on = const Settings(outputDir: 'o').copyWith(minimizeToTray: true);
    expect(
      Settings.fromJson(on.toJson(), defaultOutputDir: 'o').minimizeToTray,
      isTrue,
    );
  });
}
