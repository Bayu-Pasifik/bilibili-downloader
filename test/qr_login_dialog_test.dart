import 'dart:io';

import 'package:bilibili_downloader/services/bili_login.dart';
import 'package:bilibili_downloader/widgets/qr_login_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeLogin extends BiliLogin {
  final states = [LoginState.scanned, LoginState.done];

  @override
  Future<LoginCode> create() async => (url: 'https://x/scan', key: 'k');

  @override
  Future<LoginPoll> poll(String key) async =>
      (state: states.removeAt(0), cookies: [Cookie('SESSDATA', 'rahasia')]);
}

void main() {
  testWidgets('dialog menutup dengan cookies setelah dipindai', (tester) async {
    List<Cookie>? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await showDialog<List<Cookie>>(
              context: context,
              builder: (_) => QrLoginDialog(login: _FakeLogin()),
            ),
            child: const Text('buka'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.textContaining('Sudah dipindai'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(result!.single.value, 'rahasia');
  });
}
