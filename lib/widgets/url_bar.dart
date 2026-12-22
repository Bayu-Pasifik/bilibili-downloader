import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class UrlBar extends StatefulWidget {
  const UrlBar({super.key, required this.loading, required this.onSubmit});

  final bool loading;
  final ValueChanged<String> onSubmit;

  @override
  State<UrlBar> createState() => _UrlBarState();
}

class _UrlBarState extends State<UrlBar> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final value = data?.text?.trim();
    if (value != null && value.isNotEmpty && mounted) _text.text = value;
  }

  void _submit() => widget.onSubmit(_text.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: TextField(
            controller: _text,
            // Beberapa link boleh berbaris; Enter tetap menganalisis.
            minLines: 1,
            maxLines: 4,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              hintText: 'Tempel satu atau beberapa link Bilibili di sini...',
              isDense: true,
            ),
            onSubmitted: (_) => _submit(),
          ),
        ),
        OutlinedButton(onPressed: _paste, child: const Text('Tempel')),
        FilledButton(
          onPressed: widget.loading ? null : _submit,
          child: const Text('Analisis'),
        ),
      ],
    );
  }
}
