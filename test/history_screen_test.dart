import 'package:bilibili_downloader/controllers/history_controller.dart';
import 'package:bilibili_downloader/models/history_entry.dart';
import 'package:bilibili_downloader/screens/history_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('riwayat bisa dicari', (tester) async {
    final history = HistoryController(
      entries: [
        for (final title in ['Kucing lucu', 'Anjing 狗'])
          HistoryEntry(
            title: title,
            filePath: 'x/$title.mp4',
            quality: '360p',
            finishedAt: DateTime(2026),
          ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(home: HistoryScreen(controller: history)),
    );
    await tester.enterText(find.byType(TextField), 'KUCING');
    await tester.pump();
    expect(find.text('Kucing lucu'), findsOneWidget);
    expect(find.text('Anjing 狗'), findsNothing);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.text('Tidak ada yang cocok.'), findsOneWidget);
  });

  testWidgets('unduh lagi mengembalikan link sumber', (tester) async {
    final history = HistoryController(
      entries: [
        HistoryEntry(
          title: 'A',
          filePath: 'x/a.mp4',
          quality: '360p',
          finishedAt: DateTime(2026),
          url: 'https://www.bilibili.com/video/BV1TtUdzGEH1?p=2',
        ),
      ],
    );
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
                    HistoryScreen(controller: history, browse: browsed.add),
              ),
            ),
            child: const Text('buka'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Buka halaman video'));
    await tester.tap(find.byTooltip('Unduh lagi'));
    await tester.pumpAndSettle();
    expect(browsed.single, endsWith('?p=2'));
    expect(picked, browsed.single);
  });
}
