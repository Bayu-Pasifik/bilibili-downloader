import 'package:bilibili_downloader/services/binary_locator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  BinaryLocator locator(Set<String> files) => BinaryLocator(
    appDir: r'C:\app',
    pathVariable: r'C:\a;"C:\b";',
    localAppData: r'C:\local',
    exists: files.contains,
  );

  test('folder bin aplikasi didahulukan dari PATH', () {
    final found = locator({r'C:\app\bin\yt-dlp.exe', r'C:\a\yt-dlp.exe'})
        .find('yt-dlp');
    expect(found, r'C:\app\bin\yt-dlp.exe');
  });

  test('mencari di PATH termasuk entri berkutip', () {
    final found = locator({r'C:\b\ffmpeg.exe'}).find('ffmpeg');
    expect(found, r'C:\b\ffmpeg.exe');
  });

  test('path manual dipakai, dan bila salah hasilnya null', () {
    final l = locator({r'D:\x\yt-dlp.exe', r'C:\a\yt-dlp.exe'});
    expect(
      l.find('yt-dlp', manualPath: r'D:\x\yt-dlp.exe'),
      r'D:\x\yt-dlp.exe',
    );
    expect(l.find('yt-dlp', manualPath: r'D:\salah.exe'), isNull);
  });

  test('folder alias WinGet ikut dicari', () {
    const link = r'C:\local\Microsoft\WinGet\Links\yt-dlp.exe';
    expect(locator({link}).find('yt-dlp'), link);
  });

  test('tidak ditemukan', () {
    expect(locator({}).find('yt-dlp'), isNull);
  });
}
