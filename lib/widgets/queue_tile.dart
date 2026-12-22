import 'package:material_ui/material_ui.dart';

import '../controllers/queue_controller.dart';
import '../models/download_task.dart';
import 'error_detail.dart';
import 'format.dart';

class QueueTile extends StatelessWidget {
  const QueueTile({
    super.key,
    required this.task,
    required this.onCancel,
    required this.onPause,
    required this.onRetry,
    required this.onOpenFolder,
    required this.onOpenFile,
    required this.onRemove,
    this.onMoveUp,
    this.onMoveDown,
  });

  final DownloadTask task;
  final VoidCallback onCancel;
  final VoidCallback onPause;
  final VoidCallback onRetry;
  final VoidCallback onOpenFolder;
  final VoidCallback onOpenFile;
  final VoidCallback onRemove;

  /// Null bila tidak bisa dipindah ke arah itu.
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;

  String get _statusText => switch (task.status) {
    DownloadStatus.queued =>
      task.waiting
          ? 'Koneksi terganggu, mencoba lagi '
                '(${task.attempts}/${QueueController.maxAttempts})...'
          : 'Menunggu giliran',
    DownloadStatus.downloading => [
      if (task.part case final part? when (task.partCount ?? 1) > 1)
        'Part $part/${task.partCount}',
      if (!task.quality.audioOnly) task.stream == 1 ? 'Video' : 'Audio',
      if (task.percent case final percent?) '${(percent * 100).floor()}%',
      if (task.speed case final speed?) formatSpeed(speed),
      if (task.eta case final eta?) 'sisa ${formatDuration(eta)}',
    ].join('  '),
    DownloadStatus.merging => 'Menggabungkan...',
    DownloadStatus.paused => 'Dijeda',
    DownloadStatus.done => 'Selesai',
    DownloadStatus.failed => 'Gagal: ${task.errorMessage}',
    DownloadStatus.cancelled => 'Dibatalkan',
  };

  @override
  Widget build(BuildContext context) {
    final detail = task.errorDetail;
    return Card(
      child: ListTile(
        title: Text(
          '${task.title} (${task.quality.label})',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            if (task.isActive)
              LinearProgressIndicator(
                value: task.status == DownloadStatus.merging
                    ? null
                    : task.percent,
              ),
            Text(_statusText),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (task.status == DownloadStatus.queued &&
                (onMoveUp != null || onMoveDown != null)) ...[
              IconButton(
                tooltip: 'Naikkan giliran',
                icon: const Icon(Icons.arrow_upward),
                onPressed: onMoveUp,
              ),
              IconButton(
                tooltip: 'Turunkan giliran',
                icon: const Icon(Icons.arrow_downward),
                onPressed: onMoveDown,
              ),
            ],
            ...switch (task.status) {
              DownloadStatus.queued ||
              DownloadStatus.downloading ||
              DownloadStatus.merging => [
                TextButton(onPressed: onPause, child: const Text('Jeda')),
                TextButton(onPressed: onCancel, child: const Text('Batal')),
              ],
              DownloadStatus.paused => [
                TextButton(onPressed: onRetry, child: const Text('Lanjutkan')),
                TextButton(onPressed: onCancel, child: const Text('Batal')),
              ],
              DownloadStatus.done => [
                TextButton(onPressed: onOpenFile, child: const Text('Buka')),
                TextButton(
                  onPressed: onOpenFolder,
                  child: const Text('Buka folder'),
                ),
              ],
              DownloadStatus.failed || DownloadStatus.cancelled => [
                if (detail != null && detail.isNotEmpty)
                  TextButton(
                    onPressed: () => showErrorDetail(context, detail),
                    child: const Text('Detail'),
                  ),
                TextButton(onPressed: onRetry, child: const Text('Ulangi')),
              ],
            },
            if (!task.isActive && task.status != DownloadStatus.queued)
              IconButton(
                tooltip: 'Hapus dari antrean',
                icon: const Icon(Icons.close),
                onPressed: onRemove,
              ),
          ],
        ),
      ),
    );
  }
}
