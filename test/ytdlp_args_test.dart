import 'package:bilibili_downloader/models/download_task.dart';
import 'package:bilibili_downloader/services/ytdlp_service.dart';
import 'package:flutter_test/flutter_test.dart';

DownloadTask task(Quality quality) => DownloadTask(
  id: 1,
  url: 'https://www.bilibili.com/video/x',
  title: 't',
  quality: quality,
  outputDir: r'C:\out',
);

void main() {
  test('video dibatasi resolusi dan URL setelah --', () {
    final args = downloadArgs(task(const Quality.video(720)), ffmpegDir: 'f');
    expect(args, contains('bv*[height<=720]+ba/b[height<=720]'));
    expect(args, contains('--ignore-config'));
    expect(args.sublist(args.length - 2), [
      '--',
      'https://www.bilibili.com/video/x',
    ]);
  });

  test('tanpa batas resolusi', () {
    final args = downloadArgs(task(const Quality.video()), ffmpegDir: 'f');
    expect(args, contains('bv*+ba/b'));
  });

  test('audio saja', () {
    final args = downloadArgs(task(const Quality.audio()), ffmpegDir: 'f');
    expect(args, containsAllInOrder(['-f', 'ba', '-x', 'mp3']));
    expect(args, isNot(contains('--merge-output-format')));
  });

  test('analisis', () {
    expect(analyzeArgs('u').sublist(3), ['-J', '--flat-playlist', '--', 'u']);
  });
}
