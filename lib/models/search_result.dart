import 'dart:convert';

/// Satu video hasil pencarian.
class SearchResult {
  const SearchResult({
    required this.title,
    required this.url,
    this.uploader,
    this.duration,
    this.thumbnailUrl,
  });

  /// Null bila [line] bukan hasil (mis. peringatan).
  static SearchResult? fromLine(String line) {
    final Object? json;
    try {
      json = jsonDecode(line);
    } on FormatException {
      return null;
    }
    if (json case {
      'title': final String title,
      'webpage_url': final String url,
    }) {
      final map = json as Map;
      final seconds = map['duration'];
      final thumbnail = map['thumbnail'];
      final uploader = map['uploader'];
      return SearchResult(
        title: title,
        url: url,
        uploader: uploader is String ? uploader : null,
        duration: seconds is num ? Duration(seconds: seconds.round()) : null,
        thumbnailUrl: thumbnail is String
            ? thumbnail.replaceFirst(RegExp('^http://'), 'https://')
            : null,
      );
    }
    return null;
  }

  final String title;
  final String url;
  final String? uploader;
  final Duration? duration;
  final String? thumbnailUrl;
}
