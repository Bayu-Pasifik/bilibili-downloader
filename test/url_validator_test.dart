import 'package:bilibili_downloader/services/url_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
