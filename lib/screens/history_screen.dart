import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../controllers/history_controller.dart';
import '../models/history_entry.dart';
import '../services/open_path.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.controller,
    this.open = openPath,
    this.browse = openUrl,
  });

  final HistoryController controller;
  final void Function(String path) open;
  final void Function(String url) browse;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _query = '';

  HistoryController get controller => widget.controller;
  void Function(String path) get open => widget.open;

  Widget _list() {
    final query = _query.trim().toLowerCase();
    final found = [
      for (final entry in controller.entries)
        if (entry.title.toLowerCase().contains(query)) entry,
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Cari judul...',
              prefixIcon: Icon(Icons.search),
              isDense: true,
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
        ),
        Expanded(
          child: found.isEmpty
              ? const Center(child: Text('Tidak ada yang cocok.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: found.length,
                  itemBuilder: (context, index) => _tile(found[index]),
                ),
        ),
      ],
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus semua riwayat?'),
        content: const Text('File yang sudah diunduh tidak ikut dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yes == true) await controller.clear();
  }

  static String _date(DateTime t) {
    String two(int n) => '$n'.padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} '
        '${two(t.hour)}:${two(t.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('Riwayat'),
          actions: [
            if (controller.entries.isNotEmpty)
              IconButton(
                tooltip: 'Hapus semua',
                icon: const Icon(Icons.delete_sweep),
                onPressed: () => _confirmClear(context),
              ),
          ],
        ),
        body: controller.entries.isEmpty
            ? const Center(child: Text('Belum ada download yang selesai.'))
            : _list(),
      ),
    );
  }

  Widget _tile(HistoryEntry entry) {
    final exists = File(entry.filePath).existsSync();
    return ListTile(
      title: Text(entry.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          entry.quality,
          _date(entry.finishedAt),
          if (!exists) 'file sudah dipindah atau dihapus',
        ].join(' - '),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(
            onPressed: exists ? () => open(entry.filePath) : null,
            child: const Text('Buka'),
          ),
          TextButton(
            onPressed: () => open(p.dirname(entry.filePath)),
            child: const Text('Buka folder'),
          ),
          if (entry.url case final url?) ...[
            IconButton(
              tooltip: 'Unduh lagi',
              icon: const Icon(Icons.replay),
              // Layar utama yang menganalisis link yang dikembalikan.
              onPressed: () => Navigator.pop(context, url),
            ),
            IconButton(
              tooltip: 'Buka halaman video',
              icon: const Icon(Icons.open_in_browser),
              onPressed: () => widget.browse(url),
            ),
          ],
          IconButton(
            tooltip: 'Hapus dari riwayat',
            icon: const Icon(Icons.close),
            onPressed: () => controller.remove(entry),
          ),
        ],
      ),
    );
  }
}
