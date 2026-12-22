import 'dart:io';

import 'package:bilibili_downloader/services/migrate_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('menyalin data lama tanpa menimpa yang baru', () async {
    final root = Directory.systemTemp.createTempSync('bili_migrate');
    addTearDown(() => root.deleteSync(recursive: true));
    final from = Directory('${root.path}/lama')..createSync();
    final to = Directory('${root.path}/baru');
    File('${from.path}/settings.json').writeAsStringSync('lama');
    File('${from.path}/history.json').writeAsStringSync('riwayat');

    await migrateData(from, to);
    expect(File('${to.path}/settings.json').readAsStringSync(), 'lama');
    expect(File('${to.path}/history.json').readAsStringSync(), 'riwayat');
    expect(File('${to.path}/queue.json').existsSync(), isFalse);
    expect(File('${from.path}/settings.json').existsSync(), isTrue);

    File('${to.path}/settings.json').writeAsStringSync('baru');
    await migrateData(from, to);
    expect(File('${to.path}/settings.json').readAsStringSync(), 'baru');
  });
}
