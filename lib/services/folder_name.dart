/// Judul koleksi/channel sebagai nama folder Windows yang sah.
String folderName(String title) {
  final safe = title.replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1f]'), '_').trim();
  final short = String.fromCharCodes(safe.runes.take(80));
  // Windows menolak titik atau spasi di akhir.
  final name = short.replaceAll(RegExp(r'[. ]+$'), '');
  if (name.isEmpty) return 'Koleksi';
  final device = RegExp(
    r'^(con|prn|aux|nul|com\d|lpt\d)(\.|$)',
    caseSensitive: false,
  );
  return device.hasMatch(name) ? '_$name' : name;
}
