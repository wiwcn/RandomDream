import 'dart:io';

import 'inference_backend.dart';

/// Download source. ModelScope (魔搭社区) is the default because it is
/// operated in mainland China and reachable without a proxy.
enum MarketSource { modelScope, hfMirror }

extension MarketSourceX on MarketSource {
  String get id => this == MarketSource.modelScope ? 'modelscope' : 'hf_mirror';
  String get label =>
      this == MarketSource.modelScope ? '魔搭 ModelScope' : 'HF-Mirror 镜像';
  String get shortLabel => this == MarketSource.modelScope ? '魔搭' : '镜像';

  static MarketSource fromId(String? id) =>
      id == 'hf_mirror' ? MarketSource.hfMirror : MarketSource.modelScope;

  String resolveBaseUrl(String repoId) {
    switch (this) {
      case MarketSource.modelScope:
        return 'https://www.modelscope.cn/models/$repoId/resolve/master/';
      case MarketSource.hfMirror:
        return 'https://hf-mirror.com/$repoId/resolve/main/';
    }
  }

  String homepage(String repoId) {
    switch (this) {
      case MarketSource.modelScope:
        return 'https://www.modelscope.cn/models/$repoId';
      case MarketSource.hfMirror:
        return 'https://hf-mirror.com/$repoId';
    }
  }
}

class MarketFile {
  final String path;
  final int size;

  const MarketFile({required this.path, required this.size});

  String encodedPath() => path.split('/').map(Uri.encodeComponent).join('/');
}

/// A downloadable model package in the in-app market.
class MarketModel {
  final String id;
  final String name;
  final String description;
  final String repoId;
  final String pathPrefix;
  final List<MarketFile> files;
  final MarketSource source;
  final InferenceBackend backend;
  final String license;
  final List<String> tags;
  final bool curated;

  const MarketModel({
    required this.id,
    required this.name,
    required this.description,
    required this.repoId,
    required this.pathPrefix,
    required this.files,
    required this.source,
    required this.backend,
    required this.license,
    required this.tags,
    this.curated = true,
  });

  int get totalSize => files.fold(0, (sum, file) => sum + file.size);

  String get sizeLabel {
    final mb = totalSize / (1024 * 1024);
    if (mb >= 1024) return '${(mb / 1024).toStringAsFixed(2)} GB';
    return '${mb.toStringAsFixed(0)} MB';
  }

  String get homepage => source.homepage(repoId);

  String downloadUrl(MarketFile file) =>
      '${source.resolveBaseUrl(repoId)}${file.encodedPath()}';

  /// Files that must exist for the package to count as installed.
  bool isInstalledAt(String directory) {
    for (final file in files) {
      final target = File('$directory/${file.path}');
      if (!target.existsSync()) return false;
      if (file.size > 0 && target.lengthSync() != file.size) return false;
    }
    return true;
  }
}

/// Curated packages. All entries point to real MNN-hosted repositories on
/// ModelScope; no placeholder URLs are used.
class MarketCatalog {
  static const String _sd15Repo = 'MNN/stable-diffusion-v1-5-mnn';

  static const List<MarketFile> _cpuFiles = <MarketFile>[
    MarketFile(path: 'general/alphas.txt', size: 6999),
    MarketFile(path: 'general/merges.txt', size: 524619),
    MarketFile(path: 'general/vocab.json', size: 1059962),
    MarketFile(path: 'general/text_encoder.mnn', size: 249944),
    MarketFile(path: 'general/text_encoder.mnn.weight', size: 238120368),
    MarketFile(path: 'general/unet.mnn', size: 1353144),
    MarketFile(path: 'general/unet.mnn.weight', size: 863650252),
    MarketFile(path: 'general/vae_decoder.mnn', size: 183960),
    MarketFile(path: 'general/vae_decoder.mnn.weight', size: 49639636),
  ];

  static const List<MarketFile> _openClFiles = <MarketFile>[
    MarketFile(path: 'opencl/alphas.txt', size: 6999),
    MarketFile(path: 'opencl/merges.txt', size: 524619),
    MarketFile(path: 'opencl/vocab.json', size: 1059962),
    MarketFile(path: 'opencl/text_encoder.mnn', size: 249944),
    MarketFile(path: 'opencl/text_encoder.mnn.weight', size: 238120368),
    MarketFile(path: 'opencl/unet.mnn', size: 1248536),
    MarketFile(path: 'opencl/unet.mnn.weight', size: 863262988),
    MarketFile(path: 'opencl/vae_decoder.mnn', size: 128248),
    MarketFile(path: 'opencl/vae_decoder.mnn.weight', size: 49639112),
  ];

  static List<MarketModel> curated() => <MarketModel>[
        const MarketModel(
          id: 'sd15-cpu-mnn',
          name: 'SD 1.5 · CPU 通用量化包',
          description: 'MNN 官方 8bit 量化，ARM NEON 通用后端。'
              '适合骁龙 855 / 麒麟 980 / 天玑 800 等无 NPU 加速路径的设备。',
          repoId: _sd15Repo,
          pathPrefix: 'general/',
          files: _cpuFiles,
          source: MarketSource.modelScope,
          backend: InferenceBackend.mnnCpu,
          license: 'Apache-2.0',
          tags: <String>['通用', 'CPU', '1.1 GB'],
        ),
        const MarketModel(
          id: 'sd15-opencl-mnn',
          name: 'SD 1.5 · GPU / OpenCL 包',
          description: 'MNN 官方为 OpenCL 后端优化的 8bit 量化版本。'
              '在支持 Vulkan / OpenCL 的设备上速度更快。',
          repoId: _sd15Repo,
          pathPrefix: 'opencl/',
          files: _openClFiles,
          source: MarketSource.modelScope,
          backend: InferenceBackend.mnnGpu,
          license: 'Apache-2.0',
          tags: <String>['GPU', 'OpenCL', '1.1 GB'],
        ),
      ];
}
