import 'dart:convert';
import 'dart:io';

import 'package:bilibili_downloader/models/video_info.dart';
import 'package:flutter_test/flutter_test.dart';

VideoInfo load(String name) => VideoInfo.fromJson(
  jsonDecode(File('test/fixtures/$name.json').readAsStringSync())
      as Map<String, dynamic>,
  url: 'https://example',
);

void main() {
  test('ukuran diperkirakan dari bitrate dan durasi', () {
    final info = VideoInfo.fromJson({
      'id': 'x',
      'duration': 100,
      'formats': [
        {'vcodec': 'none', 'tbr': 100},
        {'vcodec': 'avc1.64', 'height': 360, 'width': 640, 'tbr': 900},
        {'vcodec': 'hvc1.1', 'height': 360, 'width': 640, 'tbr': 400},
      ],
    }, url: 'u');
    int? size({bool audio = false, String codec = 'h264'}) =>
        info.estimateBytes(info.parts, audioOnly: audio, codec: codec);
    expect(size(), 12500000);
    expect(size(codec: 'h265'), 6250000);
    expect(size(audio: true), 1250000);
  });

  test('koleksi dibedakan dari multi-part', () {
    VideoInfo parse(List<String> urls) => VideoInfo.fromJson({
      'id': 'x',
      'entries': [
        for (final url in urls) {'url': url},
      ],
    }, url: 'u');

    final collection = parse([
      'https://www.bilibili.com/video/BV1aaaaaaaaa',
      'https://www.bilibili.com/video/BV1bbbbbbbbb',
    ]);
    expect(collection.separate, isTrue);
    expect(collection.parts.map((p) => p.title), [
      'BV1aaaaaaaaa',
      'BV1bbbbbbbbb',
    ]);

    final multipart = parse([
      'https://www.bilibili.com/video/BV1?p=1',
      'https://www.bilibili.com/video/BV1?p=2',
    ]);
    expect(multipart.separate, isFalse);
    expect(multipart.parts.map((p) => p.title), ['P1', 'P2']);
  });

  test('judul part diambil dari analisis penuh', () {
    const flat = VideoInfo(
      id: 'BV1',
      title: 'Judul',
      parts: [
        VideoPart(index: 1, title: 'P1', url: 'u?p=1'),
        VideoPart(index: 2, title: 'P2', url: 'u?p=2'),
      ],
    );
    final full = flat.withEntries({
      'entries': [
        {
          'title': 'Judul p01 Pembuka',
          'formats': [
            {'vcodec': 'avc1', 'width': 1280, 'height': 720},
          ],
        },
        {'title': 'Lain sama sekali'},
      ],
    });
    expect(full.parts.map((p) => p.title), ['p01 Pembuka', 'Lain sama sekali']);
    expect(full.heights, [720]);
    expect(flat.withEntries({'entries': []}), same(flat));
  });

  test('video tunggal', () {
    final info = load('video_single');
    expect(info.id, 'BV1TtUdzGEH1');
    expect(info.title, isNotEmpty);
    expect(info.heights, [1080, 720, 480, 360]);
    expect(info.thumbnailUrl, startsWith('https://'));
    expect(info.parts.single.url, contains('BV1TtUdzGEH1'));
    expect(info.duration!.inSeconds, 99);
  });

  test('multi-part memakai label P1, P2 dan detail dari part pertama', () {
    final info = load('video_multipart');
    expect(info.parts.map((part) => part.title), ['P1', 'P2']);
    expect(info.parts.last.url, endsWith('?p=2'));
    expect(info.heights, isEmpty);

    final merged = info.withDetailsFrom(load('video_single'));
    expect(merged.heights.first, 1080);
    expect(merged.thumbnailUrl, isNotNull);
    expect(merged.title, info.title);
  });

  test('video vertikal memakai sisi terpendek', () {
    final info = VideoInfo.fromJson({
      'id': 'x',
      'formats': [
        {'vcodec': 'avc1', 'width': 1056, 'height': 1920},
        {'vcodec': 'avc1', 'width': 1280, 'height': 720},
      ],
    }, url: 'x');
    expect(info.heights, [1056, 720]);
  });

  test('playlist kosong ditolak', () {
    expect(
      () => VideoInfo.fromJson({'entries': <dynamic>[]}, url: 'x'),
      throwsFormatException,
    );
  });
}
