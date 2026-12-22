import 'package:bilibili_downloader/services/danmaku_ass.dart';
import 'package:flutter_test/flutter_test.dart';

String d(String p, String text) => '<d p="$p,0,0,x,1">$text</d>';

void main() {
  List<String> dialogues(String xml) =>
      danmakuToAss('<i>$xml</i>')
          .split('\n')
          .where((l) => l.startsWith('Dialogue'))
          .toList();

  test('posisi, warna, waktu, dan urutan', () {
    final lines = dialogues(
      d('65.5,5,25,16711680', 'atas') + d('1,1,25,16777215', 'jalan'),
    );
    expect(lines.first, contains('0:00:01.00,0:00:11.00'));
    expect(lines.first, contains(r'\move(1920,0,'));
    expect(lines.first, isNot(contains(r'\c&H')));
    expect(lines.last, contains('0:01:05.50,0:01:09.50'));
    expect(lines.last, contains(r'\pos(960,0)\c&H0000FF&}atas'));
  });

  test('komentar bersamaan menempati baris berbeda', () {
    final lines = dialogues(
      d('1,1,25,16777215', 'a') + d('1,1,25,16777215', 'b'),
    );
    expect(lines.last, contains(r'\move(1920,54,'));
  });

  test('teks tidak bisa menyisipkan perintah ASS', () {
    final line = dialogues(d('1,1,25,1', r'{\pos(0,0)} &amp; x')).single;
    expect(line, endsWith('}｛＼pos(0,0)｝ & x'));
  });

  test('entri rusak dan mode khusus dilewati', () {
    expect(
      dialogues('${d('x,1,25,1', 'a')}${d('1,7,25,1', 'b')}<d p="1">c</d>'),
      isEmpty,
    );
  });
}
