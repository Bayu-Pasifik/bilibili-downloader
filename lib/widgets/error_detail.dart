import 'package:material_ui/material_ui.dart';

/// Menampilkan log asli yt-dlp.
void showErrorDetail(BuildContext context, String detail) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Detail error'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(child: SelectableText(detail)),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );
}
