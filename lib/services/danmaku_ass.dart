import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;

const _width = 1920, _height = 1080, _fontSize = 48, _lane = 54;
const _scroll = 10.0, _fixed = 4.0;

final _entry = RegExp(r'<d p="([^"]*)">(.*?)</d>', dotAll: true);
final _entity = RegExp(r'&(#x?[0-9a-fA-F]+|amp|lt|gt|quot|apos);');

/// Mengubah file `.danmaku.xml` di sebelah [videoPath] menjadi `.ass` bernama
/// sama dengan videonya, sehingga pemutar memuatnya otomatis.
Future<void> convertDanmaku(String videoPath) async {
  final base = p.withoutExtension(videoPath);
  final source = File('$base.danmaku.xml');
  try {
    if (!await source.exists()) return;
    final xml = await source.readAsString(
      encoding: const Utf8Codec(allowMalformed: true),
    );
    await File('$base.ass').writeAsString(danmakuToAss(xml));
  } on FileSystemException {
    // Videonya sudah jadi; file XML tetap ada.
  }
}

String danmakuToAss(String xml) {
  final comments = <({double time, int mode, int color, String text})>[];
  for (final match in _entry.allMatches(xml)) {
    // p="waktu,mode,ukuran,warna,..."
    final fields = match[1]!.split(',');
    if (fields.length < 4) continue;
    final time = double.tryParse(fields[0]);
    final mode = int.tryParse(fields[1]);
    final color = int.tryParse(fields[3]);
    final text = _escape(_unescape(match[2]!));
    // Mode 7 ke atas adalah danmaku skrip/posisi khusus.
    if (time == null || mode == null || color == null || mode > 6) continue;
    if (text.isEmpty) continue;
    comments.add((time: time, mode: mode, color: color, text: text));
  }
  comments.sort((a, b) => a.time.compareTo(b.time));

  // Waktu tiap baris kosong lagi; komentar yang tidak muat dibuang agar
  // tidak saling menimpa.
  final rows = _height * 3 ~/ 4 ~/ _lane;
  final scrolling = List.filled(rows, 0.0);
  final top = List.filled(rows, 0.0);
  final bottom = List.filled(rows, 0.0);

  final out = StringBuffer(_header);
  for (final c in comments) {
    final fixed = c.mode == 4 || c.mode == 5;
    final lanes = switch (c.mode) {
      4 => bottom,
      5 => top,
      _ => scrolling,
    };
    final row = lanes.indexWhere((free) => free <= c.time);
    if (row < 0) continue;

    final textWidth = c.text.runes.fold(
      0,
      (sum, r) => sum + (r < 0x2E80 ? _fontSize ~/ 2 : _fontSize),
    );
    final String position;
    if (fixed) {
      lanes[row] = c.time + _fixed;
      final y = c.mode == 5 ? row * _lane : _height - (row + 1) * _lane;
      position = '\\an8\\pos(${_width ~/ 2},$y)';
    } else {
      // Baris dipakai lagi setelah ekor komentar masuk layar.
      lanes[row] = c.time + _scroll * (textWidth + 40) / (_width + textWidth);
      final y = row * _lane;
      position = '\\an7\\move($_width,$y,${-textWidth},$y)';
    }
    final color = c.color == 0xFFFFFF ? '' : '\\c&H${_bgr(c.color)}&';
    out.writeln(
      'Dialogue: 0,${_time(c.time)},'
      '${_time(c.time + (fixed ? _fixed : _scroll))},'
      'D,,0,0,0,,{$position$color}${c.text}',
    );
  }
  return out.toString();
}

const _header =
    '''
[Script Info]
ScriptType: v4.00+
PlayResX: $_width
PlayResY: $_height
WrapStyle: 2

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: D,Microsoft YaHei,$_fontSize,&H30FFFFFF,&H30FFFFFF,&H30000000,&H30000000,0,0,0,0,100,100,0,0,1,2,0,7,0,0,0,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
''';

String _unescape(String text) => text.replaceAllMapped(_entity, (m) {
  final name = m[1]!;
  if (!name.startsWith('#')) {
    return const {
      'amp': '&',
      'lt': '<',
      'gt': '>',
      'quot': '"',
      'apos': "'",
    }[name]!;
  }
  final code = name.startsWith('#x')
      ? int.tryParse(name.substring(2), radix: 16)
      : int.tryParse(name.substring(1));
  return code == null || code > 0x10FFFF ? m[0]! : String.fromCharCode(code);
});

/// Teks komentar tidak boleh menjadi perintah ASS atau baris baru.
String _escape(String text) => text
    .replaceAll('\\', '＼')
    .replaceAll('{', '｛')
    .replaceAll('}', '｝')
    .replaceAll(RegExp(r'[\r\n]+'), ' ')
    .trim();

/// ASS menulis warna terbalik: biru, hijau, merah.
String _bgr(int rgb) {
  final r = (rgb >> 16) & 0xFF, g = (rgb >> 8) & 0xFF, b = rgb & 0xFF;
  return ((b << 16) | (g << 8) | r)
      .toRadixString(16)
      .padLeft(6, '0')
      .toUpperCase();
}

String _time(double seconds) {
  final cs = max(0, (seconds * 100).round());
  String two(int n) => '$n'.padLeft(2, '0');
  return '${cs ~/ 360000}:${two(cs ~/ 6000 % 60)}:'
      '${two(cs ~/ 100 % 60)}.${two(cs % 100)}';
}
