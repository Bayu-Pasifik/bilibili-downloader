import 'dart:io';

Future<void> powerOff() => Process.run('shutdown', ['/s', '/t', '0']);
