import 'package:bilibili_downloader/main.dart';
import 'package:bilibili_downloader/services/ytdlp_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

Future<void> analyze(WidgetTester tester, String input) async {
  await tester.enterText(find.byType(TextField), input);
  await tester.tap(find.text('Analisis'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('menampilkan layar awal', (tester) async {
    await tester.pumpWidget(BiliApp(analyzer: FakeAnalyzer()));

    expect(find.text('Bilibili Downloader'), findsOneWidget);
    expect(find.text('Tempel link Bilibili untuk mulai.'), findsOneWidget);
  });

  testWidgets('menampilkan hasil analisis dan kualitas', (tester) async {
    await tester.pumpWidget(BiliApp(analyzer: FakeAnalyzer(sampleInfo)));
    await analyze(tester, 'BV1TtUdzGEH1');

    expect(find.text('Judul contoh'), findsOneWidget);
    expect(find.text('Pengunggah - 12:34'), findsOneWidget);
    expect(find.text('1080p'), findsOneWidget);
  });

  testWidgets('menolak link tidak valid', (tester) async {
    await tester.pumpWidget(BiliApp(analyzer: FakeAnalyzer()));
    await analyze(tester, 'https://youtube.com/x');

    expect(find.textContaining('Masukkan link video'), findsOneWidget);
  });

  testWidgets('menampilkan error analisis', (tester) async {
    await tester.pumpWidget(
      BiliApp(analyzer: FakeAnalyzer(null, YtDlpException('Video dibatasi.'))),
    );
    await analyze(tester, 'BV1TtUdzGEH1');

    expect(find.text('Video dibatasi.'), findsOneWidget);
  });
}
