import 'package:material_ui/material_ui.dart';

import '../models/search_result.dart';
import '../services/open_path.dart';
import '../services/ytdlp_service.dart';
import '../widgets/error_detail.dart';
import '../widgets/format.dart';

/// Mengembalikan link video yang dipilih ke layar utama.
class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.searcher,
    this.browse = openUrl,
  });

  final Searcher searcher;
  final void Function(String url) browse;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _query = TextEditingController();
  bool _loading = false;
  List<SearchResult>? _results;
  YtDlpException? _error;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _query.text.trim();
    if (query.isEmpty || _loading) return;
    setState(() {
      _loading = true;
      _results = null;
      _error = null;
    });
    List<SearchResult>? results;
    YtDlpException? error;
    try {
      results = await widget.searcher.search(query);
    } on YtDlpException catch (e) {
      error = e;
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _results = results;
      _error = error;
    });
  }

  /// Jalan lain bila Bilibili menolak pencarian dari aplikasi. Link yang
  /// disalin di browser ditawarkan otomatis oleh layar utama.
  void _browse() => widget.browse(
    Uri.https('search.bilibili.com', '/all', {
      'keyword': _query.text.trim(),
    }).toString(),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cari video')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: TextField(
                  controller: _query,
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Kata kunci...',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onSubmitted: (_) => _search(),
                ),
              ),
              FilledButton(
                onPressed: _loading ? null : _search,
                child: const Text('Cari'),
              ),
              OutlinedButton(
                onPressed: _browse,
                child: const Text('Cari di browser'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_loading) const LinearProgressIndicator(),
          if (_error case final error?) ...[
            Text(
              error.message,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            const Text('Bisa juga memakai "Cari di browser", lalu salin link.'),
            if (error.detail.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => showErrorDetail(context, error.detail),
                  child: const Text('Detail'),
                ),
              ),
          ],
          if (_results?.isEmpty ?? false) const Text('Tidak ada hasil.'),
          for (final result in _results ?? const <SearchResult>[])
            _tile(result),
        ],
      ),
    );
  }

  Widget _tile(SearchResult result) {
    return ListTile(
      leading: SizedBox(
        width: 96,
        child: result.thumbnailUrl == null
            ? const Icon(Icons.movie)
            : Image.network(
                result.thumbnailUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
              ),
      ),
      title: Text(result.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          ?result.uploader,
          if (result.duration case final duration?) formatDuration(duration),
        ].join(' - '),
      ),
      onTap: () => Navigator.pop(context, result.url),
    );
  }
}
