String formatDuration(Duration duration) {
  String two(int value) => value.toString().padLeft(2, '0');
  final minutes = duration.inMinutes.remainder(60);
  final seconds = two(duration.inSeconds.remainder(60));
  return duration.inHours > 0
      ? '${duration.inHours}:${two(minutes)}:$seconds'
      : '$minutes:$seconds';
}

String formatSpeed(double bytesPerSecond) => bytesPerSecond >= 1024 * 1024
    ? '${(bytesPerSecond / (1024 * 1024)).toStringAsFixed(1)} MB/s'
    : '${(bytesPerSecond / 1024).toStringAsFixed(0)} KB/s';

String formatSize(int bytes) => bytes >= 1 << 30
    ? '${(bytes / (1 << 30)).toStringAsFixed(1)} GB'
    : '${(bytes / (1 << 20)).toStringAsFixed(1)} MB';
