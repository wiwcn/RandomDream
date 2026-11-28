import 'dart:io';

import 'inference_backend.dart';

/// Download source. ModelScope (魔搭社区) is the default because it is
/// operated in mainland China and reachable without a proxy; HF-Mirror serves
/// the same repositories when ModelScope does not host them.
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

  /// Group header in the model list, e.g. `SD 1.5 · NPU`.
  final String family;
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
    this.family = 'SD 1.5',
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

/// Curated packages. Every entry points at a real repository and carries the
/// exact byte count of the file it downloads, so the market can show the real
/// size and verify a resumed download.
///
/// - `MNN/*` — MNN's official SD 1.5 conversion (CPU / OpenCL, per-file layout).
/// - `xororz/*` — the packages Local Dream ships: SD 1.5 QNN (Hexagon V68+),
///   SD 1.5 MNN zips, SDXL QNN (8 Gen 3+), Anima Turbo QNN (8 Gen 3+).
class MarketCatalog {
  static const String _mnnRepo = 'MNN/stable-diffusion-v1-5-mnn';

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

  /// taobao-mnn / aibroapp publish the same SD 1.5 weights in a flat layout
  /// (no `general/` subdirectory). The native resolver accepts either shape.
  static const List<MarketFile> _flatGeneralFiles = <MarketFile>[
    MarketFile(path: 'alphas.txt', size: 6999),
    MarketFile(path: 'merges.txt', size: 524619),
    MarketFile(path: 'vocab.json', size: 1059962),
    MarketFile(path: 'text_encoder.mnn', size: 249944),
    MarketFile(path: 'text_encoder.mnn.weight', size: 238120368),
    MarketFile(path: 'unet.mnn', size: 1353144),
    MarketFile(path: 'unet.mnn.weight', size: 863650252),
    MarketFile(path: 'vae_decoder.mnn', size: 183960),
    MarketFile(path: 'vae_decoder.mnn.weight', size: 49639636),
  ];

  /// GPU-optimised flat package: same weights, smaller unet/vae graph files.
  static const List<MarketFile> _flatGpuFiles = <MarketFile>[
    MarketFile(path: 'alphas.txt', size: 6999),
    MarketFile(path: 'merges.txt', size: 524619),
    MarketFile(path: 'vocab.json', size: 1059962),
    MarketFile(path: 'text_encoder.mnn', size: 249944),
    MarketFile(path: 'text_encoder.mnn.weight', size: 238120368),
    MarketFile(path: 'unet.mnn', size: 1014504),
    MarketFile(path: 'unet.mnn.weight', size: 863650252),
    MarketFile(path: 'vae_decoder.mnn', size: 163528),
    MarketFile(path: 'vae_decoder.mnn.weight', size: 49639636),
  ];

  /// One-file package (a zip the native layer unpacks on first load).
  static MarketModel _pkg({
    required String id,
    required String name,
    required String family,
    required String repoId,
    required String file,
    required int size,
    required String description,
    InferenceBackend backend = InferenceBackend.qnnNpu,
  }) {
    return MarketModel(
      id: id,
      name: name,
      description: description,
      repoId: repoId,
      pathPrefix: '',
      files: <MarketFile>[MarketFile(path: file, size: size)],
      source: MarketSource.hfMirror,
      backend: backend,
      license: '模型自带',
      tags: const <String>[],
      family: family,
    );
  }

