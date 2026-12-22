import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../controllers/settings_controller.dart';
import '../models/settings.dart';
import '../services/app_updater.dart';
import '../services/bili_login.dart';
import '../services/updater.dart';
import '../widgets/app_update_tile.dart';
import '../widgets/qr_login_dialog.dart';

enum _Login { none, file, firefox }

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    required this.updater,
    required this.onInstall,
  });

  final SettingsController controller;
  final AppUpdater updater;
  final Future<void> Function(Future<void> Function() install) onInstall;

  /// KB/s ke label.
  static const _rates = {
    0: 'Tanpa batas',
    512: '512 KB/s',
    1024: '1 MB/s',
    2048: '2 MB/s',
    5120: '5 MB/s',
    10240: '10 MB/s',
  };

  static const _heights = [2160, 1440, 1080, 720, 480, 360];

  Future<void> _pickOutputDir() async {
    final path = await getDirectoryPath(
      initialDirectory: controller.settings.outputDir,
    );
    if (path == null) return;
    await controller.update(controller.settings.copyWith(outputDir: path));
  }

  Future<String?> _pickExe() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Program', extensions: ['exe']),
      ],
    );
    return file?.path;
  }

  /// Sesi hasil login QR; hanya ada bila pengaturan disimpan ke disk.
  File? get _qrCookies => switch (controller.store) {
    final store? => File(
      p.join(store.file.parent.path, 'bilibili-cookies.txt'),
    ),
    null => null,
  };

  Future<void> _loginWithQr(BuildContext context, File file) async {
    final cookies = await showDialog<List<Cookie>>(
      context: context,
      builder: (_) => QrLoginDialog(login: BiliLogin()),
    );
    if (cookies == null) return;
    await saveCookies(file, cookies);
    await controller.update(
      controller.settings.copyWith(
        cookiesFile: () => file.path,
        firefoxCookies: false,
      ),
    );
  }

  Future<void> _editProxy(BuildContext context) async {
    final input = await showDialog<String>(
      context: context,
      builder: (_) => _ProxyDialog(initial: controller.settings.proxy ?? ''),
    );
    if (input == null) return;
    await controller.update(
      controller.settings.copyWith(proxy: () => input.isEmpty ? null : input),
    );
  }

  Future<void> _setLogin(_Login login) async {
    String? path;
    if (login == _Login.file) {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(label: 'Cookies', extensions: ['txt']),
        ],
      );
      if (file == null) return;
      path = file.path;
    }
    await controller.update(
      controller.settings.copyWith(
        cookiesFile: () => path,
        firefoxCookies: login == _Login.firefox,
      ),
    );
    // Keluar berarti sesi hasil login QR ikut dibuang.
    final own = _qrCookies;
    if (own != null && own.path != path && await own.exists()) {
      await own.delete();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final s = controller.settings;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ListTile(
                title: const Text('Folder tujuan'),
                subtitle: Text(s.outputDir),
                trailing: OutlinedButton(
                  onPressed: _pickOutputDir,
                  child: const Text('Ubah'),
                ),
              ),
              ListTile(
                title: const Text('Kualitas bawaan'),
                trailing: DropdownButton<int>(
                  value: _heights.contains(s.maxHeight) ? s.maxHeight : 0,
                  items: [
                    const DropdownMenuItem(value: 0, child: Text('Terbaik')),
                    for (final height in _heights)
                      DropdownMenuItem(
                        value: height,
                        child: Text('${height}p'),
                      ),
                  ],
                  onChanged: (value) => controller.update(
                    s.copyWith(maxHeight: () => value == 0 ? null : value),
                  ),
                ),
              ),
              ListTile(
                title: const Text('Download bersamaan'),
                trailing: DropdownButton<int>(
                  key: const ValueKey('maxActive'),
                  value: s.maxActive,
                  items: [
                    for (var i = 1; i <= maxParallelDownloads; i++)
                      DropdownMenuItem(value: i, child: Text('$i')),
                  ],
                  onChanged: (value) =>
                      controller.update(s.copyWith(maxActive: value)),
                ),
              ),
              ListTile(
                title: const Text('Batas kecepatan per download'),
                trailing: DropdownButton<int>(
                  key: const ValueKey('rateLimit'),
                  value: _rates.containsKey(s.rateLimit ?? 0)
                      ? s.rateLimit ?? 0
                      : 0,
                  items: [
                    for (final MapEntry(:key, :value) in _rates.entries)
                      DropdownMenuItem(value: key, child: Text(value)),
                  ],
                  onChanged: (value) => controller.update(
                    s.copyWith(rateLimit: () => value == 0 ? null : value),
                  ),
                ),
              ),
              ListTile(
                title: const Text('Format video'),
                trailing: DropdownButton<bool>(
                  key: const ValueKey('videoFormat'),
                  value: s.mkv,
                  items: const [
                    DropdownMenuItem(value: false, child: Text('MP4')),
                    DropdownMenuItem(value: true, child: Text('MKV')),
                  ],
                  onChanged: (value) =>
                      controller.update(s.copyWith(mkv: value)),
                ),
              ),
              ListTile(
                title: const Text('Codec video'),
                subtitle: const Text('Dipakai bila videonya menyediakan'),
                trailing: DropdownButton<VideoCodec>(
                  key: const ValueKey('codec'),
                  value: s.codec,
                  items: [
                    for (final codec in VideoCodec.values)
                      DropdownMenuItem(value: codec, child: Text(codec.label)),
                  ],
                  onChanged: (value) =>
                      controller.update(s.copyWith(codec: value)),
                ),
              ),
              ListTile(
                title: const Text('Format audio saja'),
                trailing: DropdownButton<bool>(
                  key: const ValueKey('audioFormat'),
                  value: s.m4a,
                  items: const [
                    DropdownMenuItem(value: false, child: Text('MP3')),
                    DropdownMenuItem(value: true, child: Text('M4A (asli)')),
                  ],
                  onChanged: (value) =>
                      controller.update(s.copyWith(m4a: value)),
                ),
              ),
              ListTile(
                title: const Text('Nama file'),
                trailing: DropdownButton<NamePattern>(
                  key: const ValueKey('namePattern'),
                  value: s.namePattern,
                  items: [
                    for (final pattern in NamePattern.values)
                      DropdownMenuItem(
                        value: pattern,
                        child: Text(pattern.label),
                      ),
                  ],
                  onChanged: (value) =>
                      controller.update(s.copyWith(namePattern: value)),
                ),
              ),
              SwitchListTile(
                title: const Text('Subfolder per koleksi/channel'),
                value: s.collectionFolder,
                onChanged: (value) =>
                    controller.update(s.copyWith(collectionFolder: value)),
              ),
              SwitchListTile(
                title: const Text('Minimize ke tray'),
                subtitle: const Text('Download tetap berjalan di latar'),
                value: s.minimizeToTray,
                onChanged: (value) =>
                    controller.update(s.copyWith(minimizeToTray: value)),
              ),
              SwitchListTile(
                title: const Text('Pantau clipboard'),
                subtitle: const Text(
                  'Tawarkan link Bilibili yang baru disalin',
                ),
                value: s.watchClipboard,
                onChanged: (value) =>
                    controller.update(s.copyWith(watchClipboard: value)),
              ),
              SwitchListTile(
                title: const Text('Tanam info ke file'),
                subtitle: const Text('Judul, cover, chapter, dan subtitle'),
                value: s.embed,
                onChanged: (value) =>
                    controller.update(s.copyWith(embed: value)),
              ),
              SwitchListTile(
                title: const Text('Simpan cover'),
                subtitle: const Text('Gambar sampul di sebelah hasil download'),
                value: s.saveCover,
                onChanged: (value) =>
                    controller.update(s.copyWith(saveCover: value)),
              ),
              ListTile(
                title: const Text('Proxy'),
                subtitle: Text(s.proxy ?? 'Tidak dipakai'),
                trailing: OutlinedButton(
                  onPressed: () => _editProxy(context),
                  child: const Text('Atur'),
                ),
              ),
              ListTile(
                title: const Text('Login (cookies)'),
                subtitle: Text(
                  s.cookiesFile ??
                      (s.firefoxCookies
                          ? 'Memakai akun yang login di Firefox'
                          : 'Tanpa login; 1080p dan subtitle bisa tidak muncul'),
                ),
                trailing: DropdownButton<_Login>(
                  value: s.cookiesFile != null
                      ? _Login.file
                      : s.firefoxCookies
                      ? _Login.firefox
                      : _Login.none,
                  items: const [
                    DropdownMenuItem(
                      value: _Login.none,
                      child: Text('Tanpa login'),
                    ),
                    DropdownMenuItem(
                      value: _Login.file,
                      child: Text('File cookies.txt'),
                    ),
                    DropdownMenuItem(
                      value: _Login.firefox,
                      child: Text('Firefox'),
                    ),
                  ],
                  onChanged: (value) => _setLogin(value!),
                ),
              ),
              if (_qrCookies case final file?)
                ListTile(
                  title: const Text('Login dengan QR'),
                  subtitle: Text(
                    s.cookiesFile == file.path
                        ? 'Sudah login. Pilih "Tanpa login" untuk keluar.'
                        : 'Pindai dengan aplikasi Bilibili di ponsel',
                  ),
                  trailing: OutlinedButton(
                    onPressed: () => _loginWithQr(context, file),
                    child: const Text('Tampilkan QR'),
                  ),
                ),
              _BinaryTile(
                name: 'yt-dlp',
                path: controller.ytdlpPath,
                manual: s.ytdlpPath != null,
                versionArgument: '--version',
                update: updateYtDlp,
                onPick: () async {
                  final path = await _pickExe();
                  if (path == null) return;
                  await controller.update(
                    controller.settings.copyWith(ytdlpPath: () => path),
                  );
                },
                onReset: () =>
                    controller.update(s.copyWith(ytdlpPath: () => null)),
              ),
              _BinaryTile(
                name: 'ffmpeg',
                path: controller.ffmpegPath,
                manual: s.ffmpegPath != null,
                versionArgument: '-version',
                onPick: () async {
                  final path = await _pickExe();
                  if (path == null) return;
                  await controller.update(
                    controller.settings.copyWith(ffmpegPath: () => path),
                  );
                },
                onReset: () =>
                    controller.update(s.copyWith(ffmpegPath: () => null)),
              ),
              AppUpdateTile(updater: updater, onInstall: onInstall),
            ],
          );
        },
      ),
    );
  }
}

