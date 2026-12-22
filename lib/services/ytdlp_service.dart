import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../models/download_task.dart';
import '../models/search_result.dart';
import '../models/video_info.dart';
import 'danmaku_ass.dart';
import 'error_mapper.dart';
import 'progress_parser.dart';

class YtDlpException implements Exception {
  YtDlpException(this.message, [this.detail = '']);

  final String message;
  final String detail;

  @override
  String toString() => message;
}

/// Satu download yang sedang berjalan.
abstract class DownloadHandle {
  /// Selesai dengan path file, atau error [YtDlpException].
  Future<String> get result;

  Future<void> cancel();
}

abstract class Downloader {
  DownloadHandle start(DownloadTask task, void Function(OutputEvent) onEvent);
}

const _baseArgs = ['--ignore-config', '--encoding', 'utf-8'];

List<String> cookieArgs({String? file, bool firefox = false}) => [
  if (file != null) ...['--cookies', file],
  if (file == null && firefox) ...['--cookies-from-browser', 'firefox'],
];

/// Channel bisa berisi ribuan video.
const maxEntries = 200;

/// yt-dlp mengutip baris cookies yang rusak apa adanya; jangan ditampilkan.
String redactCookies(String stderr) => stderr
    .split('\n')
    .where((line) => !line.contains('skipping cookie file entry'))
    .join('\n');

List<String> analyzeArgs(String url, {List<String> cookies = const []}) => [
  ..._baseArgs,
  ...cookies,
  '-J',
  '--flat-playlist',
  '--playlist-end',
  '$maxEntries',
  '--',
  url,
];

/// Analisis penuh membuka setiap part, jadi dibatasi agar tidak terlalu lama.
const maxDetailedParts = 30;

List<String> detailArgs(String url, {List<String> cookies = const []}) => [
  ..._baseArgs,
  ...cookies,
  '-J',
  '--',
  url,
];

/// Pilihan dari Pengaturan yang berlaku untuk semua download.
class DownloadOptions {
  const DownloadOptions({
    this.rateLimit,
    this.saveCover = false,
    this.embed = false,
    this.mkv = false,
    this.m4a = false,
    this.codec = 'h264',
    this.nameTemplate = '%(title).150B [%(id)s]',
  });

  /// Nama file tanpa ekstensi, dalam sintaks yt-dlp.
  final String nameTemplate;

  final bool mkv;
  final bool m4a;

  /// Codec video yang diutamakan, dalam sintaks `-S` yt-dlp.
  final String codec;

  final bool saveCover;

  /// Tanam info, cover, chapter, dan subtitle ke dalam file.
  final bool embed;

  /// KB/s; null berarti tanpa batas.
  final int? rateLimit;
}

List<String> downloadArgs(
  DownloadTask task, {
  required String ffmpegDir,
  List<String> cookies = const [],
  DownloadOptions options = const DownloadOptions(),
}) {
  final quality = task.quality;
  return [
    ..._baseArgs,
    ...cookies,
    '--newline',
    if (options.saveCover) '--write-thumbnail',
    if (options.embed) ...[
      '--embed-metadata',
      '--embed-chapters',
      '--embed-thumbnail',
      // Danmaku berbentuk XML dan tidak bisa ditanam; filenya dibiarkan.
      if (task.extras == (subtitles: true, danmaku: false)) '--embed-subs',
    ],
    if (options.rateLimit case final rate?) ...['--limit-rate', '${rate}K'],
    task.allParts ? '--yes-playlist' : '--no-playlist',
    if (quality.audioOnly) ...[
      // Sumber M4A tidak perlu dikonversi ulang.
      '-f', options.m4a ? 'ba[ext=m4a]/ba' : 'ba',
      '-x', '--audio-format', options.m4a ? 'm4a' : 'mp3',
    ] else ...[
      '-f', 'bv*+ba/b',
      // res = sisi terpendek; memilih yang terbesar tanpa melewati batas.
      '-S',
      [
        if (quality.maxHeight case final limit?) 'res:$limit',
        'vcodec:${options.codec}',
      ].join(','),
      '--merge-output-format',
      options.mkv ? 'mkv' : 'mp4',
      // Berlaku juga bila sumbernya satu file yang tidak perlu digabung.
      if (options.mkv) ...['--remux-video', 'mkv'],
    ],
    if (task.extras != noExtras) ...[
      '--write-subs',
      '--sub-langs',
      switch (task.extras) {
        (subtitles: true, danmaku: true) => 'all',
        (subtitles: true, danmaku: false) => 'all,-danmaku',
        _ => 'danmaku',
      },
    ],
    '--ffmpeg-location',
    ffmpegDir,
    '-P',
    task.outputDir,
    '-o',
    // Potongan tidak boleh menimpa video utuh atau potongan lain. Penanda
    // .full dibuang setelah file utuhnya dipotong.
    '${options.nameTemplate}'
        '${task.section == null ? '' : ' [clip ${task.section}].full'}.%(ext)s',
    '--windows-filenames',
    '--progress',
    '--progress-template',
    'download:PROG|%(progress.downloaded_bytes)s|%(progress.total_bytes)s|'
        '%(progress.total_bytes_estimate)s|%(progress.speed)s|'
        '%(progress.eta)s|%(info.ext)s|'
        '%(info.playlist_index)s|%(info.n_entries)s',
    '--print',
    'after_move:FILE|%(filepath)s',
    '--',
    task.url,
  ];
}

