import 'package:bilibili_downloader/models/download_task.dart';
import 'package:bilibili_downloader/models/video_info.dart';
import 'package:bilibili_downloader/services/clip.dart';
import 'package:bilibili_downloader/widgets/video_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const info = VideoInfo(
  id: 'BV1',
  title: 'Multi',
  heights: [720],
  parts: [
    VideoPart(index: 1, title: 'P1', url: 'https://x/1'),
    VideoPart(index: 2, title: 'P2', url: 'https://x/2'),
  ],
);

void main() {
  test('rentang waktu dibaca dalam detik', () {
    expect(parseSection('', ''), isNull);
    expect(parseSection('1:30', '1:02:03'), '90-3723');
    expect(parseSection('10', ''), '10-inf');
    for (final (from, to) in [('2:00', '1:00'), ('a', ''), ('1:75', '')]) {
      expect(() => parseSection(from, to), throwsFormatException);
    }
  });

  testWidgets('hanya part yang dicentang yang diunduh', (tester) async {
    List<VideoPart>? requested;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VideoCard(
            info: info,
            onDownload: (_, parts, _, _, _) => requested = parts,
          ),
        ),
      ),
    );

    await tester.tap(find.widgetWithText(FilterChip, 'P1'));
    await tester.pump();
    await tester.tap(find.text('Download'));
    expect(requested!.map((p) => p.index), [2]);

    // Tanpa part terpilih tombol nonaktif.
    await tester.tap(find.widgetWithText(FilterChip, 'P2'));
    await tester.pump();
    requested = null;
    await tester.tap(find.text('Download'));
    expect(requested, isNull);
  });

  testWidgets('pilihan subtitle dan danmaku diteruskan', (tester) async {
    Extras? requested;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VideoCard(
            info: info,
            onDownload: (_, _, _, extras, _) => requested = extras,
          ),
        ),
      ),
    );
    await tester.tap(find.widgetWithText(FilterChip, 'Danmaku'));
    await tester.pump();
    await tester.tap(find.text('Download'));
    expect(requested, (subtitles: false, danmaku: true));
  });
}
