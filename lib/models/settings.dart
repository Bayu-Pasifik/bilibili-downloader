/// Lebih dari ini Bilibili cenderung menolak permintaan.
const maxParallelDownloads = 5;

class Settings {
  const Settings({
    this.maxActive = 2,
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
    return Settings(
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
    int? Function()? maxHeight,
    String? Function()? ytdlpPath,
    String? Function()? ffmpegPath,
    String? Function()? cookiesFile,
    bool? firefoxCookies,
  }) => Settings(
    outputDir: outputDir ?? this.outputDir,
    maxActive: maxActive ?? this.maxActive,
    maxHeight: maxHeight != null ? maxHeight() : this.maxHeight,
    ytdlpPath: ytdlpPath != null ? ytdlpPath() : this.ytdlpPath,
    ffmpegPath: ffmpegPath != null ? ffmpegPath() : this.ffmpegPath,
    cookiesFile: cookiesFile != null ? cookiesFile() : this.cookiesFile,
    firefoxCookies: firefoxCookies ?? this.firefoxCookies,
  );

  Map<String, dynamic> toJson() => {
    'outputDir': outputDir,
    'maxActive': maxActive,
    'maxHeight': maxHeight,
    'ytdlpPath': ytdlpPath,
    'ffmpegPath': ffmpegPath,
    'cookiesFile': cookiesFile,
    'firefoxCookies': firefoxCookies,
  };
}
