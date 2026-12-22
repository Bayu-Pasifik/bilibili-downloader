// Uji ke Bilibili sungguhan. Jalankan dengan:
//   flutter test test/live_test.dart --dart-define=LIVE=true
import 'dart:io';

import 'package:bilibili_downloader/models/download_task.dart';
import 'package:bilibili_downloader/models/settings.dart';
import 'package:bilibili_downloader/services/bili_login.dart';
import 'package:bilibili_downloader/services/binary_locator.dart';
import 'package:bilibili_downloader/services/progress_parser.dart';
import 'package:bilibili_downloader/services/ytdlp_service.dart';
import 'package:flutter_test/flutter_test.dart';

const _live = bool.fromEnvironment('LIVE');

void main() {
  late YtDlpService service;
  late Directory out;

  setUpAll(() {
    if (!_live) return;
    final locator = BinaryLocator();
    service = YtDlpService(
      ytdlpPath: locator.find('yt-dlp')!,
      ffmpegPath: locator.find('ffmpeg')!,
    );
    out = Directory.systemTemp.createTempSync('bili_live');
  });
  tearDownAll(() {
    if (_live) out.deleteSync(recursive: true);
  });

  DownloadTask task(String url, Quality quality) => DownloadTask(
    id: 1,
    url: url,
    title: 'live',
    quality: quality,
    outputDir: out.path,
  );

  const single = 'https://www.bilibili.com/video/BV1TtUdzGEH1';

  test('analisis multi-part', () async {
    final info = await service.analyze(
      'https://www.bilibili.com/video/BV1VJU5ziEed',
    );
    expect(info.parts, hasLength(2));
    expect(info.heights, isNotEmpty);
    expect(info.parts.map((p) => p.title), isNot(contains('P1')));
    // ignore: avoid_print
    print(info.parts.map((p) => p.title).toList());
  }, skip: !_live);

  test(
    'download video dan audio',
    () async {
      for (final quality in [const Quality.video(360), const Quality.audio()]) {
        final events = <OutputEvent>[];
        final path = await service
            .start(task(single, quality), events.add)
            .result;
        expect(File(path).lengthSync(), greaterThan(100000), reason: path);
        expect(events.whereType<ProgressEvent>(), isNotEmpty);
      }
    },
    skip: !_live,
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'danmaku disimpan di sebelah video',
    () async {
      final events = <OutputEvent>[];
      await service
          .start(
            DownloadTask(
              id: 1,
              url: single,
              title: 'live',
              quality: const Quality.video(360),
              outputDir: out.path,
              extras: (subtitles: true, danmaku: true),
            ),
            events.add,
          )
          .result;
      expect(
        out.listSync().where((f) => f.path.endsWith('.danmaku.xml')),
        isNotEmpty,
      );
      final ass = out.listSync().singleWhere((f) => f.path.endsWith('.ass'));
      expect(File(ass.path).readAsStringSync(), contains('Dialogue:'));
      // ffmpeg harus bisa membaca hasilnya.
      final check = await Process.run(service.ffmpegPath, [
        '-v', 'error', '-i', ass.path, '-f', 'ass', '-', //
      ]);
      expect(check.exitCode, 0, reason: '${check.stderr}');
      expect(check.stdout, contains('Dialogue:'));
    },
    skip: !_live,
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'semua part video multi-part diunduh',
    () async {
      final dir = Directory('${out.path}/parts')..createSync();
      final events = <OutputEvent>[];
      await service
          .start(
            DownloadTask(
              id: 1,
              url: 'https://www.bilibili.com/video/BV1VJU5ziEed',
              title: 'live',
              quality: const Quality.audio(),
              outputDir: dir.path,
              allParts: true,
            ),
            events.add,
          )
          .result;
      expect(
        dir.listSync().where((f) => f.path.endsWith('.mp3')),
        hasLength(2),
      );
      expect(
        events.whereType<ProgressEvent>().map((e) => (e.part, e.partCount)),
        containsAll([(1, 2), (2, 2)]),
      );
    },
    skip: !_live,
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'batas kecepatan dipatuhi',
    () async {
      const limit = 100; // KB/s
      final dir = Directory('${out.path}/rate')..createSync();
      final slow = YtDlpService(
        ytdlpPath: service.ytdlpPath,
        ffmpegPath: service.ffmpegPath,
        options: const DownloadOptions(rateLimit: limit),
      );
      final speeds = <double>[];
      await slow.start(
        DownloadTask(
          id: 1,
          url: single,
          title: 'live',
          quality: const Quality.audio(),
          outputDir: dir.path,
        ),
        (event) {
          if (event case ProgressEvent(:final speed?)) speeds.add(speed);
        },
      ).result;
      // Kecepatan yang dilaporkan di akhir adalah rata-rata seluruh unduhan.
      expect(speeds.last, lessThan(limit * 1024 * 1.5));
    },
    skip: !_live,
    timeout: const Timeout(Duration(minutes: 4)),
  );

  test(
    'cover disimpan',
    () async {
      final dir = Directory('${out.path}/cover')..createSync();
      await YtDlpService(
            ytdlpPath: service.ytdlpPath,
            ffmpegPath: service.ffmpegPath,
            options: const DownloadOptions(saveCover: true),
          )
          .start(
            DownloadTask(
              id: 1,
              url: single,
              title: 'live',
              quality: const Quality.audio(),
              outputDir: dir.path,
            ),
            (_) {},
          )
          .result;
      final covers = dir.listSync().where(
        (f) => RegExp(r'\.(jpg|jpeg|png|webp)$').hasMatch(f.path),
      );
      expect(covers, hasLength(1));
      expect(File(covers.single.path).lengthSync(), greaterThan(1000));
    },
    skip: !_live,
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'format MKV dan M4A',
    () async {
      final dir = Directory('${out.path}/format')..createSync();
      final other = YtDlpService(
        ytdlpPath: service.ytdlpPath,
        ffmpegPath: service.ffmpegPath,
        options: const DownloadOptions(mkv: true, m4a: true),
      );
      for (final (quality, extension) in [
        (const Quality.video(360), '.mkv'),
        (const Quality.audio(), '.m4a'),
      ]) {
        final path = await other
            .start(
              DownloadTask(
                id: 1,
                url: single,
                title: 'live',
                quality: quality,
                outputDir: dir.path,
              ),
              (_) {},
            )
            .result;
        expect(path, endsWith(extension));
        expect(File(path).lengthSync(), greaterThan(100000));
      }
    },
    skip: !_live,
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'pola nama file',
    () async {
      for (final pattern in [NamePattern.uploader, NamePattern.date]) {
        final dir = Directory('${out.path}/${pattern.name}')..createSync();
        final path =
            await YtDlpService(
                  ytdlpPath: service.ytdlpPath,
                  ffmpegPath: service.ffmpegPath,
                  options: DownloadOptions(nameTemplate: pattern.template),
                )
                .start(
                  DownloadTask(
                    id: 1,
                    url: single,
                    title: 'live',
                    quality: const Quality.audio(),
                    outputDir: dir.path,
                  ),
                  (_) {},
                )
                .result;
        final name = path.split(Platform.pathSeparator).last;
        expect(name, contains('[BV1TtUdzGEH1]'));
        expect(name, isNot(startsWith('NA')));
        if (pattern == NamePattern.date) {
          expect(name, matches(RegExp(r'^\d{4}-\d{2}-\d{2} ')));
        } else {
          expect(name, contains(' - '));
        }
      }
    },
    skip: !_live,
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test('login QR: kode dibuat dan menunggu dipindai', () async {
    final login = BiliLogin();
    final code = await login.create();
    expect(code.url, contains(code.key));
    expect((await login.poll(code.key)).state, LoginState.waiting);
  }, skip: !_live);

  test(
    'yt-dlp membaca cookies buatan aplikasi',
    () async {
      final file = File('${out.path}/cookies.txt')
        ..writeAsStringSync(cookiesText([Cookie('SESSDATA', 'a%2Cb*c')]));
      final result = await Process.run(service.ytdlpPath, [
        '--cookies', file.path, '--simulate', single, //
      ]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect('${result.stderr}', isNot(contains('skipping cookie')));
    },
    skip: !_live,
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'batal tidak menyisakan proses',
    () async {
      final handle = service.start(
        task(
          'https://www.bilibili.com/video/BV1EQSFzGEZS',
          const Quality.video(),
        ),
        (_) {},
      );
      final failure = expectLater(
        handle.result,
        throwsA(isA<YtDlpException>()),
      );
      await Future<void>.delayed(const Duration(seconds: 8));
      await handle.cancel();
      await failure;
      final list = await Process.run('tasklist', []);
      expect(list.stdout, isNot(contains('yt-dlp.exe')));
      expect(list.stdout, isNot(contains('ffmpeg.exe')));
    },
    skip: !_live,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
