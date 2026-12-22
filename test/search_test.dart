import 'package:bilibili_downloader/models/search_result.dart';
import 'package:bilibili_downloader/screens/search_screen.dart';
import 'package:bilibili_downloader/services/ytdlp_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class FakeSearcher implements Searcher {
  YtDlpException? error;

  @override
  Future<List<SearchResult>> search(String query) async {
    if (error case final e?) throw e;
    return [
      const SearchResult(
        title: 'Hasil satu',
        url: 'https://www.bilibili.com/video/BV1TtUdzGEH1',
        uploader: 'A',
        duration: Duration(seconds: 75),
      ),
    ];
  }
}

void main() {
  test('baris yt-dlp dibaca, yang bukan hasil dilewati', () {
    final result = SearchResult.fromLine(
      '{"title":"T","webpage_url":"u","duration":61.4,'
      '"thumbnail":"http://i/x.jpg"}',
    )!;
    expect(result.duration, const Duration(seconds: 61));
    expect(result.thumbnailUrl, 'https://i/x.jpg');
    expect(SearchResult.fromLine('WARNING: x'), isNull);
    expect(SearchResult.fromLine('{"title":null}'), isNull);
    expect(searchArgs('-x').last, 'bilisearch10:-x');
  });

  testWidgets('hasil dipilih dan dikembalikan; gagal menawarkan browser', (
    tester,
  ) async {
    final searcher = FakeSearcher();
    final browsed = <String>[];
    String? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => picked = await Navigator.push<String>(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    SearchScreen(searcher: searcher, browse: browsed.add),
              ),
            ),
            child: const Text('buka'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();

    searcher.error = YtDlpException('Ditolak.', 'HTTP 412');
    await tester.enterText(find.byType(TextField), 'kucing lucu');
    await tester.tap(find.text('Cari'));
    await tester.pumpAndSettle();
    expect(find.text('Ditolak.'), findsOneWidget);
    await tester.tap(find.text('Cari di browser'));
    expect(
      browsed.single,
      'https://search.bilibili.com/all?keyword=kucing+lucu',
    );

    searcher.error = null;
    await tester.tap(find.text('Cari'));
    await tester.pumpAndSettle();
    expect(find.text('A - 1:15'), findsOneWidget);
    await tester.tap(find.text('Hasil satu'));
    await tester.pumpAndSettle();
    expect(picked, endsWith('BV1TtUdzGEH1'));
  });
}
