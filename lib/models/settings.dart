/// Lebih dari ini Bilibili cenderung menolak permintaan.
const maxParallelDownloads = 5;

class Settings {
  const Settings({
    this.maxActive = 2,
    this.rateLimit,
    this.saveCover = false,
    required this.outputDir,
    this.maxHeight,
    this.ytdlpPath,
    this.ffmpegPath,
    this.cookiesFile,
    this.firefoxCookies = false,
  });

  /// Nilai yang rusak atau hilang jatuh ke bawaan.
  factory Settings.fromJson(
    Map<String, dynamic> json, {
    required String defaultOutputDir,
  }) {
    String? text(String key) {
      final value = json[key];
      return value is String && value.isNotEmpty ? value : null;
    }

    final height = json['maxHeight'];
    final active = json['maxActive'];
    final rate = json['rateLimit'];
    return Settings(
      saveCover: json['saveCover'] == true,
      rateLimit: rate is int && rate > 0 ? rate : null,
      maxActive: active is int ? active.clamp(1, maxParallelDownloads) : 2,
      outputDir: text('outputDir') ?? defaultOutputDir,
      maxHeight: height is int ? height : null,
      ytdlpPath: text('ytdlpPath'),
      ffmpegPath: text('ffmpegPath'),
      cookiesFile: text('cookiesFile'),
      firefoxCookies: json['firefoxCookies'] == true,
    );
  }

  final String outputDir;

  /// Jumlah download yang berjalan bersamaan.
  final int maxActive;

  /// Batas kecepatan tiap download dalam KB/s; null berarti tanpa batas.
  final int? rateLimit;

  /// Simpan gambar sampul di sebelah hasil download.
  final bool saveCover;

  /// Resolusi bawaan; null berarti tertinggi.
  final int? maxHeight;

  /// Path manual; null berarti dicari otomatis.
  final String? ytdlpPath;
  final String? ffmpegPath;

  /// Sumber login; hanya salah satu yang dipakai. Hanya path yang disimpan,
  /// bukan isi cookies.
  final String? cookiesFile;
  final bool firefoxCookies;

  /// Field nullable dibungkus fungsi agar bisa dikosongkan.
  Settings copyWith({
    String? outputDir,
    int? maxActive,
    int? Function()? rateLimit,
    bool? saveCover,
    int? Function()? maxHeight,
    String? Function()? ytdlpPath,
    String? Function()? ffmpegPath,
    String? Function()? cookiesFile,
    bool? firefoxCookies,
  }) => Settings(
    outputDir: outputDir ?? this.outputDir,
    maxActive: maxActive ?? this.maxActive,
    saveCover: saveCover ?? this.saveCover,
    rateLimit: rateLimit != null ? rateLimit() : this.rateLimit,
    maxHeight: maxHeight != null ? maxHeight() : this.maxHeight,
    ytdlpPath: ytdlpPath != null ? ytdlpPath() : this.ytdlpPath,
    ffmpegPath: ffmpegPath != null ? ffmpegPath() : this.ffmpegPath,
    cookiesFile: cookiesFile != null ? cookiesFile() : this.cookiesFile,
    firefoxCookies: firefoxCookies ?? this.firefoxCookies,
  );

  Map<String, dynamic> toJson() => {
    'outputDir': outputDir,
    'maxActive': maxActive,
    'rateLimit': rateLimit,
    'saveCover': saveCover,
    'maxHeight': maxHeight,
    'ytdlpPath': ytdlpPath,
    'ffmpegPath': ffmpegPath,
    'cookiesFile': cookiesFile,
    'firefoxCookies': firefoxCookies,
  };
}
