/// Kualitas pilihan pengguna. [maxHeight] null berarti tertinggi.
class Quality {
  const Quality.video([this.maxHeight]) : audioOnly = false;
  const Quality.audio() : maxHeight = null, audioOnly = true;

  final int? maxHeight;
  final bool audioOnly;

  String get label => audioOnly
      ? 'Audio saja'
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

enum DownloadStatus {
  queued,
  downloading,
  merging,
  paused,
  done,
  failed,
  cancelled,
}

class DownloadTask {
  DownloadTask({
    required this.id,
    required this.url,
    required this.title,
    required this.quality,
    required this.outputDir,
    this.extras = noExtras,
    this.allParts = false,
    this.section,
  });

  /// Yang belum selesai dipulihkan sebagai antre, kecuali yang gagal. Null
  /// bila entri rusak.
  static DownloadTask? fromJson(Object? json, {required int id}) {
    if (json case {
      'url': final String url,
      'title': final String title,
      'outputDir': final String outputDir,
    }) {
      final height = json['maxHeight'];
      final task = DownloadTask(
        id: id,
        url: url,
        title: title,
        outputDir: outputDir,
        quality: json['audioOnly'] == true
            ? const Quality.audio()
            : Quality.video(height is int ? height : null),
        extras: (
          subtitles: json['subtitles'] == true,
          danmaku: json['danmaku'] == true,
        ),
        allParts: json['allParts'] == true,
        section: switch (json['section']) {
          final String section => section,
          _ => null,
        },
      );
      if (json['failed'] == true) {
        final message = json['errorMessage'];
        task
          ..status = DownloadStatus.failed
          ..errorMessage = message is String ? message : 'Download gagal.';
      }
      if (json['paused'] == true) task.status = DownloadStatus.paused;
      return task;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'url': url,
    'title': title,
    'outputDir': outputDir,
    'maxHeight': quality.maxHeight,
    'audioOnly': quality.audioOnly,
    'subtitles': extras.subtitles,
    'danmaku': extras.danmaku,
    'allParts': allParts,
    'section': section,
    'failed': status == DownloadStatus.failed,
    'paused': status == DownloadStatus.paused,
    'errorMessage': errorMessage,
  };

  final int id;
  final String url;
  final String title;
  final Quality quality;
  final String outputDir;
  final Extras extras;

  /// Entri koleksi/channel bisa berupa video multi-part; semua part diambil.
  final bool allParts;

  /// Potongan "awal-akhir" dalam detik; null berarti video utuh.
  final String? section;

  /// Part yang sedang berjalan dan jumlahnya; null bila hanya satu video.
  int? part;
  int? partCount;

  DownloadStatus status = DownloadStatus.queued;

  /// Percobaan ulang otomatis yang sudah dilakukan, dan yang sedang ditunggu.
  int attempts = 0;
  bool waiting = false;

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
