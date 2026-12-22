/// Kualitas pilihan pengguna. [maxHeight] null berarti tertinggi.
class Quality {
  const Quality.video([this.maxHeight]) : audioOnly = false;
  const Quality.audio() : maxHeight = null, audioOnly = true;

  final int? maxHeight;
  final bool audioOnly;

  String get label => audioOnly
      ? 'Audio saja (MP3)'
      : maxHeight == null
      ? 'Terbaik'
      : '${maxHeight}p';

  @override
  bool operator ==(Object other) =>
      other is Quality &&
      other.maxHeight == maxHeight &&
      other.audioOnly == audioOnly;

  @override
  int get hashCode => Object.hash(maxHeight, audioOnly);
}

/// File pendamping yang ikut diunduh di sebelah video.
typedef Extras = ({bool subtitles, bool danmaku});

const Extras noExtras = (subtitles: false, danmaku: false);

enum DownloadStatus { queued, downloading, merging, done, failed, cancelled }

class DownloadTask {
  DownloadTask({
    required this.id,
    required this.url,
    required this.title,
    required this.quality,
    required this.outputDir,
    this.extras = noExtras,
  });

  final int id;
  final String url;
  final String title;
  final Quality quality;
  final String outputDir;
  final Extras extras;

  DownloadStatus status = DownloadStatus.queued;

  /// 0..1, atau null bila ukuran belum diketahui.
  double? percent;
  double? speed;
  Duration? eta;

  /// 1 untuk stream pertama (video), 2 untuk kedua (audio).
  int stream = 1;
  String? filePath;
  String? errorMessage;
  String? errorDetail;

  bool get isActive =>
      status == DownloadStatus.downloading || status == DownloadStatus.merging;
}
