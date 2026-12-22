import 'dart:io';

import 'package:path/path.dart' as p;

/// Mencari .exe: path manual, lalu folder bin/ di sebelah aplikasi, lalu PATH.
class BinaryLocator {
  BinaryLocator({
    String? appDir,
    String? pathVariable,
    String? localAppData,
    bool Function(String path)? exists,
  }) : _appDir = appDir ?? p.dirname(Platform.resolvedExecutable),
       _pathVariable = pathVariable ?? Platform.environment['PATH'] ?? '',
       _localAppData = localAppData ?? Platform.environment['LOCALAPPDATA'],
       _exists = exists ?? ((path) => File(path).existsSync());

  final String _appDir;
  final String _pathVariable;
  final String? _localAppData;
  final bool Function(String path) _exists;

  String? find(String name, {String? manualPath}) {
    // Path manual yang salah tidak boleh diam-diam diganti binary lain.
    if (manualPath != null && manualPath.isNotEmpty) {
      return _exists(manualPath) ? manualPath : null;
    }
    final file = '$name.exe';
    final directories = [
      p.join(_appDir, 'bin'),
      for (final entry in _pathVariable.split(';'))
        if (entry.trim().isNotEmpty) entry.trim().replaceAll('"', ''),
      if (_localAppData case final data?)
        p.join(data, 'Microsoft', 'WinGet', 'Links'),
    ];
    for (final directory in directories) {
      final candidate = p.join(directory, file);
      if (_exists(candidate)) return candidate;
    }
    return null;
  }
}
