const _hosts = ['bilibili.com', 'b23.tv', 'bilibili.tv'];
final _videoId = RegExp(r'^(BV[0-9A-Za-z]{10}|av\d+)$');
// Teks "bagikan" Bilibili memuat judul di depan link. URL berhenti di
// karakter non-ASCII atau spasi.
final _embeddedUrl = RegExp(r'https?://[!-~]+');
final _nonAsciiOrSpace = RegExp(r'[^!-~]');

/// Mengembalikan URL Bilibili yang aman diberikan ke yt-dlp, atau null.
String? normalizeBilibiliUrl(String input) {
  var text = input.trim();
  if (_videoId.hasMatch(text)) return 'https://www.bilibili.com/video/$text';

  final embedded = _embeddedUrl.firstMatch(text);
  if (embedded != null) {
    text = embedded.group(0)!;
  } else if (_nonAsciiOrSpace.hasMatch(text)) {
    return null;
  } else if (!text.contains('://')) {
    text = 'https://$text';
  }

  final uri = Uri.tryParse(text);
  if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
    return null;
  }
  final host = uri.host.toLowerCase();
  final allowed = _hosts.any((h) => host == h || host.endsWith('.$h'));
  if (!allowed || uri.userInfo.isNotEmpty || uri.path.length <= 1) return null;
  return uri.toString();
}
