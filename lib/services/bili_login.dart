import 'dart:convert';
import 'dart:io';

class LoginException implements Exception {
  LoginException(this.message);

  final String message;

  @override
  String toString() => message;
}

typedef LoginCode = ({String url, String key});

enum LoginState { waiting, scanned, expired, done }

typedef LoginPoll = ({LoginState state, List<Cookie> cookies});

/// Login dengan memindai QR dari aplikasi Bilibili, sama seperti situsnya.
class BiliLogin {
  BiliLogin({Uri? base})
    : base =
          base ??
          Uri.parse(
            'https://passport.bilibili.com/x/passport-login/web/qrcode/',
          );

  final Uri base;

  Future<LoginCode> create() async {
    final (data, _) = await _get(base.resolve('generate'));
    if (data case {'url': final String url, 'qrcode_key': final String key}) {
      return (url: url, key: key);
    }
    throw LoginException('Jawaban Bilibili tidak dikenali.');
  }

  Future<LoginPoll> poll(String key) async {
    final (data, cookies) = await _get(
      base.resolve('poll').replace(queryParameters: {'qrcode_key': key}),
    );
    final state = switch (data['code']) {
      0 => LoginState.done,
      86090 => LoginState.scanned,
      86101 => LoginState.waiting,
      86038 => LoginState.expired,
      _ => throw LoginException('Login ditolak: ${data['message']}'),
    };
    if (state == LoginState.done && !cookies.any((c) => c.name == 'SESSDATA')) {
      throw LoginException('Bilibili tidak mengirim sesi login.');
    }
    return (state: state, cookies: cookies);
  }

  Future<(Map<String, dynamic>, List<Cookie>)> _get(Uri url) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15)
      ..userAgent = 'Mozilla/5.0';
    try {
      final response = await (await client.getUrl(url)).close();
      final body = await response.transform(utf8.decoder).join();
      if (jsonDecode(body) case {'data': final Map<String, dynamic> data}) {
        return (data, response.cookies);
      }
      throw LoginException('Jawaban Bilibili tidak dikenali.');
    } on IOException {
      throw LoginException('Tidak bisa terhubung ke Bilibili.');
    } on FormatException {
      throw LoginException('Jawaban Bilibili tidak dikenali.');
    } finally {
      client.close();
    }
  }
}

/// Format cookies.txt (Netscape) yang dibaca yt-dlp.
String cookiesText(List<Cookie> cookies, {DateTime? now}) {
  final fallback = (now ?? DateTime.now()).add(const Duration(days: 180));
  return [
    '# Netscape HTTP Cookie File',
    for (final cookie in cookies)
      [
        '.bilibili.com',
        'TRUE',
        '/',
        cookie.secure ? 'TRUE' : 'FALSE',
        (cookie.expires ?? fallback).millisecondsSinceEpoch ~/ 1000,
        cookie.name,
        cookie.value,
      ].join('\t'),
    '',
  ].join('\n');
}
