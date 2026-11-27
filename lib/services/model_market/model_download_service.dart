import 'dart:io';

import '../../data/models/market_model.dart';

class DownloadProgress {
  final String modelId;
  final String fileName;
  final int fileIndex;
  final int fileCount;
  final int downloadedBytes;
  final int totalBytes;

  const DownloadProgress({
    required this.modelId,
    required this.fileName,
    required this.fileIndex,
    required this.fileCount,
    required this.downloadedBytes,
    required this.totalBytes,
  });

  double get percent => totalBytes <= 0
      ? 0
      : (downloadedBytes / totalBytes).clamp(0.0, 1.0).toDouble();
}

/// Resumable, sequential model downloader.
///
/// Each file is written to a `.part` sidecar first; a Range request resumes
/// from its length. This matters for 1 GB+ model packages on mobile networks.
class ModelDownloadService {
  HttpClient? _client;
  bool _cancelled = false;

  void cancel() {
    _cancelled = true;
    _client?.close(force: true);
  }

  Future<void> download(
    MarketModel model, {
    required String modelsRoot,
    required void Function(DownloadProgress) onProgress,
  }) async {
    _cancelled = false;
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    _client = client;
    final directory = Directory('$modelsRoot/${model.id}');
    if (!directory.existsSync()) {
      await directory.create(recursive: true);
    }

    try {
    for (var index = 0; index < model.files.length; index++) {
      if (_cancelled) throw const DownloadCancelled();
      final file = model.files[index];
      final target = File('${directory.path}/${file.path}');
      await target.parent.create(recursive: true);

      if (target.existsSync() &&
          (file.size <= 0 || target.lengthSync() == file.size)) {
        onProgress(DownloadProgress(
          modelId: model.id,
          fileName: file.path.split('/').last,
          fileIndex: index + 1,
          fileCount: model.files.length,
          downloadedBytes: file.size,
          totalBytes: model.totalSize,
        ));
        continue;
      }

      final part = File('${target.path}.part');
      var start = part.existsSync() ? part.lengthSync() : 0;
      if (file.size > 0 && start >= file.size) {
        await part.rename(target.path);
        continue;
      }

      final request = await client.getUrl(Uri.parse(model.downloadUrl(file)))
        ..followRedirects = true
        ..maxRedirects = 10;
      if (start > 0) {
        request.headers.add('Range', 'bytes=$start-');
      }
      final response = await request.close().timeout(const Duration(seconds: 30));

      // A 206 means the server honoured Range; a 200 means restart from zero.
      if (response.statusCode == 200 && start > 0) {
        await part.delete();
        start = 0;
      } else if (response.statusCode != 200 && response.statusCode != 206) {
        throw StateError('下载失败 HTTP ${response.statusCode}: ${file.path}');
      }

      final sink = part.openWrite(mode: FileMode.append);
      var downloaded = start;
      var sinkClosed = false;
      try {
        await for (final chunk in response) {
          if (_cancelled) {
            await sink.close();
            sinkClosed = true;
            throw const DownloadCancelled();
          }
          sink.add(chunk);
          downloaded += chunk.length;
          onProgress(DownloadProgress(
            modelId: model.id,
            fileName: file.path.split('/').last,
            fileIndex: index + 1,
            fileCount: model.files.length,
            downloadedBytes: downloaded - start + _completedBytes(model, index),
            totalBytes: model.totalSize,
          ));
        }
      } finally {
        if (!sinkClosed) await sink.close();
      }

      final actual = part.lengthSync();
      if (file.size > 0 && actual != file.size) {
        throw StateError(
          '文件校验失败 ${file.path}：期望 ${file.size} 字节，实际 $actual 字节',
        );
      }
      await part.rename(target.path);
    }
    } finally {
      client.close();
      _client = null;
    }
  }

  static int _completedBytes(MarketModel model, int currentIndex) {
    var total = 0;
    for (var i = 0; i < currentIndex; i++) {
      total += model.files[i].size;
    }
    return total;
  }
}

class DownloadCancelled implements Exception {
  const DownloadCancelled();

  @override
  String toString() => '下载已取消';
}
