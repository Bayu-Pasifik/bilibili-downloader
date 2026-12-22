import 'package:material_ui/material_ui.dart';

const _installCommands = {
  'yt-dlp': 'winget install yt-dlp.yt-dlp',
  'ffmpeg': 'winget install Gyan.FFmpeg',
};

class DependencyBanner extends StatelessWidget {
  const DependencyBanner({
    super.key,
    required this.missing,
    required this.onRecheck,
  });

  final List<String> missing;
  final VoidCallback onRecheck;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text(
              '${missing.join(' dan ')} belum terpasang. '
              'Jalankan perintah ini di Terminal:',
              style: TextStyle(color: scheme.onErrorContainer),
            ),
            SelectableText(
              [for (final name in missing) _installCommands[name]].join('\n'),
              style: TextStyle(
                fontFamily: 'Consolas',
                color: scheme.onErrorContainer,
              ),
            ),
            Text(
              'Bila masih tidak terdeteksi, tutup lalu buka lagi aplikasi.',
              style: TextStyle(color: scheme.onErrorContainer),
            ),
            OutlinedButton(
              onPressed: onRecheck,
              child: const Text('Cek ulang'),
            ),
          ],
        ),
      ),
    );
  }
}
