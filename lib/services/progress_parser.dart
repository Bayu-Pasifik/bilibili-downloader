sealed class OutputEvent {
  const OutputEvent();
}

class ProgressEvent extends OutputEvent {
  const ProgressEvent({
    this.percent,
    this.speed,
    this.eta,
    this.part,
    this.partCount,
  });

  final double? percent;
  final double? speed;
  final Duration? eta;
  final int? part;
  final int? partCount;
}

/// ffmpeg sedang menggabungkan atau mengonversi.
class ProcessingEvent extends OutputEvent {
  const ProcessingEvent();
}

class FileEvent extends OutputEvent {
  const FileEvent(this.path);

  final String path;
}

/// Membaca satu baris stdout yt-dlp sesuai template di ytdlp_service.
OutputEvent? parseOutputLine(String line) {
  if (line.startsWith('FILE|')) return FileEvent(line.substring(5));
  if (line.startsWith('[Merger]') || line.startsWith('[ExtractAudio]')) {
    return const ProcessingEvent();
  }
  final fields = line.split('|');
  if (fields.length < 6 || fields.length > 9 || fields.first != 'PROG') {
    return null;
  }
  // Progress file subtitle mencapai 100% sebelum video mulai; diabaikan agar
  // video tidak terbaca sebagai stream kedua.
  if (fields.length >= 7 && const {'xml', 'srt'}.contains(fields[6])) {
    return null;
  }

  // yt-dlp menulis NA untuk nilai yang belum diketahui.
  final [downloaded, total, estimate, speed, eta] = [
    for (final field in fields.sublist(1, 6)) double.tryParse(field),
  ];
  final size = total ?? estimate;
  return ProgressEvent(
    part: fields.length == 9 ? int.tryParse(fields[7]) : null,
    partCount: fields.length == 9 ? int.tryParse(fields[8]) : null,
    percent: downloaded == null || size == null || size <= 0
        ? null
        : (downloaded / size).clamp(0.0, 1.0),
    speed: speed,
    eta: eta == null ? null : Duration(seconds: eta.round()),
  );
}