  static List<MarketModel> curated() => <MarketModel>[
        const MarketModel(
          id: 'sd15-cpu-mnn',
          name: 'SD 1.5 · MNN',
          description: 'MNN 官方 8bit 量化，ARM NEON 通用后端',
          repoId: _mnnRepo,
          pathPrefix: 'general/',
          files: _cpuFiles,
          source: MarketSource.modelScope,
          backend: InferenceBackend.mnnCpu,
          license: 'Apache-2.0',
          tags: <String>[],
          family: 'MNN',
        ),
        const MarketModel(
          id: 'sd15-opencl-mnn',
          name: 'SD 1.5 · OpenCL',
          description: 'MNN 官方 OpenCL 优化版',
          repoId: _mnnRepo,
          pathPrefix: 'opencl/',
          files: _openClFiles,
          source: MarketSource.modelScope,
          backend: InferenceBackend.mnnGpu,
          license: 'Apache-2.0',
          tags: <String>[],
          family: 'MNN',
        ),
        const MarketModel(
          id: 'sd15-general-taobao-mnn',
          name: 'SD 1.5 · CPU 通用版',
          description: 'MNN 官方通用权重（HF 镜像）',
          repoId: 'taobao-mnn/stable-diffusion-v1-5-mnn-general',
          pathPrefix: '',
          files: _flatGeneralFiles,
          source: MarketSource.hfMirror,
          backend: InferenceBackend.mnnCpu,
          license: 'Apache-2.0',
          tags: <String>[],
          family: 'MNN',
        ),
        const MarketModel(
          id: 'sd15-gpu-taobao-mnn',
          name: 'SD 1.5 · GPU 优化版',
          description: 'MNN 官方 GPU 优化权重（HF 镜像）',
          repoId: 'taobao-mnn/stable-diffusion-v1-5-mnn-gpu',
          pathPrefix: '',
          files: _flatGpuFiles,
          source: MarketSource.hfMirror,
          backend: InferenceBackend.mnnGpu,
          license: 'Apache-2.0',
          tags: <String>[],
          family: 'MNN',
        ),
        const MarketModel(
          id: 'sd15-general-aibro-mnn',
          name: 'SD 1.5 · CPU 镜像',
          description: 'MNN 通用权重（魔搭镜像）',
          repoId: 'aibroapp/stable-diffusion-v1-5-mnn-general',
          pathPrefix: '',
          files: _flatGeneralFiles,
          source: MarketSource.modelScope,
          backend: InferenceBackend.mnnCpu,
          license: 'Apache-2.0',
          tags: <String>[],
          family: 'MNN',
        ),
        const MarketModel(
          id: 'sd15-opencl-mnn-standalone',
          name: 'SD 1.5 · OpenCL 独立包',
          description: 'MNN 官方 OpenCL 独立仓库',
          repoId: 'MNN/stable-diffusion-v1-5-mnn-opencl',
          pathPrefix: '',
          files: _flatGpuFiles,
          source: MarketSource.modelScope,
          backend: InferenceBackend.mnnGpu,
          license: 'Apache-2.0',
          tags: <String>[],
          family: 'MNN',
        ),
        // SD 1.5 styles on Hexagon NPU (V68+), the `_min` build which runs on
        // every supported SoC.
        _pkg(
          id: 'sd15-npu-absolutereality',
          name: 'Absolute Reality',
          family: 'SD 1.5 · NPU',
          repoId: 'xororz/sd-qnn',
          file: 'AbsoluteReality_qnn2.28_min.zip',
          size: 993451663,
          description: 'SD 1.5 微调 · 写实 · NPU',
        ),
        _pkg(
          id: 'sd15-npu-anythingv5',
          name: 'Anything V5',
          family: 'SD 1.5 · NPU',
          repoId: 'xororz/sd-qnn',
          file: 'AnythingV5_qnn2.28_min.zip',
          size: 995100213,
          description: 'SD 1.5 微调 · 二次元 · NPU',
        ),
        _pkg(
          id: 'sd15-npu-chilloutmix',
          name: 'ChilloutMix',
          family: 'SD 1.5 · NPU',
          repoId: 'xororz/sd-qnn',
          file: 'ChilloutMix_qnn2.28_min.zip',
          size: 1007485231,
          description: 'SD 1.5 微调 · 写实 · NPU',
        ),
        _pkg(
          id: 'sd15-npu-crosskemono2-5',
          name: 'CrossKemono 2.5',
          family: 'SD 1.5 · NPU',
          repoId: 'xororz/sd-qnn',
          file: 'CrossKemono2.5_qnn2.28_min.zip',
          size: 1006705044,
          description: 'SD 1.5 微调 · 二次元 · NPU',
        ),
        _pkg(
          id: 'sd15-npu-cuteyukimix',
          name: 'CuteYukiMix',
          family: 'SD 1.5 · NPU',
          repoId: 'xororz/sd-qnn',
          file: 'CuteYukiMix_qnn2.28_min.zip',
          size: 993526703,
          description: 'SD 1.5 微调 · 二次元 · NPU',
        ),
        _pkg(
          id: 'sd15-npu-darksushiv4',
          name: 'Dark Sushi V4',
          family: 'SD 1.5 · NPU',
          repoId: 'xororz/sd-qnn',
          file: 'DarkSushiV4_qnn2.28_min.zip',
          size: 1157705057,
          description: 'SD 1.5 微调 · 二次元 · NPU',
        ),
        _pkg(
          id: 'sd15-npu-dreamshaperv8',
          name: 'DreamShaper V8',
          family: 'SD 1.5 · NPU',
          repoId: 'xororz/sd-qnn',
          file: 'DreamShaperV8_qnn2.28_min.zip',
          size: 1154529244,
          description: 'SD 1.5 微调 · 通用 · NPU',
        ),
        _pkg(
          id: 'sd15-npu-hyperspirev5',
          name: 'HyperSpire V5',
          family: 'SD 1.5 · NPU',
          repoId: 'xororz/sd-qnn',
          file: 'HyperSpireV5_qnn2.28_min.zip',
          size: 1005874378,
          description: 'SD 1.5 微调 · 通用 · NPU',
        ),
        _pkg(
          id: 'sd15-npu-majicmixrealisticv7',
          name: 'MajicMix Realistic V7',
          family: 'SD 1.5 · NPU',
          repoId: 'xororz/sd-qnn',
          file: 'MajicmixRealisticV7_qnn2.28_min.zip',
          size: 993001718,
          description: 'SD 1.5 微调 · 写实 · NPU',
        ),
        _pkg(
          id: 'sd15-npu-meinamixv12',
          name: 'MeinaMix V12',
          family: 'SD 1.5 · NPU',
          repoId: 'xororz/sd-qnn',
          file: 'MeinaMixV12_qnn2.28_min.zip',
          size: 1156786441,
          description: 'SD 1.5 微调 · 二次元 · NPU',
        ),
        _pkg(
          id: 'sd15-npu-mistoonanimev3',
          name: 'Mistoon Anime V3',
          family: 'SD 1.5 · NPU',
          repoId: 'xororz/sd-qnn',
          file: 'MistoonAnimeV3_qnn2.28_min.zip',
          size: 990892974,
          description: 'SD 1.5 微调 · 二次元 · NPU',
        ),
        _pkg(
          id: 'sd15-npu-naianimev2',
          name: 'NAI Anime V2',
          family: 'SD 1.5 · NPU',
          repoId: 'xororz/sd-qnn',
          file: 'NaiAnimeV2_qnn2.28_min.zip',
          size: 989892898,
          description: 'SD 1.5 微调 · 二次元 · NPU',
        ),
        _pkg(
          id: 'sd15-npu-neverendingdreamv122',
          name: 'NeverEnding Dream v1.22',
          family: 'SD 1.5 · NPU',
          repoId: 'xororz/sd-qnn',
          file: 'NeverEndingDreamV122_qnn2.28_min.zip',
          size: 1156937629,
          description: 'SD 1.5 微调 · 通用 · NPU',
        ),
        _pkg(
          id: 'sd15-npu-qteamix',
          name: 'QteaMix',
          family: 'SD 1.5 · NPU',
          repoId: 'xororz/sd-qnn',
          file: 'QteaMix_qnn2.28_min.zip',
          size: 995347176,
          description: 'SD 1.5 微调 · 二次元 · NPU',
        ),
        _pkg(
          id: 'sd15-npu-realisianv6',
          name: 'Realisian V6',
          family: 'SD 1.5 · NPU',
          repoId: 'xororz/sd-qnn',
          file: 'RealisianV6_qnn2.28_min.zip',
          size: 1166389677,
          description: 'SD 1.5 微调 · 写实 · NPU',
        ),
        _pkg(
          id: 'sd15-npu-realisticvisionhyper',
          name: 'Realistic Vision Hyper',
          family: 'SD 1.5 · NPU',
          repoId: 'xororz/sd-qnn',
          file: 'RealisticVisionHyper_qnn2.28_min.zip',
          size: 1005957458,
          description: 'SD 1.5 微调 · 写实 · NPU',
        ),
        _pkg(
          id: 'sd15-npu-sweetmixv22flat',
          name: 'SweetMix V22 Flat',
          family: 'SD 1.5 · NPU',
          repoId: 'xororz/sd-qnn',
          file: 'SweetMixV22Flat_qnn2.28_min.zip',
          size: 1157637084,
          description: 'SD 1.5 微调 · 二次元 · NPU',
        ),
        _pkg(
          id: 'sd15-npu-counterfeitv30',
          name: 'Counterfeit V3.0',
          family: 'SD 1.5 · NPU',
          repoId: 'xororz/sd-qnn',
          file: 'counterfeitV30_qnn2.28_min.zip',
          size: 1157039313,
          description: 'SD 1.5 微调 · 写实 · NPU',
        ),
        _pkg(
          id: 'sd15-npu-superinvinciblev2',
          name: 'SuperInvincible v2',
          family: 'SD 1.5 · NPU',
          repoId: 'xororz/sd-qnn',
          file: 'superinvinciblev2_qnn2.28_min.zip',
          size: 1157436046,
          description: 'SD 1.5 微调 · 通用 · NPU',
        ),
        _pkg(
          id: 'sd15-npu-unstableillusion',
          name: 'Unstable Illusion',
          family: 'SD 1.5 · NPU',
          repoId: 'xororz/sd-qnn',
          file: 'unStableIllusion_qnn2.28_min.zip',
          size: 1006709026,
          description: 'SD 1.5 微调 · 二次元 · NPU',
        ),
        // The same styles as complete NPU packages, in MNN format for devices
        // without a supported Hexagon NPU (CPU / OpenCL).
        _pkg(
          id: 'sd15-cpu-absolutereality',
          name: 'Absolute Reality',
          family: 'MNN · 风格',
          repoId: 'xororz/sd-mnn',
          file: 'AbsoluteReality.zip',
          size: 1190041452,
          description: 'SD 1.5 微调 · 写实 · MNN',
          backend: InferenceBackend.mnnCpu,
        ),
        _pkg(
          id: 'sd15-cpu-anythingv5',
          name: 'Anything V5',
          family: 'MNN · 风格',
          repoId: 'xororz/sd-mnn',
          file: 'AnythingV5.zip',
          size: 1191044427,
          description: 'SD 1.5 微调 · 二次元 · MNN',
          backend: InferenceBackend.mnnCpu,
        ),
        _pkg(
          id: 'sd15-cpu-chilloutmix',
          name: 'ChilloutMix',
          family: 'MNN · 风格',
          repoId: 'xororz/sd-mnn',
          file: 'ChilloutMix.zip',
          size: 1203917293,
          description: 'SD 1.5 微调 · 写实 · MNN',
          backend: InferenceBackend.mnnCpu,
        ),
        _pkg(
          id: 'sd15-cpu-cuteyukimix',
          name: 'CuteYukiMix',
          family: 'MNN · 风格',
          repoId: 'xororz/sd-mnn',
          file: 'CuteYukiMix.zip',
          size: 1188112898,
          description: 'SD 1.5 微调 · 二次元 · MNN',
          backend: InferenceBackend.mnnCpu,
        ),
        _pkg(
          id: 'sd15-cpu-qteamix',
          name: 'QteaMix',
          family: 'MNN · 风格',
          repoId: 'xororz/sd-mnn',
          file: 'QteaMix.zip',
          size: 1191096924,
          description: 'SD 1.5 微调 · 二次元 · MNN',
          backend: InferenceBackend.mnnCpu,
        ),
        // SDXL on 8 Gen 3 and newer: the full set Local Dream publishes.
        _pkg(
          id: 'sdxl-npu-anikawa-v4',
          name: 'Anikawa V4',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'anikawa_v4_qnn2.28_8gen3.zip',
          size: 3729112783,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-animagine-v4',
          name: 'Animagine XL 4',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'animagine_v4_qnn2.28_8gen3.zip',
          size: 3752469362,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-chenkinnoob-v0-5-dmd2',
          name: 'Chenkinnoob V0.5 DMD2',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'chenkinnoob_v0.5_dmd2_qnn2.28_8gen3.zip',
          size: 3456740577,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-chenkinnoob-v0-5',
          name: 'Chenkinnoob V0.5',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'chenkinnoob_v0.5_qnn2.28_8gen3.zip',
          size: 3448038228,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-counterfeit-v2-5',
          name: 'Counterfeit XL 2.5',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'counterfeit_v2.5_qnn2.28_8gen3.zip',
          size: 3750506037,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-cyber-realistic-v10-dmd2',
          name: 'Cyber Realistic V10 DMD2',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'cyber_realistic_v10_dmd2_qnn2.28_8gen3.zip',
          size: 3745395451,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-cyber-realistic-v10',
          name: 'CyberRealistic XL 10',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'cyber_realistic_v10_qnn2.28_8gen3.zip',
          size: 3745235842,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-dreamshaper',
          name: 'DreamShaper XL',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'dreamshaper_qnn2.28_8gen3.zip',
          size: 3753755544,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-epic-realism',
          name: 'EpicRealism XL',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'epic_realism_qnn2.28_8gen3.zip',
          size: 3502991005,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-furrytoonmix-v3',
          name: 'Furrytoonmix V3',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'furrytoonmix_v3_qnn2.28_8gen3.zip',
          size: 3728917179,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-gonzalomo-v7-dmd2',
          name: 'Gonzalomo V7 DMD2',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'gonzalomo_v7_dmd2_qnn2.28_8gen3.zip',
          size: 3746696804,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-gonzalomo-v7',
          name: 'Gonzalomo V7',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'gonzalomo_v7_qnn2.28_8gen3.zip',
          size: 3748103946,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-illustrij-v21',
          name: 'Illustrij V21',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'illustrij_v21_qnn2.28_8gen3.zip',
          size: 3716099909,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-illustrious-v16-dmd2',
          name: 'Illustrious V16 DMD2',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'illustrious_v16_dmd2_qnn2.28_8gen3.zip',
          size: 3722127035,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-illustrious-v16',
          name: 'Illustrious V16',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'illustrious_v16_qnn2.28_8gen3.zip',
          size: 3726876852,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-illustrious-v17-dmd2',
          name: 'Illustrious V17 DMD2',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'illustrious_v17_dmd2_qnn2.28_8gen3.zip',
          size: 3720464362,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-illustrious-v17',
          name: 'Illustrious XL 1.7',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'illustrious_v17_qnn2.28_8gen3.zip',
          size: 3723557978,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-intorealism-ultra-v11',
          name: 'IntoRealism Ultra 1.1',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'intorealism_ultra_v11_qnn2.28_8gen3.zip',
          size: 3745911651,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-juggernaut-dmd2',
          name: 'Juggernaut DMD2',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'juggernaut_dmd2_qnn2.28_8gen3.zip',
          size: 3748655389,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-juggernaut',
          name: 'Juggernaut XL',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'juggernaut_qnn2.28_8gen3.zip',
          size: 3747687306,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-lemonsugarmix-v3',
          name: 'Lemonsugarmix V3',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'lemonsugarmix_v3_qnn2.28_8gen3.zip',
          size: 3722930867,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-miaomiao-harem-v2',
          name: 'Miaomiao Harem V2',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'miaomiao_harem_v2_qnn2.28_8gen3.zip',
          size: 3445585440,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-miaomiao-realskin-v1-4',
          name: 'Miaomiao Realskin V1.4',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'miaomiao_realskin_v1.4_qnn2.28_8gen3.zip',
          size: 3461578277,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-noobai-vpred',
          name: 'NoobAI XL v-pred',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'noobai_vpred_qnn2.28_8gen3.zip',
          size: 3443971931,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-nova-orange-rex-v1',
          name: 'Nova Orange Rex V1',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'nova_orange_rex_v1_qnn2.28_8gen3.zip',
          size: 3723477809,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-novaanime-v18',
          name: 'Novaanime V18',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'novaanime_v18_qnn2.28_8gen3.zip',
          size: 3724396542,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-novaanime-v19-dmd2',
          name: 'Novaanime V19 DMD2',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'novaanime_v19_dmd2_qnn2.28_8gen3.zip',
          size: 3733213121,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-novaanime-v19',
          name: 'Novaanime V19',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'novaanime_v19_qnn2.28_8gen3.zip',
          size: 3732162768,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-novafurry-v18',
          name: 'Novafurry V18',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'novafurry_v18_qnn2.28_8gen3.zip',
          size: 3724017895,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-perfect-deliberate-v9',
          name: 'Perfect Deliberate V9',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'perfect_deliberate_v9_qnn2.28_8gen3.zip',
          size: 3724959205,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-perfection-realistic-v8',
          name: 'Perfection Realistic V8',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'perfection_realistic_v8_qnn2.28_8gen3.zip',
          size: 3735902139,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-ponydiffusion-v6xl',
          name: 'Pony Diffusion V6 XL',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'ponydiffusion_v6xl_qnn2.28_8gen3.zip',
          size: 3725876252,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-pppanimix-v20',
          name: 'Pppanimix V20',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'pppanimix_v20_qnn2.28_8gen3.zip',
          size: 3731176662,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-prefect-illustrious-v8',
          name: 'Prefect Illustrious V8',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'prefect_illustrious_v8_qnn2.28_8gen3.zip',
          size: 3732606258,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-raehoshi-v10-dmd2',
          name: 'Raehoshi V10 DMD2',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'raehoshi_v10_dmd2_qnn2.28_8gen3.zip',
          size: 3739505928,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-raehoshi-v10',
          name: 'Raehoshi V10',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'raehoshi_v10_qnn2.28_8gen3.zip',
          size: 3737860487,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-realvis-xl-v5-dmd2',
          name: 'Realvis XL V5 DMD2',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'realvis_xl_v5_dmd2_qnn2.28_8gen3.zip',
          size: 3504486107,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-realvis-xl-v5',
          name: 'RealVisXL V5',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'realvis_xl_v5_qnn2.28_8gen3.zip',
          size: 3499694289,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-reed-xxx-v14',
          name: 'Reed XXX V14',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'reed_xxx_v14_qnn2.28_8gen3.zip',
          size: 3727643206,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-rin-anime-blend-v4',
          name: 'Rin Anime Blend V4',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'rin_anime_blend_v4_qnn2.28_8gen3.zip',
          size: 3727548766,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-rin-animepopcute-v4-dmd2',
          name: 'Rin Animepopcute V4 DMD2',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'rin_animepopcute_v4_dmd2_qnn2.28_8gen3.zip',
          size: 3736410551,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-rin-animepopcute-v4',
          name: 'Rin Animepopcute V4',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'rin_animepopcute_v4_qnn2.28_8gen3.zip',
          size: 3735458342,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-rin-featherfall-v4',
          name: 'Rin Featherfall V4',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'rin_featherfall_v4_qnn2.28_8gen3.zip',
          size: 3736269305,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-rin-flanime-v4-dmd2',
          name: 'Rin Flanime V4 DMD2',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'rin_flanime_v4_dmd2_qnn2.28_8gen3.zip',
          size: 3735667929,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-rin-flanime-v4',
          name: 'Rin Flanime V4',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'rin_flanime_v4_qnn2.28_8gen3.zip',
          size: 3734846226,
          description: 'SDXL · 8 Gen 3',
        ),
        _pkg(
          id: 'sdxl-npu-sdxl-base',
          name: 'SDXL Base 1.0',
          family: 'SDXL · NPU',
          repoId: 'xororz/sdxl-qnn',
          file: 'sdxl_base_qnn2.28_8gen3.zip',
          size: 3753226114,
          description: 'SDXL · 8 Gen 3',
        ),
        // Anima Turbo (DiT) on 8 Gen 3 and newer.
        _pkg(
          id: 'anima-npu-anima-base-v1-turbo',
          name: 'Anima Base v1 Turbo',
          family: 'Anima · NPU',
          repoId: 'xororz/anima-qnn',
          file: 'anima_base_v1_turbo_qnn2.28_8gen3.zip',
          size: 4290828128,
          description: 'Anima Turbo · 通用 · 8 Gen 3',
        ),
        _pkg(
          id: 'anima-npu-animayume-v1-turbo',
          name: 'Animayume v1 Turbo',
          family: 'Anima · NPU',
          repoId: 'xororz/anima-qnn',
          file: 'animayume_v1_turbo_qnn2.28_8gen3.zip',
          size: 4287096388,
          description: 'Anima Turbo · 二次元 · 8 Gen 3',
        ),
        _pkg(
          id: 'anima-npu-cyberrealistic-v3-turbo',
          name: 'CyberRealistic v3 Turbo',
          family: 'Anima · NPU',
          repoId: 'xororz/anima-qnn',
          file: 'cyberrealistic_v3_turbo_qnn2.28_8gen3.zip',
          size: 4853683064,
          description: 'Anima Turbo · 写实 · 8 Gen 3',
        ),
        _pkg(
          id: 'anima-npu-miaomiao-v1-4-turbo',
          name: 'Miaomiao v1.4 Turbo',
          family: 'Anima · NPU',
          repoId: 'xororz/anima-qnn',
          file: 'miaomiao_v1.4_turbo_qnn2.28_8gen3.zip',
          size: 4299044507,
          description: 'Anima Turbo · 二次元 · 8 Gen 3',
        ),
        _pkg(
          id: 'anima-npu-novaanime-v2-5-turbo',
          name: 'NovaAnime v2.5 Turbo',
          family: 'Anima · NPU',
          repoId: 'xororz/anima-qnn',
          file: 'novaanime_v2.5_turbo_qnn2.28_8gen3.zip',
          size: 4290744025,
          description: 'Anima Turbo · 二次元 · 8 Gen 3',
        ),
        _pkg(
          id: 'anima-npu-novaanime-v3-turbo',
          name: 'NovaAnime v3 Turbo',
          family: 'Anima · NPU',
          repoId: 'xororz/anima-qnn',
          file: 'novaanime_v3_turbo_qnn2.28_8gen3.zip',
          size: 4292018537,
          description: 'Anima Turbo · 二次元 · 8 Gen 3',
        ),
        _pkg(
          id: 'anima-npu-rin-flanime-v1-turbo',
          name: 'Rin FLAnime v1 Turbo',
          family: 'Anima · NPU',
          repoId: 'xororz/anima-qnn',
          file: 'rin_flanime_v1_turbo_qnn2.28_8gen3.zip',
          size: 4854654219,
          description: 'Anima Turbo · 二次元 · 8 Gen 3',
        ),
        _pkg(
          id: 'anima-npu-sam-anima-realistic-v2-3-turbo',
          name: 'SAM Anima Realistic v2.3',
          family: 'Anima · NPU',
          repoId: 'xororz/anima-qnn',
          file: 'sam_anima_realistic_v2.3_turbo_qnn2.28_8gen3.zip',
          size: 4290163015,
          description: 'Anima Turbo · 写实 · 8 Gen 3',
        ),
        _pkg(
          id: 'anima-npu-wai-anima-v1-turbo',
          name: 'WAI Anima v1 Turbo',
          family: 'Anima · NPU',
          repoId: 'xororz/anima-qnn',
          file: 'wai_anima_v1_turbo_qnn2.28_8gen3.zip',
          size: 4281870655,
          description: 'Anima Turbo · 二次元 · 8 Gen 3',
        ),
      ];
}
