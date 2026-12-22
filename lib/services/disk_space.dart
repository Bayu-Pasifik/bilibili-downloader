import 'dart:io';

import 'tray.dart';

/// Sisa yang dibiarkan kosong; ffmpeg butuh ruang saat menggabungkan.
const spaceMargin = 500 * 1024 * 1024;

/// Byte kosong di drive tempat [folder], atau null bila tidak diketahui.
Future<int?> freeSpace(String folder) {
  var dir = Directory(folder).absolute;
  // Subfolder koleksi belum tentu sudah ada.
  while (!dir.existsSync() && dir.parent.path != dir.path) {
    dir = dir.parent;
  }
  return windowChannel.invokeMethod<int>('freeSpace', dir.path);
}
