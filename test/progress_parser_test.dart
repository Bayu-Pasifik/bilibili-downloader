import 'dart:io';

import 'package:bilibili_downloader/services/progress_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keluaran nyata dari T0', () {
    final events = File('test/fixtures/progress_video.log')
        .readAsLinesSync()
        .map(parseOutputLine)
        .toList();
    expect(events, everyElement(isNotNull));
    final progress = events.whereType<ProgressEvent>().toList();
    expect(progress.first.speed, isNull);
    expect(progress.first.percent, closeTo(0, 0.01));
    expect(progress.last.percent, 1);
    expect(events.last, isA<FileEvent>());
  });

  test('total perkiraan dipakai bila total NA', () {
    final event = parseOutputLine('PROG|50|NA|200|10|15') as ProgressEvent;
    expect(event.percent, 0.25);
    expect(event.eta, const Duration(seconds: 15));
  });

  test('ukuran tak diketahui', () {
    final event = parseOutputLine('PROG|50|NA|NA|NA|NA') as ProgressEvent;
    expect(event.percent, isNull);
  });

  test('progress subtitle diabaikan', () {
    expect(parseOutputLine('PROG|547|547|NA|NA|NA|xml'), isNull);
    expect(parseOutputLine('PROG|1|2|NA|NA|NA|mp4'), isA<ProgressEvent>());
  });

  test('penggabungan dan baris lain', () {
    expect(
      parseOutputLine('[Merger] Merging formats into "a.mp4"'),
      isA<ProcessingEvent>(),
    );
    expect(parseOutputLine('[BiliBili] Downloading webpage'), isNull);
    expect(parseOutputLine(''), isNull);
  });
}