/// Bilibili menolak (403) ffmpeg yang mengambil rentang langsung dari
/// server, jadi file utuh diunduh dulu lalu dipotong di sini.
List<String> clipArgs(
  String input,
  String output, {
  required String section,
  required bool audioOnly,
}) {
  final [start, end] = section.split('-');
  return [
    '-v', 'error', '-y', //
    '-ss', start,
    if (end != 'inf') ...['-to', end],
    '-i', input,
    '-map', '0', '-c', 'copy',
    // Video dikodekan ulang agar mulai tepat, bukan di keyframe terdekat.
    if (!audioOnly) ...['-c:v:0', 'libx264', '-crf', '18'],
    output,
  ];
}

/// Tiap hasil dibuka satu per satu oleh yt-dlp, jadi sengaja sedikit.
const maxResults = 10;

List<String> searchArgs(String query, {List<String> cookies = const []}) => [
  ..._baseArgs,
  ...cookies,
  '--skip-download',
  '--no-playlist',
  // Hasil berbayar (kursus) tidak bisa dibuka; yang lain tetap diambil.
  '--ignore-errors',
  '--print',
  '%(.{title,uploader,duration,thumbnail,webpage_url})j',
  '--',
  'bilisearch$maxResults:$query',
];

abstract class Searcher {
  Future<List<SearchResult>> search(String query);
}

abstract class Analyzer {
  Future<VideoInfo> analyze(String url);
}

class YtDlpService implements Analyzer, Downloader, Searcher {
  YtDlpService({
    required this.ytdlpPath,
    required this.ffmpegPath,
    this.network = const [],
    this.options = const DownloadOptions(),
  });

  final String ytdlpPath;
  final String ffmpegPath;

  /// Argumen akses: cookies dan proxy.
  final List<String> network;
  final DownloadOptions options;

  @override
  Future<VideoInfo> analyze(String url) async {
    var info = VideoInfo.fromJson(
      await _json(analyzeArgs(url, cookies: network)),
      url: url,
    );
    if (info.heights.isNotEmpty) return info;
    if (info.parts.length <= maxDetailedParts) {
      try {
        final detailed = info.withEntries(
          await _json(detailArgs(url, cookies: network)),
        );
        if (detailed.heights.isNotEmpty) return detailed;
        info = detailed;
      } on YtDlpException {
        // Judul hanya pelengkap; lanjut dengan label sementara.
      }
    }
    final first = info.parts.first.url;
    return info.withDetailsFrom(
      VideoInfo.fromJson(
        await _json(analyzeArgs(first, cookies: network)),
        url: first,
      ),
    );
  }

  @override
  Future<List<SearchResult>> search(String query) async {
    final process = await _spawn(searchArgs(query, cookies: network));
    final stdout = process.stdout.transform(_decoder).join();
    final stderr = process.stderr.transform(_decoder).join();
    var late = false;
    final code = await process.exitCode.timeout(
      const Duration(seconds: 90),
      onTimeout: () async {
        late = true;
        await killTree(process);
        return process.exitCode;
      },
    );
    final results = [
      for (final line in const LineSplitter().convert(await stdout))
        ?SearchResult.fromLine(line),
    ];
    // Sebagian hasil lebih berguna daripada pesan error.
    if (results.isNotEmpty || (code == 0 && !late)) return results;
    if (late) throw YtDlpException('Pencarian terlalu lama. Coba lagi.');
    final errors = redactCookies(await stderr);
    throw YtDlpException(describeError(errors), errors);
  }

