import 'dart:io';

/// Membuka file dengan pemutar bawaan, atau folder di Explorer. Tanpa shell,
/// sehingga judul video tidak pernah dibaca sebagai perintah.
Future<void> openPath(String path) => Process.run('explorer.exe', [path]);

/// Membuka link di browser bawaan. explorer.exe salah membaca `=` pada URL.
Future<void> openUrl(String url) =>
    Process.run('rundll32.exe', ['url.dll,FileProtocolHandler', url]);
