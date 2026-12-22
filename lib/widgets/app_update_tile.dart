import 'package:material_ui/material_ui.dart';

import '../services/app_updater.dart';
import '../services/open_path.dart';

class AppUpdateTile extends StatefulWidget {
  const AppUpdateTile({
    super.key,
    required this.updater,
    required this.onInstall,
    this.open = openPath,
  });

  final AppUpdater updater;

  /// Menjalankan installer [installer] lalu menutup aplikasi.
  final Future<void> Function(Future<void> Function() install) onInstall;
  final void Function(String path) open;

  @override
  State<AppUpdateTile> createState() => _AppUpdateTileState();
}

class _AppUpdateTileState extends State<AppUpdateTile> {
  AppRelease? _release;
  String? _status;
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } on UpdateException catch (e) {
      _status = e.message;
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _check() => _run(() async {
    _status = 'Memeriksa...';
    _release = await widget.updater.check();
    _status = _release == null
        ? 'Sudah versi terbaru.'
        : 'Versi ${_release!.version} tersedia.';
  });

  Future<void> _update() => _run(() async {
    final file = await widget.updater.download(
      _release!,
      onProgress: (fraction) {
        if (!mounted) return;
        setState(() => _status = 'Mengunduh ${(fraction * 100).floor()}%');
      },
    );
    _status = 'Siap dipasang.';
    await widget.onInstall(() => widget.updater.install(file));
  });

  @override
  Widget build(BuildContext context) {
    final release = _release;
    return ListTile(
      title: const Text('Aplikasi'),
      subtitle: Text(
        ['Versi ${widget.updater.currentVersion}', ?_status].join('\n'),
      ),
      trailing: release == null
          ? OutlinedButton(
              onPressed: _busy ? null : _check,
              child: const Text('Cek pembaruan'),
            )
          : widget.updater.canInstall
          ? FilledButton(
              onPressed: _busy ? null : _update,
              child: Text('Perbarui ke ${release.version}'),
            )
          : OutlinedButton(
              onPressed: () => widget.open(releasesPage),
              child: const Text('Buka halaman unduh'),
            ),
    );
  }
}
