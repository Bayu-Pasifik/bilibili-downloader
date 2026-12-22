import 'dart:io';

import 'package:bilibili_downloader/services/error_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('pesan nyata dari T0', () {
    final messages = File('test/fixtures/errors.txt')
        .readAsLinesSync()
        .map(describeError)
        .toList();
    expect(messages, [
      'Video sudah dihapus atau dibatasi di wilayahmu.',
      'Video dibatasi di wilayahmu.',
      'Link ini tidak didukung.',
      'Gagal terhubung. Periksa koneksi internet.',
    ]);
  });

  test('login, ditolak server, dan lainnya', () {
    expect(describeError('ERROR: premium member only'), contains('premium'));
    expect(describeError('HTTP Error 412: x'), contains('ditolak'));
    expect(describeError('boom'), contains('Lihat detail'));
  });
}
