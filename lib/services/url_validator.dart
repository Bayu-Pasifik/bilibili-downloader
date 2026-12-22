const _hosts = ['bilibili.com', 'b23.tv', 'bilibili.tv'];
final _videoId = RegExp(r'^(BV[0-9A-Za-z]{10}|av\d+)$');
// Teks "bagikan" Bilibili memuat judul di depan link. URL berhenti di
// karakter non-ASCII atau spasi.
// Berhenti juga di "http" berikutnya, untuk link yang ditempel berdempetan.
final _embeddedUrl = RegExp(r'https?://(?:(?!https?://)[!-~])+');
// Halaman berbahasa (mis. /en/video/BV...) tidak dikenali yt-dlp.
final _languagePrefix = RegExp(r'^/[a-z]{2}(?=/video/(BV|av))');
final _nonAsciiOrSpace = RegExp(r'[^!-~]');

/// Semua link Bilibili di dalam teks, tanpa duplikat.
List<String> normalizeBilibiliLinks(String input) {
  var candidates = [
    for (final match in _embeddedUrl.allMatches(input))
      match[0]!.replaceFirst(RegExp(r'[,;.]+$'), ''),
  ];
  if (candidates.isEmpty) candidates = input.trim().split(RegExp(r'\s+'));
  return {for (final c in candidates) ?normalizeBilibiliUrl(c)}.toList();
}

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
  // bilibili.tv punya extractor sendiri yang memakai awalan bahasa.
  if (host == 'bilibili.com' || host.endsWith('.bilibili.com')) {
    return uri
        .replace(path: uri.path.replaceFirst(_languagePrefix, ''))
        .toString();
  }
  return uri.toString();
}

/// Identitas video dan part-nya, agar variasi link yang sama dikenali.
String videoKey(String url) {
  final id = RegExp(r'BV[0-9A-Za-z]{10}|av\d+').firstMatch(url)?[0];
  if (id == null) return url;
  return '$id?${Uri.tryParse(url)?.queryParameters['p'] ?? '1'}';
}
