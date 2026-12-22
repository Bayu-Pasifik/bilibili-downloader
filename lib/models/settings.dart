class Settings {
  const Settings({
    required this.outputDir,
    this.maxHeight,
    this.ytdlpPath,
    this.ffmpegPath,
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
    return Settings(
      outputDir: text('outputDir') ?? defaultOutputDir,
      maxHeight: height is int ? height : null,
      ytdlpPath: text('ytdlpPath'),
      ffmpegPath: text('ffmpegPath'),
    );
  }

  final String outputDir;

  /// Resolusi bawaan; null berarti tertinggi.
  final int? maxHeight;

  /// Path manual; null berarti dicari otomatis.
  final String? ytdlpPath;
  final String? ffmpegPath;

  Map<String, dynamic> toJson() => {
    'outputDir': outputDir,
    'maxHeight': maxHeight,
    'ytdlpPath': ytdlpPath,
    'ffmpegPath': ffmpegPath,
  };
}
