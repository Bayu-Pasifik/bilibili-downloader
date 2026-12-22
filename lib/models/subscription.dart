/// Koleksi yang dipantau untuk video baru.
class Subscription {
  Subscription({required this.url, required this.title, Set<String>? known})
    : known = known ?? {};

  /// Null bila entri rusak.
  static Subscription? fromJson(Object? json) {
    if (json case {
      'url': final String url,
      'title': final String title,
      'known': final List<dynamic> known,
    }) {
      return Subscription(
        url: url,
        title: title,
        known: known.whereType<String>().toSet(),
      );
    }
    return null;
  }

  final String url;
  final String title;

  /// [videoKey] dari video yang sudah ada saat dipantau atau sudah diunduh.
  final Set<String> known;

  Map<String, dynamic> toJson() => {
    'url': url,
    'title': title,
    'known': known.toList(),
  };
}
