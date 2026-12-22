import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Hitung mundur sebelum PC dimatikan; mengembalikan true bila tidak dibatalkan.
class PowerOffDialog extends StatefulWidget {
  const PowerOffDialog({super.key, this.seconds = 60});

  final int seconds;

  @override
  State<PowerOffDialog> createState() => _PowerOffDialogState();
}

class _PowerOffDialogState extends State<PowerOffDialog> {
  late int _left = widget.seconds;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _left--);
      if (_left <= 0) {
        timer.cancel();
        Navigator.pop(context, true);
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Semua download selesai'),
      content: Text('PC dimatikan dalam $_left detik.'),
      actions: [
        FilledButton(
          onPressed: () {
            // Tanpa ini timer masih bisa menutup layar di bawah dialog
            // selama animasi tutup.
            _timer.cancel();
            Navigator.pop(context, false);
          },
          child: const Text('Jangan matikan'),
        ),
      ],
    );
  }
}
