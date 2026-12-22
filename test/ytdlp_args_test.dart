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
  test('tanam info hanya bila diaktifkan', () {
    List<String> args(bool embed, Extras extras) => downloadArgs(
      DownloadTask(
        id: 1,
        url: 'u',
        title: 't',
        quality: const Quality.video(),
        outputDir: 'o',
        extras: extras,
      ),
      ffmpegDir: 'f',
      options: DownloadOptions(embed: embed),
    );
    expect(args(false, noExtras), isNot(contains('--embed-metadata')));
    expect(
      args(true, (subtitles: true, danmaku: false)),
      containsAll(['--embed-metadata', '--embed-thumbnail', '--embed-subs']),
    );
    expect(
      args(true, (subtitles: true, danmaku: true)),
      isNot(contains('--embed-subs')),
    );
  });

  test('video dibatasi resolusi dan URL setelah --', () {
    final args = downloadArgs(task(const Quality.video(720)), ffmpegDir: 'f');
    expect(args, containsAllInOrder(['-f', 'bv*+ba/b', '-S']));
    expect(args, contains('res:720,vcodec:h264'));
    expect(args, contains('--ignore-config'));
    expect(args.sublist(args.length - 2), [
      '--',
      'https://www.bilibili.com/video/x',
    ]);
  });

  test('tanpa batas resolusi', () {
    final args = downloadArgs(task(const Quality.video()), ffmpegDir: 'f');
    expect(args, contains('vcodec:h264'));
  });

  test('audio saja', () {
    final args = downloadArgs(task(const Quality.audio()), ffmpegDir: 'f');
    expect(args, containsAllInOrder(['-f', 'ba', '-x', 'mp3']));
    expect(args, isNot(contains('--merge-output-format')));
  });

  test('cookies dari file atau Firefox', () {
    expect(cookieArgs(), isEmpty);
    expect(cookieArgs(file: 'c.txt', firefox: true), ['--cookies', 'c.txt']);
    expect(cookieArgs(firefox: true), ['--cookies-from-browser', 'firefox']);
    final args = downloadArgs(
      task(const Quality.video()),
      ffmpegDir: 'f',
      cookies: cookieArgs(file: 'c.txt'),
    );
    expect(args, containsAllInOrder(['--cookies', 'c.txt', '--']));
  });

  test('baris cookies rusak tidak ikut ke log', () {
    expect(
      redactCookies(
        "WARNING: skipping cookie file entry due to x: 'rahasia'\nERROR: y",
      ),
      'ERROR: y',
    );
  });

  test('subtitle dan danmaku', () {
    List<String> argsFor(Extras extras) => downloadArgs(
      DownloadTask(
        id: 1,
        url: 'u',
        title: 't',
        quality: const Quality.video(),
        outputDir: 'o',
        extras: extras,
      ),
      ffmpegDir: 'f',
    );
    expect(argsFor(noExtras), isNot(contains('--write-subs')));
    expect(
      argsFor((subtitles: true, danmaku: false)),
      containsAllInOrder(['--write-subs', '--sub-langs', 'all,-danmaku']),
    );
    expect(argsFor((subtitles: false, danmaku: true)), contains('danmaku'));
    expect(argsFor((subtitles: true, danmaku: true)), contains('all'));
  });

  test('analisis', () {
    expect(analyzeArgs('u').sublist(3), [
      '-J',
      '--flat-playlist',
      '--playlist-end',
      '200',
      '--',
      'u',
    ]);
  });
}
