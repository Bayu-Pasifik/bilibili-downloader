import 'package:flutter/services.dart';

/// Diterapkan oleh windows/runner/tray.cpp; di tempat lain tidak berefek.
const windowChannel = OptionalMethodChannel('bilibili/window');

Future<void> setMinimizeToTray(bool enabled) =>
    windowChannel.invokeMethod<void>('setTray', enabled);

/// Progress keseluruhan di ikon taskbar; null menghilangkannya.
Future<bool?> setTaskbarProgress(double? fraction) =>
    windowChannel.invokeMethod<bool>('setProgress', fraction ?? -1.0);
