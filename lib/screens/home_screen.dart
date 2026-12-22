import 'package:material_ui/material_ui.dart';

import '../controllers/analyze_controller.dart';
import '../services/ytdlp_service.dart';
import '../widgets/url_bar.dart';
import '../widgets/video_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.analyzer});

  final Analyzer analyzer;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final _analyze = AnalyzeController(widget.analyzer);

  @override
  void dispose() {
    _analyze.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bilibili Downloader')),
      body: ListenableBuilder(
        listenable: _analyze,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            UrlBar(loading: _analyze.loading, onSubmit: _analyze.analyze),
            const SizedBox(height: 16),
            ..._result(context),
          ],
        ),
      ),
    );
  }

  List<Widget> _result(BuildContext context) {
    if (_analyze.loading) return const [LinearProgressIndicator()];
    if (_analyze.error case final error?) {
      return [
        Text(
          error,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ];
    }
    if (_analyze.info case final info?) {
      return [
        VideoCard(
          key: ValueKey(info),
          info: info,
          onDownload: (_, _, _) {},
        ),
      ];
    }
    return const [Center(child: Text('Tempel link Bilibili untuk mulai.'))];
  }
}
