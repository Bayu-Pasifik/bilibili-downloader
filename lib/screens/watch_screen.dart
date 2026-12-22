import 'package:material_ui/material_ui.dart';

import '../controllers/watch_controller.dart';
import '../models/subscription.dart';
import '../models/video_info.dart';
import '../services/url_validator.dart';
import '../services/ytdlp_service.dart';

/// Video baru yang ditemukan, dikembalikan ke layar utama.
typedef NewVideos = ({String url, VideoInfo info});

class WatchScreen extends StatefulWidget {
  const WatchScreen({
    super.key,
    required this.controller,
    required this.analyzer,
  });

  final WatchController controller;
  final Analyzer analyzer;

  @override
  State<WatchScreen> createState() => _WatchScreenState();
}

class _WatchScreenState extends State<WatchScreen> {
  /// Link yang sedang dicek; satu per satu agar Bilibili tidak menolak.
  String? _checking;
  String? _message;

  Future<void> _check(Subscription item) async {
    setState(() {
      _checking = item.url;
      _message = null;
    });
    String message;
    try {
      final info = await widget.analyzer.analyze(item.url);
      final fresh = info.without(item.known, videoKey);
      if (!mounted) return;
      if (fresh != null) {
        Navigator.pop<NewVideos>(context, (url: item.url, info: fresh));
        return;
      }
      message = 'Belum ada video baru di "${item.title}".';
    } on YtDlpException catch (e) {
      message = e.message;
    }
    if (!mounted) return;
    setState(() {
      _checking = null;
      _message = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pantauan')),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.controller.items.isEmpty)
              const Center(
                child: Text(
                  'Belum ada. Analisis link koleksi, lalu pilih "Pantau".',
                ),
              ),
            if (_checking != null) const LinearProgressIndicator(),
            if (_message case final message?) Text(message),
            for (final item in widget.controller.items)
              ListTile(
                title: Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text('${item.known.length} video dikenal'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: _checking == null ? () => _check(item) : null,
                      child: const Text('Cek video baru'),
                    ),
                    IconButton(
                      tooltip: 'Berhenti memantau',
                      icon: const Icon(Icons.close),
                      onPressed: () => widget.controller.remove(item),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
