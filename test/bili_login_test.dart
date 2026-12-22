import 'dart:convert';
import 'dart:io';

import 'package:bilibili_downloader/services/bili_login.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('status dan cookies dibaca dari jawaban Bilibili', () async {
    var code = 86101;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) {
      if (code == 0) {
        request.response.cookies.add(Cookie('SESSDATA', 'a%2Cb*c'));
      }
      request.response.write(
        jsonEncode({
          'data': {'code': code, 'url': 'u', 'qrcode_key': 'k'},
        }),
      );
      request.response.close();
    });
    final login = BiliLogin(
      base: Uri.parse('http://127.0.0.1:${server.port}/'),
    );

    expect((await login.create()).key, 'k');
    expect((await login.poll('k')).state, LoginState.waiting);
    code = 86038;
    expect((await login.poll('k')).state, LoginState.expired);
    code = 0;
    final done = await login.poll('k');
    expect(done.state, LoginState.done);
    final text = cookiesText(done.cookies, now: DateTime.utc(2026));
    expect(text, startsWith('# Netscape HTTP Cookie File\n.bilibili.com\t'));
    expect(text, contains('\tSESSDATA\ta%2Cb*c\n'));
  });
}
