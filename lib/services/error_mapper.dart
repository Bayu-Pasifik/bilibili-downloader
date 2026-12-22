const _networkError = 'Gagal terhubung. Periksa koneksi internet.';
const _rejected =
    'Permintaan ditolak Bilibili. Tunggu sebentar lalu coba lagi.';

/// Gangguan sementara yang layak dicoba ulang tanpa campur tangan.
bool isTransientError(String message) =>
    message == _networkError || message == _rejected;

/// Menerjemahkan stderr yt-dlp ke pesan untuk pengguna.
String describeError(String stderr) {
  final text = stderr.toLowerCase();
  bool has(String pattern) => RegExp(pattern).hasMatch(text);

  // Urutan penting: pesan spesifik dicek lebih dulu.
  if (has('cookies database|netscape format|failed to load cookies')) {
    return 'Cookies tidak bisa dibaca. Cek pilihan login di Pengaturan.';
  }
  if (has('geo restriction|not available from your location')) {
    return 'Video dibatasi di wilayahmu.';
  }
  if (has('deleted or geo-restricted')) {
    return 'Video sudah dihapus atau dibatasi di wilayahmu.';
  }
  if (has('premium|login required|log ?in|cookies')) {
    return 'Video ini butuh login atau akun premium.';
  }
  if (has('blocked by server|rejected by server')) {
    return 'Permintaan ditolak Bilibili. Tunggu sebentar, atau pakai login '
        'di Pengaturan.';
  }
  if (has('unsupported url')) return 'Link ini tidak didukung.';
  if (has('http error (403|412|429)')) {
    return _rejected;
  }
  if (has('no space left|not enough space|errno 28')) return 'Disk penuh.';
  if (has('failed to resolve|timed out|connection|getaddrinfo|network')) {
    return _networkError;
  }
  if (has('permission denied|access is denied')) {
    return 'Tidak bisa menulis ke folder tujuan.';
  }
  return 'Download gagal. Lihat detail untuk pesan aslinya.';
}
