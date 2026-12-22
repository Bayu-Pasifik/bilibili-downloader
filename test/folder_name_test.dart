import 'dart:io';

import 'package:bilibili_downloader/services/folder_name.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('nama folder sah di Windows', () {
    expect(folderName('合集: a/b?'), '合集_ a_b_');
    expect(folderName('..'), 'Koleksi');
    expect(folderName('  akhir. '), 'akhir');
    expect(folderName('CON'), '_CON');
    final root = Directory.systemTemp.createTempSync('bili_folder');
    addTearDown(() => root.deleteSync(recursive: true));
    for (final title in ['合集: a/b?', 'NUL.txt', 'x' * 300, '..\\..']) {
      final dir = Directory('${root.path}/${folderName(title)}')..createSync();
      expect(dir.parent.path, root.path);
    }
  });
}