/// Mengembalikan alamat proxy; teks kosong berarti tanpa proxy.
class _ProxyDialog extends StatefulWidget {
  const _ProxyDialog({required this.initial});

  final String initial;

  @override
  State<_ProxyDialog> createState() => _ProxyDialogState();
}

class _ProxyDialogState extends State<_ProxyDialog> {
  late final _text = TextEditingController(text: widget.initial);
  String? _error;

  void _save() {
    final value = _text.text.trim();
    final uri = Uri.tryParse(value);
    final valid =
        uri != null &&
        const [
          'http',
          'https',
          'socks4',
          'socks5',
          'socks5h',
        ].contains(uri.scheme) &&
        uri.host.isNotEmpty;
    if (value.isNotEmpty && !valid) {
      setState(() => _error = 'Contoh: http://127.0.0.1:8080');
      return;
    }
    Navigator.pop(context, value);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Proxy'),
      content: TextField(
        controller: _text,
        autofocus: true,
        decoration: InputDecoration(
          hintText: 'socks5://127.0.0.1:1080',
          helperText: 'Kosongkan bila tidak dipakai',
          errorText: _error,
        ),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _save, child: const Text('Simpan')),
      ],
    );
  }
}

class _BinaryTile extends StatefulWidget {
  const _BinaryTile({
    required this.name,
    required this.path,
    required this.manual,
    required this.versionArgument,
    required this.onPick,
    required this.onReset,
    this.update,
  });