  Future<Map<String, dynamic>> _json(List<String> args) async {
    final process = await _spawn(args);
    final stdout = process.stdout.transform(_decoder).join();
    final stderr = process.stderr.transform(_decoder).join();
    final code = await process.exitCode.timeout(
      const Duration(seconds: 90),
      onTimeout: () async {
        await killTree(process);
        throw YtDlpException('Analisis terlalu lama. Coba lagi.');
      },
    );
    final output = await stdout;
    final errors = redactCookies(await stderr);
    if (code != 0) throw YtDlpException(describeError(errors), errors);
    try {
      return jsonDecode(output) as Map<String, dynamic>;
    } on FormatException catch (e) {
      throw YtDlpException('Data video tidak bisa dibaca.', e.message);
    }
  }

  Future<Process> _spawn(List<String> args) async {
    try {
      return await Process.start(ytdlpPath, args);
    } on ProcessException catch (e) {
      throw YtDlpException('yt-dlp tidak bisa dijalankan.', e.message);
    }
  }

  @override
  DownloadHandle start(DownloadTask task, void Function(OutputEvent) onEvent) =>
      _ProcessDownload(
        this,
        downloadArgs(
          task,
          ffmpegDir: p.dirname(ffmpegPath),
          cookies: network,
          options: options,
        ),
        onEvent,
        task: task,
      );
}

const _decoder = Utf8Decoder(allowMalformed: true);

/// ffmpeg adalah proses anak yt-dlp, jadi seluruh pohon harus dihentikan.
Future<void> killTree(Process process) async {
  if (Platform.isWindows) {
    await Process.run('taskkill', ['/PID', '${process.pid}', '/T', '/F']);
  } else {
    process.kill();
  }
}

class _ProcessDownload implements DownloadHandle {
  _ProcessDownload(
    this._service,
    this._args,
    this._onEvent, {
    required this.task,
  }) {
    result = _run();
  }

  final YtDlpService _service;
  final DownloadTask task;
  final List<String> _args;
  final void Function(OutputEvent) _onEvent;
  Process? _process;
  bool _cancelled = false;

  @override
  late final Future<String> result;

  Future<String> _run() async {
    final process = await _service._spawn(_args);
    _process = process;
    if (_cancelled) await killTree(process);

    final files = <String>[];
    final errors = <String>[];
    final stdout = process.stdout
        .transform(_decoder)
        .transform(const LineSplitter())
        .forEach((line) {
          final event = parseOutputLine(line);
          if (event is FileEvent) files.add(event.path);
          if (event != null && !_cancelled) _onEvent(event);
        });
    final stderr = process.stderr
        .transform(_decoder)
        .transform(const LineSplitter())
        .forEach((line) {
          errors.add(line);
          if (errors.length > 50) errors.removeAt(0);
        });
    final code = await process.exitCode;
    await Future.wait([stdout, stderr]);

    if (_cancelled) throw YtDlpException('Dibatalkan.');
    final detail = redactCookies(errors.join('\n'));
    if (code != 0) throw YtDlpException(describeError(detail), detail);
    if (files.isEmpty) {
      throw YtDlpException('File hasil tidak ditemukan.', detail);
    }
    if (task.section case final section?) {
      for (final (i, file) in files.indexed) {
        files[i] = await _cut(file, section);
      }
    }
    if (task.extras.danmaku) {
      for (final file in files) {
        await convertDanmaku(file);
      }
    }
    // Video multi-part menghasilkan banyak file; yang dibuka part pertama.
    return files.first;
  }

  Future<String> _cut(String source, String section) async {
    _onEvent(const ProcessingEvent());
    final output = p.join(
      p.dirname(source),
      p.basename(source).replaceFirst('.full.', '.'),
    );
    final process = await Process.start(
      _service.ffmpegPath,
      clipArgs(
        source,
        output,
        section: section,
        audioOnly: task.quality.audioOnly,
      ),
    );
    _process = process;
    if (_cancelled) await killTree(process);
    final errors = process.stderr.transform(_decoder).join();
    unawaited(process.stdout.drain<void>());
    final code = await process.exitCode;
    final detail = await errors;
    if (_cancelled) throw YtDlpException('Dibatalkan.');
    if (code != 0) throw YtDlpException('Video gagal dipotong.', detail);
    await File(source).delete();
    return output;
  }

  @override
  Future<void> cancel() async {
    _cancelled = true;
    final process = _process;
    if (process != null) await killTree(process);
  }
}
