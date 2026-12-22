/// Lebih dari ini Bilibili cenderung menolak permintaan.
const maxParallelDownloads = 5;

/// Pola nama file. Semuanya memuat ID agar judul kembar tidak saling menimpa.
enum NamePattern {
  title('Judul [ID]', '%(title).150B [%(id)s]'),
  uploader(
    'Pengunggah - Judul [ID]',
    '%(uploader).50B - %(title).100B [%(id)s]',
  ),
  date('Tanggal Judul [ID]', '%(upload_date>%Y-%m-%d)s %(title).130B [%(id)s]');

  const NamePattern(this.label, this.template);

  final String label;
  final String template;
}

/// Codec yang diutamakan bila satu resolusi punya beberapa.
enum VideoCodec {
  h264('H.264 (paling kompatibel)', 'h264'),
  hevc('HEVC (lebih kecil)', 'h265'),
  av1('AV1 (paling kecil)', 'av01');

  const VideoCodec(this.label, this.sort);

  final String label;

  /// Nilai untuk `-S vcodec:` yt-dlp.
  final String sort;
}

class Settings {
  const Settings({
    this.maxActive = 2,
    this.codec = VideoCodec.h264,
    this.rateLimit,
    this.saveCover = false,
    this.embed = false,
    this.mkv = false,
    this.m4a = false,
    this.namePattern = NamePattern.title,
    this.collectionFolder = false,
    this.watchClipboard = true,
    this.minimizeToTray = false,
    required this.outputDir,
    this.maxHeight,
    this.ytdlpPath,
    this.ffmpegPath,
    this.proxy,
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
      embed: json['embed'] == true,
      mkv: json['mkv'] == true,
      m4a: json['m4a'] == true,
      collectionFolder: json['collectionFolder'] == true,
      watchClipboard: json['watchClipboard'] != false,
      minimizeToTray: json['minimizeToTray'] == true,
      codec: VideoCodec.values.firstWhere(
        (c) => c.name == json['codec'],
        orElse: () => VideoCodec.h264,
      ),
      namePattern: NamePattern.values.firstWhere(
        (p) => p.name == json['namePattern'],
        orElse: () => NamePattern.title,
      ),
      rateLimit: rate is int && rate > 0 ? rate : null,
      maxActive: active is int ? active.clamp(1, maxParallelDownloads) : 2,
      outputDir: text('outputDir') ?? defaultOutputDir,
      maxHeight: height is int ? height : null,
      ytdlpPath: text('ytdlpPath'),
      ffmpegPath: text('ffmpegPath'),
      cookiesFile: text('cookiesFile'),
      proxy: text('proxy'),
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

  /// Tanam judul, cover, chapter, dan subtitle ke dalam file.
  final bool embed;

  /// Wadah video MKV, bukan MP4.
  final bool mkv;

  /// Audio asli Bilibili (M4A) tanpa konversi, bukan MP3.
  final bool m4a;

  final NamePattern namePattern;

  final VideoCodec codec;

  /// Koleksi dan channel diunduh ke subfolder bernama judulnya.
  final bool collectionFolder;

  /// Tawarkan link Bilibili yang ada di clipboard saat jendela difokuskan.
  final bool watchClipboard;

  /// Tombol minimize menyembunyikan jendela ke area notifikasi.
  final bool minimizeToTray;

  /// Resolusi bawaan; null berarti tertinggi.
  final int? maxHeight;

  /// Path manual; null berarti dicari otomatis.
  final String? ytdlpPath;
  final String? ffmpegPath;

  /// Sumber login; hanya salah satu yang dipakai. Hanya path yang disimpan,
  /// bukan isi cookies.
  final String? cookiesFile;
  final bool firefoxCookies;

  /// Alamat proxy untuk yt-dlp, mis. `socks5://127.0.0.1:1080`.
  final String? proxy;

  /// Field nullable dibungkus fungsi agar bisa dikosongkan.
  Settings copyWith({
    String? outputDir,
    int? maxActive,
    int? Function()? rateLimit,
    bool? saveCover,
    bool? embed,
    bool? mkv,
    bool? m4a,
    NamePattern? namePattern,
    VideoCodec? codec,
    bool? collectionFolder,
    bool? watchClipboard,
    bool? minimizeToTray,
    int? Function()? maxHeight,
    String? Function()? ytdlpPath,
    String? Function()? ffmpegPath,
    String? Function()? cookiesFile,
    String? Function()? proxy,
    bool? firefoxCookies,
  }) => Settings(
    outputDir: outputDir ?? this.outputDir,
    maxActive: maxActive ?? this.maxActive,
    saveCover: saveCover ?? this.saveCover,
    embed: embed ?? this.embed,
    mkv: mkv ?? this.mkv,
    m4a: m4a ?? this.m4a,
    namePattern: namePattern ?? this.namePattern,
    codec: codec ?? this.codec,
    collectionFolder: collectionFolder ?? this.collectionFolder,
    watchClipboard: watchClipboard ?? this.watchClipboard,
    minimizeToTray: minimizeToTray ?? this.minimizeToTray,
    rateLimit: rateLimit != null ? rateLimit() : this.rateLimit,
    maxHeight: maxHeight != null ? maxHeight() : this.maxHeight,
    ytdlpPath: ytdlpPath != null ? ytdlpPath() : this.ytdlpPath,
    ffmpegPath: ffmpegPath != null ? ffmpegPath() : this.ffmpegPath,
    cookiesFile: cookiesFile != null ? cookiesFile() : this.cookiesFile,
    firefoxCookies: firefoxCookies ?? this.firefoxCookies,
    proxy: proxy != null ? proxy() : this.proxy,
  );

  Map<String, dynamic> toJson() => {
    'outputDir': outputDir,
    'maxActive': maxActive,
    'rateLimit': rateLimit,
    'saveCover': saveCover,
    'embed': embed,
    'mkv': mkv,
    'm4a': m4a,
    'namePattern': namePattern.name,
    'codec': codec.name,
    'collectionFolder': collectionFolder,
    'watchClipboard': watchClipboard,
    'minimizeToTray': minimizeToTray,
    'maxHeight': maxHeight,
    'ytdlpPath': ytdlpPath,
    'ffmpegPath': ffmpegPath,
    'cookiesFile': cookiesFile,
    'proxy': proxy,
    'firefoxCookies': firefoxCookies,
  };
}
