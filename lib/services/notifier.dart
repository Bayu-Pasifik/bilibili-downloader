import 'package:local_notifier/local_notifier.dart';

/// Notifikasi Windows. Kegagalannya tidak boleh mengganggu download.
/// [setup] membuat shortcut di Start Menu, syarat Windows untuk toast.
class Notifier {
  bool _ready = false;

  Future<void> setup() async {
    try {
      await localNotifier.setup(appName: 'Bilibili Downloader');
      _ready = true;
    } catch (_) {
      // Tanpa notifikasi, aplikasi tetap bisa dipakai.
    }
  }

  Future<void> show(
    String title,
    String body, {
    void Function()? onShow,
  }) async {
    if (!_ready) return;
    try {
      final notification = LocalNotification(title: title, body: body);
      notification.onShow = onShow;
      await notification.show();
    } catch (_) {
      // Sama seperti di atas.
    }
  }
}
