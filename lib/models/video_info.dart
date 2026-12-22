class VideoPart {
  const VideoPart({
    required this.index,
    required this.title,
    required this.url,
    this.duration,
  });

  final int index;
  final String title;
  final String url;
  final Duration? duration;
}

/// Hasil `yt-dlp -J --flat-playlist`.
class VideoInfo {
  const VideoInfo({
    required this.id,
    required this.title,
    required this.parts,
    this.heights = const [],
    this.uploader,
    this.thumbnailUrl,
    this.duration,
  });

  factory VideoInfo.fromJson(Map<String, dynamic> json, {required String url}) {
    final id = json['id'] as String? ?? '';
    final title = json['title'] as String? ?? id;
    final duration = _duration(json['duration']);
    final webpageUrl = json['webpage_url'] as String? ?? url;
    final entries = json['entries'] as List<dynamic>?;

    final parts = entries == null
        ? [
            VideoPart(
              index: 1,
              title: title,
              url: webpageUrl,
              duration: duration,
            ),
          ]
        : [
            for (final (i, entry) in entries.indexed)
              VideoPart(
                index: i + 1,
                title:
                    (entry as Map<String, dynamic>)['title'] as String? ??
                    'P${i + 1}',
                url: entry['url'] as String,
                duration: _duration(entry['duration']),
              ),
          ];
    if (parts.isEmpty) {
      throw const FormatException('Tidak ada video di link ini.');
    }

    final heights = <int>{
      for (final format in json['formats'] as List<dynamic>? ?? const [])
        if ((format as Map<String, dynamic>)['vcodec'] != 'none')
          ?_resolution(format),
    }.toList()..sort((a, b) => b.compareTo(a));

    return VideoInfo(
      id: id,
      title: title,
      parts: parts,
      heights: heights,
      uploader: json['uploader'] as String?,
      // CDN Bilibili mengirim http, tetapi melayani https juga.
      thumbnailUrl: (json['thumbnail'] as String?)?.replaceFirst(
        RegExp('^http://'),
        'https://',
      ),
      duration: duration,
    );
  }

  final String id;
  final String title;
  final String? uploader;
  final String? thumbnailUrl;
  final Duration? duration;
  final List<VideoPart> parts;

  /// Resolusi yang tersedia (sisi terpendek, sehingga video vertikal
  /// 1080x1920 tetap disebut 1080p), dari yang tertinggi.
  final List<int> heights;

  /// Playlist tidak membawa format dan thumbnail; diambil dari part pertama.
  VideoInfo withDetailsFrom(VideoInfo firstPart) => VideoInfo(
    id: id,
    title: title,
    parts: parts,
    heights: firstPart.heights,
    uploader: uploader ?? firstPart.uploader,
    thumbnailUrl: thumbnailUrl ?? firstPart.thumbnailUrl,
    duration: duration,
  );

  static int? _resolution(Map<String, dynamic> format) {
    final height = format['height'];
    if (height is! num) return null;
    final width = format['width'];
    return (width is num && width < height ? width : height).toInt();
  }

  static Duration? _duration(Object? seconds) =>
      seconds is num ? Duration(milliseconds: (seconds * 1000).round()) : null;
}
