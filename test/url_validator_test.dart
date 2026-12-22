import 'package:bilibili_downloader/services/url_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('videoKey menyamakan variasi link', () {
    const base = 'https://www.bilibili.com/video/BV1TtUdzGEH1';
    expect(videoKey('$base/?spm=1'), videoKey('$base?p=1'));
    expect(videoKey('$base?p=2'), isNot(videoKey(base)));
  });

  test('menerima link video dan b23.tv', () {
    expect(
      normalizeBilibiliUrl(' https://www.bilibili.com/video/BV1TtUdzGEH1 '),
      'https://www.bilibili.com/video/BV1TtUdzGEH1',
    );
    expect(
      normalizeBilibiliUrl('b23.tv/BV1XDUJzSEvg'),
      'https://b23.tv/BV1XDUJzSEvg',
    );
  });

  test('menerima ID polos', () {
    expect(
      normalizeBilibiliUrl('BV1TtUdzGEH1'),
      'https://www.bilibili.com/video/BV1TtUdzGEH1',
    );
    expect(
      normalizeBilibiliUrl('av170001'),
      'https://www.bilibili.com/video/av170001',
    );
  });

  test('mengambil link dari teks bagikan', () {
    expect(
      normalizeBilibiliUrl('【标题-哔哩哔哩】 https://b23.tv/abc123】'),
      'https://b23.tv/abc123',
    );
  });

  test('membuang awalan bahasa di bilibili.com saja', () {
    expect(
      normalizeBilibiliUrl(
        'https://www.bilibili.com/en/video/BV1P24y1a7Lt?p=2',
      ),
      'https://www.bilibili.com/video/BV1P24y1a7Lt?p=2',
    );
    expect(
      normalizeBilibiliUrl('https://www.bilibili.tv/en/video/4786094886751232'),
      'https://www.bilibili.tv/en/video/4786094886751232',
    );
  });

  test('mengambil banyak link tanpa duplikat', () {
    const a = 'https://www.bilibili.com/video/BV1TtUdzGEH1';
    const b = 'https://b23.tv/abc';
    expect(normalizeBilibiliLinks('$a, $b\nhttps://youtube.com/x\n$a$b'), [
      a,
      b,
    ]);
    expect(normalizeBilibiliLinks('BV1TtUdzGEH1 av170001'), hasLength(2));
    expect(normalizeBilibiliLinks('halo dunia'), isEmpty);
  });

  test('menolak yang bukan Bilibili', () {
    for (final input in [
      '',
      'halo dunia',
      'https://youtube.com/watch?v=x',
      'https://bilibili.com.evil.test/video/BV1',
      'https://evil.test/bilibili.com',
      'https://user@bilibili.com/video/x',
      'file://bilibili.com/x',
      'https://www.bilibili.com/',
      '--exec calc',
    ]) {
      expect(normalizeBilibiliUrl(input), isNull, reason: input);
    }
  });
}
