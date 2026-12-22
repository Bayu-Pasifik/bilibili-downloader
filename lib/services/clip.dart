/// Membaca "90", "1:30", atau "1:02:03" sebagai detik; null bila salah.
int? parseTime(String text) {
  final parts = text.trim().split(':');
  if (parts.length > 3) return null;
  var seconds = 0;
  for (final (i, part) in parts.indexed) {
    final value = int.tryParse(part);
    if (value == null || value < 0 || (i > 0 && value > 59)) return null;
    seconds = seconds * 60 + value;
  }
  return seconds;
}

/// Rentang "awal-akhir" dalam detik (akhir boleh "inf"). Kedua isian kosong
/// berarti utuh (null). Melempar [FormatException] bila tidak masuk akal.
String? parseSection(String from, String to) {
  if (from.trim().isEmpty && to.trim().isEmpty) return null;
  final start = from.trim().isEmpty ? 0 : parseTime(from);
  final end = to.trim().isEmpty ? null : parseTime(to);
  if (start == null ||
      (to.trim().isNotEmpty && (end == null || end <= start))) {
    throw const FormatException(
      'Rentang waktu salah, contoh 1:30 sampai 2:45.',
    );
  }
  return '$start-${end ?? 'inf'}';
}
