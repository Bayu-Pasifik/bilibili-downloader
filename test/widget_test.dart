import 'package:bilibili_downloader/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('menampilkan layar awal', (tester) async {
    await tester.pumpWidget(const BiliApp());

    expect(find.text('Bilibili Downloader'), findsOneWidget);
    expect(find.text('Tempel link Bilibili untuk mulai.'), findsOneWidget);
  });
}
