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

/// Bitrate (kbps) satu format video.
typedef VideoStream = ({int height, String codec, double kbps});

/// Hasil `yt-dlp -J --flat-playlist`.
class VideoInfo {
  const VideoInfo({
    required this.id,
    required this.title,
    required this.parts,
    this.heights = const [],
    this.streams = const [],
    this.audioKbps = 0,
    this.uploader,
    this.thumbnailUrl,
    this.duration,
    this.batch = false,
    this.collection = false,
  });

  /// Gabungan beberapa link yang ditempel sekaligus.
  factory VideoInfo.fromMany(List<VideoInfo> infos) {
    final parts = [
      for (final info in infos)
        for (final part in info.parts)
          (
            title: info.parts.length == 1
                ? info.title
                : '${info.title} - ${part.title}',
            part: part,
          ),
    ];
    return VideoInfo(
      id: 'batch',
      title: '${infos.length} link',
      batch: true,
      thumbnailUrl: infos.first.thumbnailUrl,
      // Bitrate tiap video berbeda, jadi ukuran tidak diperkirakan.
      // Batas resolusi berlaku sebagai "paling tinggi", jadi digabung.
      heights: {for (final info in infos) ...info.heights}.toList()
        ..sort((a, b) => b.compareTo(a)),
      parts: [
        for (final (i, entry) in parts.indexed)
          VideoPart(
            index: i + 1,
            title: entry.title,
            url: entry.part.url,
            duration: entry.part.duration,
          ),
      ],
    );
  }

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
                    _fallbackTitle(entry['url'] as String, i),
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

    final streams = <VideoStream>[];
    var audioKbps = 0.0;
    for (final format in json['formats'] as List<dynamic>? ?? const []) {
      final map = format as Map<String, dynamic>;
      final kbps = (map['tbr'] as num?)?.toDouble();
      if (kbps == null) continue;
      if (map['vcodec'] == 'none') {
        if (kbps > audioKbps) audioKbps = kbps;
      } else if (_resolution(map) case final height?) {
        streams.add((
          height: height,
          codec: _codecName(map['vcodec']),
          kbps: kbps,
        ));
      }
    }

    return VideoInfo(
      id: id,
      title: title,
      parts: parts,
      heights: heights,
      streams: streams,
      audioKbps: audioKbps,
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
  final bool batch;

  /// Dipaksa sebagai koleksi, walau videonya tinggal satu.
  final bool collection;

  /// Resolusi yang tersedia (sisi terpendek, sehingga video vertikal
  /// 1080x1920 tetap disebut 1080p), dari yang tertinggi.
  final List<int> heights;

  final List<VideoStream> streams;
  final double audioKbps;

  /// Nama codec seperti di `-S vcodec:`.
  static String _codecName(Object? vcodec) => switch ('$vcodec') {
    final v when v.startsWith('avc') => 'h264',
    final v when v.startsWith('hev') || v.startsWith('hvc') => 'h265',
    final v when v.startsWith('av01') => 'av01',
    final v => v,
  };

  /// Perkiraan ukuran dalam byte untuk [parts]; null bila tidak bisa dihitung.
  int? estimateBytes(
    List<VideoPart> parts, {
    required bool audioOnly,
    int? maxHeight,
    String codec = 'h264',
  }) {
    var seconds = 0.0;
    for (final part in parts) {
      final length =
          part.duration ?? (this.parts.length == 1 ? duration : null);
      if (length == null) return null;
      seconds += length.inMilliseconds / 1000;
    }
    var kbps = audioKbps;
    if (!audioOnly) {
      final fitting = [
        for (final s in streams)
          if (maxHeight == null || s.height <= maxHeight) s,
      ];
      if (fitting.isEmpty) return null;
      final top = fitting.map((s) => s.height).reduce((a, b) => a > b ? a : b);
      final best = fitting.where((s) => s.height == top);
      final preferred = best.where((s) => s.codec == codec);
      kbps += (preferred.isEmpty ? best : preferred).first.kbps;
    }
    if (kbps == 0 || seconds == 0) return null;
    return (kbps * 125 * seconds).round();
  }

  /// Koleksi berisi video yang belum ada di [known]; null bila tidak ada.
  VideoInfo? without(Set<String> known, String Function(String url) key) {
    final fresh = [
      for (final part in parts)
        if (!known.contains(key(part.url))) part,
    ];
    if (fresh.isEmpty) return null;
    return VideoInfo(
      id: id,
      title: title,
      uploader: uploader,
      thumbnailUrl: thumbnailUrl,
      heights: heights,
      collection: true,
      parts: [
        for (final (i, part) in fresh.indexed)
          VideoPart(
            index: i + 1,
            title: part.title,
            url: part.url,
            duration: part.duration,
          ),
      ],
    );
  }

  /// Playlist tidak membawa format dan thumbnail; diambil dari part pertama.
  VideoInfo withDetailsFrom(VideoInfo firstPart) => VideoInfo(
    id: id,
    title: title,
    parts: parts,
    heights: firstPart.heights,
    streams: firstPart.streams,
    audioKbps: firstPart.audioKbps,
    uploader: uploader ?? firstPart.uploader,
    thumbnailUrl: thumbnailUrl ?? firstPart.thumbnailUrl,
    duration: duration,
  );

  /// Koleksi dan channel berisi video berbeda; video multi-part berbagi
  /// alamat yang sama dan hanya berbeda `?p=`.
  bool get separate =>
      batch ||
      collection ||
      {for (final part in parts) Uri.tryParse(part.url)?.path}.length > 1;

  static String _fallbackTitle(String url, int index) {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.queryParameters.containsKey('p') ||
        uri.pathSegments.isEmpty) {
      return 'P${index + 1}';
    }
    return uri.pathSegments.lastWhere((s) => s.isNotEmpty);
  }

  /// Playlist datar tidak membawa judul; diambil dari analisis penuh, yang
  /// sekaligus membawa format dan thumbnail.
  VideoInfo withEntries(Map<String, dynamic> full) {
    final entries = [
      for (final entry in full['entries'] as List<dynamic>? ?? const [])
        if (entry is Map<String, dynamic>) entry,
    ];
    // Jumlah yang berbeda berarti urutannya tidak bisa dipercaya.
    if (entries.length != parts.length) return this;
    final first = VideoInfo.fromJson(entries.first, url: parts.first.url);
    return VideoInfo(
      id: id,
      title: title,
      heights: first.heights,
      streams: first.streams,
      audioKbps: first.audioKbps,
      uploader: uploader ?? first.uploader,
      thumbnailUrl: thumbnailUrl ?? first.thumbnailUrl,
      duration: duration,
      parts: [
        for (final (i, part) in parts.indexed)
          VideoPart(
            index: part.index,
            title: _partTitle(entries[i]['title'], title) ?? part.title,
            url: part.url,
            duration: _duration(entries[i]['duration']) ?? part.duration,
          ),
      ],
    );
  }

  /// yt-dlp menamai part "Judul video p02 Nama part"; awalannya dibuang.
  static String? _partTitle(Object? title, String videoTitle) {
    if (title is! String || title.isEmpty) return null;
    if (!title.startsWith(videoTitle)) return title;
    final rest = title.substring(videoTitle.length).trim();
    return rest.isEmpty ? title : rest;
  }

  static int? _resolution(Map<String, dynamic> format) {
    final height = format['height'];
    if (height is! num) return null;
    final width = format['width'];
    return (width is num && width < height ? width : height).toInt();
  }

  static Duration? _duration(Object? seconds) =>
      seconds is num ? Duration(milliseconds: (seconds * 1000).round()) : null;
}
