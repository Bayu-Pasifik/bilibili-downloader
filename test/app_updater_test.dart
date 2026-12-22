import 'dart:convert';
import 'dart:io';

import 'package:bilibili_downloader/services/app_updater.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('versi aplikasi sama dengan pubspec', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains(RegExp('^version: $appVersion\\+', multiLine: true)),
    );
  });

  test('versi dibandingkan sebagai angka', () {
    expect(isNewer('1.10.0', '1.9.0'), isTrue);
    expect(isNewer('1.0.1', '1.0'), isTrue);
    expect(isNewer('1.0.0', '1.0.0'), isFalse);
    expect(isNewer('0.9.0', '1.0.0'), isFalse);
  });

  test('sisa unduhan dihapus, folder lain dibiarkan', () async {
    final temp = Directory.systemTemp.createTempSync('bili_clean');
    addTearDown(() => temp.deleteSync(recursive: true));
    Directory make(String name) =>
        Directory('${temp.path}/$name')..createSync();
    final old = make('bili_update123');
    File('${old.path}/update.exe').writeAsStringSync('x');
    final locked = make('bili_update456');
    final handle = File('${locked.path}/update.exe')
        .openSync(mode: FileMode.write);
    final other = make('lain');

    await removeOldDownloads(temp);
    expect(old.existsSync(), isFalse);
    expect(other.existsSync(), isTrue);
    handle.closeSync();
    await removeOldDownloads(temp);
    expect(locked.existsSync(), isFalse);
  });

  test('cek dan unduh, file yang tidak cocok ditolak', () async {
    final body = utf8.encode('installer');
    var digest = 'sha256:${sha256.convert(body)}';
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final base = 'http://127.0.0.1:${server.port}';
    server.listen((request) {
      if (request.uri.path == '/latest') {
        request.response.write(
          jsonEncode({
            'tag_name': 'v2.0.0',
            'assets': [
              {
                'name': 'app-2.0.0-update.exe',
                'browser_download_url': '$base/file',
                'digest': digest,
              },
            ],
          }),
        );
      } else {
        request.response.add(body);
      }
      request.response.close();
    });
    AppUpdater updater(String version) => AppUpdater(
      api: Uri.parse('$base/latest'),
      currentVersion: version,
      trusts: (_) => true,
    );

    expect(await updater('2.0.0').check(), isNull);
    final release = (await updater('1.0.0').check())!;
    expect(release.version, '2.0.0');
    final file = await updater('1.0.0').download(release);
    expect(file.readAsStringSync(), 'installer');
    file.parent.deleteSync(recursive: true);

    digest = 'sha256:0000';
    final bad = (await updater('1.0.0').check())!;
    await expectLater(
      updater('1.0.0').download(bad),
      throwsA(isA<UpdateException>()),
    );

    // Alamat di luar GitHub tidak dipakai.
    await expectLater(
      AppUpdater(
        api: Uri.parse('$base/latest'),
        currentVersion: '1.0.0',
      ).check(),
      throwsA(isA<UpdateException>()),
    );
  });
}