  final String name;
  final String? path;
  final bool manual;
  final String versionArgument;
  final VoidCallback onPick;
  final VoidCallback onReset;

  /// Null bila binary ini tidak bisa memperbarui dirinya.
  final Future<String> Function(String path)? update;

  @override
  State<_BinaryTile> createState() => _BinaryTileState();
}

class _BinaryTileState extends State<_BinaryTile> {
  late Future<String> _version = _readVersion();

  @override
  void didUpdateWidget(_BinaryTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) _version = _readVersion();
  }

  bool _updating = false;

  Future<void> _update() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _updating = true);
    final message = await widget.update!(widget.path!);
    messenger.showSnackBar(SnackBar(content: Text(message)));
    if (!mounted) return;
    setState(() {
      _updating = false;
      _version = _readVersion();
    });
  }

  Future<String> _readVersion() async {
    final path = widget.path;
    if (path == null) return 'tidak ditemukan';
    try {
      final result = await Process.run(path, [widget.versionArgument]);
      final line = '${result.stdout}'.split('\n').first.trim();
      return result.exitCode == 0 ? line : 'tidak bisa dijalankan';
    } on ProcessException {
      return 'tidak bisa dijalankan';
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(widget.name),
      subtitle: FutureBuilder(
        future: _version,
        builder: (context, snapshot) =>
            Text('${widget.path ?? '-'}\n${snapshot.data ?? 'memeriksa...'}'),
      ),
      isThreeLine: true,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.manual)
            TextButton(
              onPressed: widget.onReset,
              child: const Text('Otomatis'),
            ),
          if (widget.update != null && widget.path != null)
            TextButton(
              onPressed: _updating ? null : _update,
              child: Text(_updating ? 'Memperbarui...' : 'Perbarui'),
            ),
          OutlinedButton(onPressed: widget.onPick, child: const Text('Pilih')),
        ],
      ),
    );
  }
}
