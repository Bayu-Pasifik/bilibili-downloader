import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

/// Harus sama dengan `version` di pubspec.yaml (dijaga oleh test).
const appVersion = '1.3.0';

const _repo = 'Bayu-Pasifik/bilibili-downloader';

/// Halaman unduh untuk versi yang tidak bisa memperbarui diri.
const releasesPage = 'https://github.com/$_repo/releases/latest';

class AppRelease {
  const AppRelease({
    required this.version,
    required this.url,
    required this.sha256,
  });

  final String version;

  /// Installer update, tanpa yt-dlp dan ffmpeg.
  final Uri url;
  final String sha256;
}

class UpdateException implements Exception {
  UpdateException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Membandingkan "1.10.0" dengan "1.9.0" sebagai angka, bukan teks.
bool isNewer(String candidate, String current) {
  List<int> parts(String version) => [
    for (final part in version.split('.')) int.tryParse(part) ?? 0,
  ];
  final a = parts(candidate), b = parts(current);
  for (var i = 0; i < a.length || i < b.length; i++) {
    final left = i < a.length ? a[i] : 0;
    final right = i < b.length ? b[i] : 0;
    if (left != right) return left > right;
  }
  return false;
}

const _downloadPrefix = 'bili_update';

/// Menghapus installer sisa update. Yang masih terkunci (installer belum
/// selesai) dibiarkan dan dicoba lagi saat aplikasi dibuka berikutnya.
Future<void> removeOldDownloads([Directory? temp]) async {
  try {
    await for (final entry in (temp ?? Directory.systemTemp).list()) {
      if (entry is! Directory ||
          !p.basename(entry.path).startsWith(_downloadPrefix)) {
        continue;
      }
      try {
        await entry.delete(recursive: true);
      } on FileSystemException {
        // Masih dipakai.
      }
    }
  } on FileSystemException {
    // Folder temp tidak bisa dibaca; tidak penting.
  }
}

bool _isGitHub(Uri url) => url.scheme == 'https' && url.host == 'github.com';

class AppUpdater {
  AppUpdater({
    Uri? api,
    this.currentVersion = appVersion,
    this.trusts = _isGitHub,
    String? executable,
  }) : api =
           api ??
           Uri.parse('https://api.github.com/repos/$_repo/releases/latest'),
       executable = executable ?? Platform.resolvedExecutable;

  final Uri api;
  final String currentVersion;
  final bool Function(Uri url) trusts;
  final String executable;

  /// Hanya hasil installer yang punya uninstaller di sebelahnya; versi
  /// portable dan build sendiri tidak boleh ditimpa.
  bool get canInstall =>
      File(p.join(p.dirname(executable), 'unins000.exe')).existsSync();

  /// Null bila sudah versi terbaru.
  Future<AppRelease?> check() => _guard(() async {
    final response = await _get(api);
    // GitHub menjawab 404 bila belum ada release sama sekali.
    if (response.statusCode == HttpStatus.notFound) return null;
    if (response.statusCode != HttpStatus.ok) {
      throw UpdateException('GitHub menjawab ${response.statusCode}.');
    }
    final json = jsonDecode(await response.transform(utf8.decoder).join());
    if (json case {'tag_name': final String tag, 'assets': final List assets}) {
      final version = tag.startsWith('v') ? tag.substring(1) : tag;
      if (!isNewer(version, currentVersion)) return null;
      for (final asset in assets) {
        if (asset
            case {
              'name': final String name,
              'browser_download_url': final String address,
              'digest': final String digest,
            }
            when name.endsWith('-update.exe') && digest.startsWith('sha256:')) {
          final url = Uri.parse(address);
          if (!trusts(url)) break;
          return AppRelease(
            version: version,
            url: url,
            sha256: digest.substring(7),
          );
        }
      }
      throw UpdateException('Versi $version tidak punya installer update.');
    }
    throw UpdateException('Jawaban GitHub tidak dikenali.');
  });

  /// Mengunduh installer dan memeriksa isinya.
  Future<File> download(
    AppRelease release, {
    void Function(double fraction)? onProgress,
  }) => _guard(() async {
    final response = await _get(release.url);
    if (response.statusCode != HttpStatus.ok) {
      throw UpdateException('Unduhan gagal (${response.statusCode}).');
    }
    final dir = await Directory.systemTemp.createTemp(_downloadPrefix);
    final file = File(p.join(dir.path, 'update.exe'));
    final sink = file.openWrite();
    var received = 0;
    try {
      await for (final chunk in response) {
        sink.add(chunk);
        received += chunk.length;
        if (response.contentLength > 0) {
          onProgress?.call(received / response.contentLength);
        }
      }
    } finally {
      await sink.close();
    }
    if ('${await sha256.bind(file.openRead()).first}' != release.sha256) {
      await dir.delete(recursive: true);
      throw UpdateException('File unduhan rusak. Coba lagi.');
    }
    return file;
  });

  /// Installer berjalan sendiri; aplikasi harus segera ditutup setelah ini,
  /// lalu installer membukanya lagi.
  Future<void> install(File installer) => _guard(() async {
    await Process.start(installer.path, [
      '/SILENT',
      '/SUPPRESSMSGBOXES',
      '/NORESTART',
      '/RELAUNCH=1',
      '/DIR=${p.dirname(executable)}',
    ], mode: ProcessStartMode.detached);
  });

  Future<HttpClientResponse> _get(Uri url) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15)
      ..userAgent = 'bilibili-downloader';
    final request = await client.getUrl(url);
    return request.close();
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on UpdateException {
      rethrow;
    } on IOException {
      throw UpdateException('Tidak bisa terhubung atau menulis file.');
    } on FormatException {
      throw UpdateException('Jawaban GitHub tidak dikenali.');
    }
  }
}
