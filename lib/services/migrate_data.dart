import 'dart:io';

import 'package:path/path.dart' as p;

/// Menyalin data dari folder lama (ID `com.example`). File yang sudah ada di
/// folder baru tidak ditimpa, dan folder lama dibiarkan sebagai cadangan.
Future<void> migrateData(Directory from, Directory to) async {
  for (final name in ['settings.json', 'history.json', 'queue.json']) {
    final source = File(p.join(from.path, name));
    final target = File(p.join(to.path, name));
    try {
      if (!await source.exists() || await target.exists()) continue;
      await to.create(recursive: true);
      await source.copy(target.path);
    } on FileSystemException {
      // Aplikasi tetap jalan dengan pengaturan bawaan.
    }
  }
}
