import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import '../services/bili_login.dart';

/// Menampilkan QR dan menunggu dipindai. Hasilnya cookies, atau null bila
/// ditutup.
class QrLoginDialog extends StatefulWidget {
  const QrLoginDialog({
    super.key,
    required this.login,
    this.interval = const Duration(seconds: 2),
  });

  final BiliLogin login;
  final Duration interval;

  @override
  State<QrLoginDialog> createState() => _QrLoginDialogState();
}

class _QrLoginDialogState extends State<QrLoginDialog> {
  QrImage? _image;
  String _status = 'Menyiapkan QR...';
  bool _retry = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() {
      _retry = false;
      _image = null;
      _status = 'Menyiapkan QR...';
    });
    try {
      final code = await widget.login.create();
      if (!mounted) return;
      setState(() {
        _image = QrImage(QrCode(payload: QrPayload.fromString(code.url)));
        _status = 'Pindai dengan aplikasi Bilibili di ponsel.';
      });
      _wait(code.key);
    } on LoginException catch (e) {
      _stop(e.message);
    }
  }

  void _wait(String key) => _timer = Timer(widget.interval, () async {
    try {
      final result = await widget.login.poll(key);
      if (!mounted) return;
      switch (result.state) {
        case LoginState.done:
          Navigator.pop(context, result.cookies);
          return;
        case LoginState.expired:
          _stop('QR kedaluwarsa.');
          return;
        case LoginState.scanned:
          setState(() => _status = 'Sudah dipindai. Konfirmasi di ponsel.');
        case LoginState.waiting:
      }
      _wait(key);
    } on LoginException catch (e) {
      _stop(e.message);
    }
  });

  void _stop(String message) {
    if (!mounted) return;
    setState(() {
      _image = null;
      _status = message;
      _retry = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Login Bilibili'),
      content: SizedBox(
        width: 280,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            SizedBox.square(
              dimension: 240,
              child: _image == null
                  ? Center(
                      child: _retry
                          ? OutlinedButton(
                              onPressed: _start,
                              child: const Text('Buat QR baru'),
                            )
                          : const CircularProgressIndicator(),
                    )
                  : CustomPaint(painter: _QrPainter(_image!)),
            ),
            Text(_status, textAlign: TextAlign.center),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Tutup'),
        ),
      ],
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.image);

  final QrImage image;

  @override
  void paint(Canvas canvas, Size size) {
    // Pemindai butuh latar putih dan pinggiran kosong.
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final cell = size.width / (image.moduleCount + 8);
    final black = Paint()..color = Colors.black;
    for (var row = 0; row < image.moduleCount; row++) {
      for (var col = 0; col < image.moduleCount; col++) {
        if (!image.isDark(row, col)) continue;
        canvas.drawRect(
          Rect.fromLTWH((col + 4) * cell, (row + 4) * cell, cell, cell),
          black,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.image != image;
}

/// Menyimpan hasil login. Isinya sesi akun, jadi hanya di folder data aplikasi.
Future<void> saveCookies(File file, List<Cookie> cookies) async {
  await file.parent.create(recursive: true);
  await file.writeAsString(cookiesText(cookies));
}
