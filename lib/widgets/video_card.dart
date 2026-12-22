import 'package:material_ui/material_ui.dart';

import '../models/download_task.dart';
import '../models/video_info.dart';
import '../services/clip.dart';
import 'format.dart';
import 'part_list.dart';

typedef DownloadRequest = void Function(
  VideoInfo info,
  List<VideoPart> parts,
  Quality quality,
  Extras extras,
  String? section,
);

class VideoCard extends StatefulWidget {
  const VideoCard({
    super.key,
    required this.info,
    required this.onDownload,
    this.defaultHeight,
    this.downloaded = 0,
    this.codec = 'h264',
    this.onWatch,
  });

  final VideoInfo info;
  final DownloadRequest onDownload;
  final int? defaultHeight;

  /// Berapa video di sini yang sudah ada di riwayat.
  final int downloaded;

  /// Codec pilihan, untuk memperkirakan ukuran.
  final String codec;

  /// Null bila tidak bisa dipantau atau sudah dipantau.
  final VoidCallback? onWatch;

  @override
  State<VideoCard> createState() => _VideoCardState();
}

class _VideoCardState extends State<VideoCard> {
  late final List<Quality> _options = [
    if (widget.info.heights.isEmpty)
      const Quality.video()
    else
      for (final height in widget.info.heights) Quality.video(height),
    const Quality.audio(),
  ];
  late Quality _quality = _initialQuality();
  late Set<int> _selected = {for (final part in widget.info.parts) part.index};

  bool _subtitles = false;
  bool _danmaku = false;

  bool _clip = false;
  final _from = TextEditingController();
  final _to = TextEditingController();
  String? _clipError;

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  void _submit() {
    final info = widget.info;
    String? section;
    // Potongan hanya berlaku untuk satu video.
    if (_clip && _selected.length == 1) {
      try {
        section = parseSection(_from.text, _to.text);
      } on FormatException catch (e) {
        setState(() => _clipError = e.message);
        return;
      }
    }
    setState(() => _clipError = null);
    widget.onDownload(
      info,
      [
        for (final part in info.parts)
          if (_selected.contains(part.index)) part,
      ],
      _quality,
      // Waktu subtitle dan danmaku tidak cocok lagi dengan potongan.
      section == null ? (subtitles: _subtitles, danmaku: _danmaku) : noExtras,
      section,
    );
  }

  Quality _initialQuality() {
    final limit = widget.defaultHeight;
    return _options.firstWhere(
      (q) => limit == null || q.maxHeight == null || q.maxHeight! <= limit,
      orElse: () => _options.first,
    );
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    final textTheme = Theme.of(context).textTheme;
    final thumbnail = info.thumbnailUrl;
    final subtitle = [
      ?info.uploader,
      if (info.duration case final duration?) formatDuration(duration),
    ].join(' - ');

    // Entri koleksi adalah video lain dengan bitrate sendiri.
    final size = info.separate
        ? null
        : info.estimateBytes(
            [
              for (final part in info.parts)
                if (_selected.contains(part.index)) part,
            ],
            audioOnly: _quality.audioOnly,
            maxHeight: _quality.maxHeight,
            codec: widget.codec,
          );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 16,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 192,
                height: 108,
                child: thumbnail == null
                    ? const Icon(Icons.movie, size: 48)
                    : Image.network(
                        thumbnail,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.broken_image, size: 48),
                      ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Text(
                    info.title,
                    style: textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(subtitle, style: textTheme.bodyMedium),
                  if (widget.downloaded > 0)
                    Text(
                      info.parts.length == 1
                          ? 'Sudah pernah diunduh.'
                          : '${widget.downloaded} dari ${info.parts.length} '
                                'sudah pernah diunduh.',
                      style: textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  if (info.separate)
                    Text(
                      'Video multi-part diunduh semua part-nya.',
                      style: textTheme.bodySmall,
                    ),
                  if (info.parts.length > 1)
                    PartList(
                      parts: info.parts,
                      selected: _selected,
                      onChanged: (value) => setState(() => _selected = value),
                    ),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      DropdownButton<Quality>(
                        value: _quality,
                        items: [
                          for (final option in _options)
                            DropdownMenuItem(
                              value: option,
                              child: Text(option.label),
                            ),
                        ],
                        onChanged: (value) => setState(() => _quality = value!),
                      ),
                      if (size != null)
                        Text(
                          '± ${formatSize(size)}',
                          style: textTheme.bodySmall,
                        ),
                      FilterChip(
                        label: const Text('Subtitle'),
                        tooltip: 'File .srt; Bilibili mewajibkan login',
                        selected: _subtitles,
                        onSelected: (value) =>
                            setState(() => _subtitles = value),
                      ),
                      FilterChip(
                        label: const Text('Danmaku'),
                        tooltip: 'Komentar berjalan (.ass, tampil otomatis di VLC/MPV)',
                        selected: _danmaku,
                        onSelected: (value) => setState(() => _danmaku = value),
                      ),
                      if (_selected.length == 1)
                        FilterChip(
                          label: const Text('Potong'),
                          tooltip: 'Unduh sebagian rentang waktu saja',
                          selected: _clip,
                          onSelected: (value) => setState(() => _clip = value),
                        ),
                      if (widget.onWatch case final watch?)
                        OutlinedButton(
                          onPressed: watch,
                          child: const Text('Pantau'),
                        ),
                      FilledButton.icon(
                        onPressed: _selected.isEmpty ? null : _submit,
                        icon: const Icon(Icons.download),
                        label: const Text('Download'),
                      ),
                    ],
                  ),
                  if (_clip && _selected.length == 1)
                    Row(
                      spacing: 8,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final (label, controller) in [
                          ('Mulai', _from),
                          ('Selesai', _to),
                        ])
                          SizedBox(
                            width: 110,
                            child: TextField(
                              key: ValueKey(label),
                              controller: controller,
                              decoration: InputDecoration(
                                labelText: label,
                                hintText: 'm:dd',
                                isDense: true,
                              ),
                            ),
                          ),
                        if (_clipError case final error?)
                          Expanded(
                            child: Text(
                              error,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
