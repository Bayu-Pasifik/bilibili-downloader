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
