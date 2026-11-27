import 'dart:convert';
import 'dart:io';

import '../../data/models/inference_backend.dart';
import '../../data/models/market_model.dart';

/// Resolves a remote model repository into a [MarketModel].
/// Both sources are reachable from mainland China without a proxy.
class MarketCatalogService {
  Future<MarketModel> resolveRepo({
    required String repoId,
    required MarketSource source,
    String pathPrefix = '',
    String? displayName,
    InferenceBackend backend = InferenceBackend.mnnCpu,
  }) async {
    final files = source == MarketSource.modelScope
        ? await _modelScopeFiles(repoId, pathPrefix)
        : await _hfMirrorFiles(repoId, pathPrefix);
    if (files.isEmpty) {
      throw StateError('仓库中没有找到可下载文件：$repoId');
    }
    final normalizedPrefix = pathPrefix.replaceAll(RegExp(r'^/|/$'), '');
    return MarketModel(
      id: '${source.id}_${repoId}_$normalizedPrefix'
          .replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_'),
      name: displayName ?? repoId.split('/').last,
      description: '来自 ${source.label} 的自定义模型仓库：$repoId',
      repoId: repoId,
      pathPrefix: pathPrefix,
      files: files,
      source: source,
      backend: backend,
      license: '以仓库声明为准',
      tags: <String>[source.shortLabel, '自定义'],
      curated: false,
    );
  }

  Future<List<MarketFile>> _modelScopeFiles(
      String repoId, String pathPrefix) async {
    final uri = Uri.https(
      'www.modelscope.cn',
      '/api/v1/models/$repoId/repo/files',
      <String, String>{'Revision': 'master', 'Recursive': 'true'},
    );
    final body = await _get(uri);
    final json = jsonDecode(body) as Map<String, dynamic>;
    final data = json['Data'] as Map<String, dynamic>?;
    final rawFiles = data?['Files'] as List<dynamic>? ?? <dynamic>[];
    return rawFiles
        .whereType<Map<String, dynamic>>()
        .where((f) => f['Type'] == 'blob')
        .where((f) {
          final path = f['Path'] as String? ?? '';
          return path.startsWith(pathPrefix) &&
              !path.endsWith('.gitattributes') &&
              !path.endsWith('README.md');
        })
        .map((f) => MarketFile(
              path: f['Path'] as String,
              size: (f['Size'] as num?)?.toInt() ?? 0,
            ))
        .toList();
  }

  Future<List<MarketFile>> _hfMirrorFiles(
      String repoId, String pathPrefix) async {
    final uri = Uri.https('hf-mirror.com', '/api/models/$repoId');
    final body = await _get(uri);
    final json = jsonDecode(body) as Map<String, dynamic>;
    final siblings = json['siblings'] as List<dynamic>? ?? <dynamic>[];
    return siblings
        .whereType<Map<String, dynamic>>()
        .map((s) => s['rfilename'] as String? ?? '')
        .where((path) =>
            path.startsWith(pathPrefix) &&
            !path.endsWith('.gitattributes') &&
            !path.endsWith('README.md'))
        .map((path) => MarketFile(path: path, size: 0))
        .toList();
  }

  Future<String> _get(Uri uri) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 8);
    try {
      final request = await client.getUrl(uri)
        ..followRedirects = true
        ..maxRedirects = 10;
      final response = await request.close().timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw StateError('仓库查询失败：HTTP ${response.statusCode}');
      }
      return await utf8.decoder.bind(response).join();
    } finally {
      client.close();
    }
  }
}
