import 'dart:async';

import 'package:bilibili_downloader/models/download_task.dart';
import 'package:bilibili_downloader/models/video_info.dart';
import 'package:bilibili_downloader/services/progress_parser.dart';
import 'package:bilibili_downloader/services/ytdlp_service.dart';

class FakeAnalyzer implements Analyzer {
  FakeAnalyzer([this.info, this.error]);

  final VideoInfo? info;
  final YtDlpException? error;

  @override
  Future<VideoInfo> analyze(String url) async {
    if (error case final e?) throw e;
    return info!;
  }
}

const sampleInfo = VideoInfo(
  id: 'BV1',
  title: 'Judul contoh',
  uploader: 'Pengunggah',
  duration: Duration(minutes: 12, seconds: 34),
  heights: [1080, 720],
  parts: [VideoPart(index: 1, title: 'Judul contoh', url: 'https://x/1')],
);

class FakeHandle implements DownloadHandle {
  FakeHandle(this.task, this.emit);

  final DownloadTask task;
  final void Function(OutputEvent) emit;
  final completer = Completer<String>();

  @override
  Future<String> get result => completer.future;

  @override
  Future<void> cancel() async =>
      completer.completeError(YtDlpException('Dibatalkan.'));
}

class FakeDownloader implements Downloader {
  final handles = <FakeHandle>[];

  @override
  DownloadHandle start(DownloadTask task, void Function(OutputEvent) onEvent) {
    final handle = FakeHandle(task, onEvent);
    handles.add(handle);
    return handle;
  }
}
