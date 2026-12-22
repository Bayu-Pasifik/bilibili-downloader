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
}
