class HistoryEntry {
  const HistoryEntry({
    required this.title,
    required this.filePath,
    required this.quality,
    required this.finishedAt,
  });

  /// Null bila entri rusak.
  static HistoryEntry? fromJson(Object? json) {
    if (json case {
      'title': final String title,
      'filePath': final String filePath,
      'quality': final String quality,
      'finishedAt': final String finishedAt,
    }) {
      final time = DateTime.tryParse(finishedAt);
      if (time == null) return null;
      return HistoryEntry(
        title: title,
        filePath: filePath,
        quality: quality,
        finishedAt: time,
      );
    }
    return null;
  }

  final String title;
  final String filePath;
  final String quality;
  final DateTime finishedAt;

  Map<String, dynamic> toJson() => {
    'title': title,
    'filePath': filePath,
    'quality': quality,
    'finishedAt': finishedAt.toIso8601String(),
  };
}
