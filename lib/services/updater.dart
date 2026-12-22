import 'dart:convert';
import 'dart:io';

/// Menjalankan `yt-dlp -U` dan mengembalikan pesan untuk pengguna.
Future<String> updateYtDlp(String path) async {
  const decoder = Utf8Codec(allowMalformed: true);
  try {
    final result = await Process.run(
      path,
      ['--ignore-config', '-U'],
      stdoutEncoding: decoder,
      stderrEncoding: decoder,
    );
    return updateMessage(
      result.exitCode,
      '${result.stdout}',
      '${result.stderr}',
    );
  } on ProcessException {
    return 'yt-dlp tidak bisa dijalankan.';
  }
}

String updateMessage(int exitCode, String stdout, String stderr) {
  if (exitCode == 0) {
    if (stdout.contains('is up to date')) return 'yt-dlp sudah versi terbaru.';
    if (stdout.contains('Updated yt-dlp to')) return 'yt-dlp diperbarui.';
  }
  // Pesan asli dipertahankan, mis. bila dipasang lewat pip.
  final lines = '$stdout\n$stderr'.trim().split('\n');
  return 'Gagal memperbarui: ${lines.last.trim()}';
}
