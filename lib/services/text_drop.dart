import 'package:flutter/services.dart';

/// Teks yang diseret ke jendela, dikirim oleh windows/runner/text_drop.cpp.
const dropChannel = MethodChannel('bilibili/drop');

void listenForDrops(void Function(String text)? onText) =>
    dropChannel.setMethodCallHandler(
      onText == null
          ? null
          : (call) async {
              final text = call.arguments;
              if (call.method == 'drop' && text is String) onText(text);
            },
    );
