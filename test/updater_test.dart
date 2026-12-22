import 'package:bilibili_downloader/services/updater.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('pesan sesuai keluaran yt-dlp -U', () {
    expect(
      updateMessage(0, 'yt-dlp is up to date (stable@2026.12.12)', ''),
      'yt-dlp sudah versi terbaru.',
    );
    expect(
      updateMessage(0, 'Updated yt-dlp to stable@2026.12.12', ''),
      'yt-dlp diperbarui.',
    );
    expect(
      updateMessage(100, 'Current version: x', 'ERROR: Unable to write\n'),
      'Gagal memperbarui: ERROR: Unable to write',
    );
  });
}
