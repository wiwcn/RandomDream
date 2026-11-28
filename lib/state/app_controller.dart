import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../data/models/app_settings.dart';
import '../data/models/generation_record.dart';
import '../data/models/generation_request.dart';
import '../data/models/inference_backend.dart';
import '../data/models/market_model.dart';
import '../data/repositories/history_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../services/context/context_enricher.dart';
import '../services/context/weather_provider.dart';
import '../services/debug_log.dart';
import '../services/inference/inference_engine.dart';
import '../services/inference/inference_scheduler.dart';
import '../services/model_market/market_catalog_service.dart';
import '../services/model_market/model_download_service.dart';
import '../services/platform/random_dream_platform.dart';
import '../services/wallpaper/uniqueness_guard.dart';
import '../services/wallpaper/wallpaper_service.dart';

class AppController extends ChangeNotifier {
  AppController({RandomDreamPlatform? platform})
      : platform = platform ?? RandomDreamPlatform(),
        settingsRepository = SettingsRepository(platform ?? RandomDreamPlatform()),
        historyRepository = HistoryRepository(platform ?? RandomDreamPlatform()),
        wallpaperService = WallpaperService(platform ?? RandomDreamPlatform()),
        scheduler = InferenceScheduler(platform ?? RandomDreamPlatform()) {
    enricher = ContextEnricher(
      weatherProvider: OpenMeteoWeatherProvider(this.platform),
    );
  }

  final RandomDreamPlatform platform;
  final SettingsRepository settingsRepository;
  final HistoryRepository historyRepository;
  final WallpaperService wallpaperService;
  final InferenceScheduler scheduler;
  late final ContextEnricher enricher;
  final UniquenessGuard uniquenessGuard = UniquenessGuard();
  final MarketCatalogService marketCatalog = MarketCatalogService();
  final ModelDownloadService downloadService = ModelDownloadService();
  final Random _random = Random();

  AppSettings settings = const AppSettings();
  List<GenerationRecord> records = const <GenerationRecord>[];
  List<BackendCapability> capabilities = const <BackendCapability>[];
  Map<String, dynamic> deviceInfo = const <String, dynamic>{};
  GenerationProgress? progress;
  bool isGenerating = false;
  bool isInitialized = false;
  String statusMessage = '准备就绪';
  String? lastError;
  String outputDirectory = '';

  List<MarketModel> marketModels = MarketCatalog.curated();
  DownloadProgress? downloadProgress;
  String? downloadingModelId;
  bool marketLoading = false;
  String? marketError;
  Timer? _downloadPollTimer;
  String? _nativeDownloadId;

  String get modelsDirectory => outputDirectory.isEmpty
      ? 'models'
      : '${Directory(outputDirectory).parent.path}/models';

  bool isModelInstalled(MarketModel model) =>
      model.isInstalledAt('$modelsDirectory/${model.id}');

  bool get isDemo => !platform.isNativeAvailable ||
      settings.preferredBackend == InferenceBackend.demoRenderer;

  BackendCapability? get activeCapability {
    for (final backend in <InferenceBackend>[
      settings.preferredBackend,
      InferenceBackend.mnnCpu,
      InferenceBackend.mnnGpu,
      InferenceBackend.qnnNpu,
    ]) {
      for (final capability in capabilities) {
        if (capability.backend == backend && capability.available) {
          return capability;
        }
      }
    }
    return null;
  }

  /// Capability used for display and selection. Falls back to the built-in
  /// demo renderer so the UI always has a coherent active backend, even before
  /// the native bridge reports (or when no model is installed).
  BackendCapability get effectiveCapability =>
      activeCapability ??
      const BackendCapability(
        backend: InferenceBackend.demoRenderer,
        available: true,
        reason: '内置演示渲染器，无需下载模型',
      );

  Future<void> initialize() async {
    if (isInitialized) return;
    settings = await settingsRepository.load();
    records = await historyRepository.load();
    capabilities = await platform.getDeviceCapabilities();
    deviceInfo = await platform.getDeviceInfo();
    final dir = await platform.getStorageDirectory();
    outputDirectory = dir ?? '${Directory.systemTemp.path}/randomdream';
    debugLog.info('init', 'device=${deviceInfo['model']} soc=${deviceInfo['soc']} '
        'android=${deviceInfo['androidVersion']} out=$outputDirectory');
    debugLog.info('init', 'backends=${capabilities.map((c) => '${c.backend.id}:${c.available}').join(',')} '
        'size=${settings.imageWidth}x${settings.imageHeight} '
        'backend=${settings.preferredBackend.id}');
    debugLog.info('init', 'settings loaded, records=${records.length}, demo=$isDemo');
    await scheduler.applyPolicy(settings);
    refreshMarket();
    isInitialized = true;
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings next) async {
    settings = await settingsRepository.update((_) => next);
    await scheduler.applyPolicy(settings);
    if (settings.autoRotate) {
      scheduler.startDemoLoop(
        settings: settings,
        onTick: () => generateAndApply(),
      );
    } else {
      scheduler.stop();
    }
    notifyListeners();
  }

  Future<GenerationRecord?> generateAndApply({
    String? promptOverride,
    String? referenceImagePath,
    bool apply = true,
  }) async {
    if (isGenerating) return null;
    isGenerating = true;
    lastError = null;
    statusMessage = '准备中';
    progress = const GenerationProgress(
      stage: GenerationStage.preparing,
      progress: 0.02,
    );
    notifyListeners();

    try {
      final context = await enricher.build(settings);
      final candidateSeed = _random.nextInt(0x7fffffff);
      var request = GenerationRequest(
        prompt: promptOverride?.trim().isNotEmpty == true
            ? promptOverride!.trim()
            : settings.promptTemplate,
        negativePrompt: settings.negativePrompt,
        referenceImagePath: referenceImagePath,
        seed: candidateSeed,
        width: settings.imageWidth,
        height: settings.imageHeight,
        steps: AppConstants.defaultSteps,
        preferredBackend: settings.preferredBackend,
        context: context,
        applyContext: settings.contextAware,
      );
      request = request.copyWith(
        seed: uniquenessGuard.makeUniqueSeed(request, candidateSeed),
      );

      // 进入原生推理前同步落盘：若随后 native 崩溃，磁盘上仍有这一步。
      await debugLog.checkpoint(
        'generate',
        'begin seed=${request.seed} ${request.width}x${request.height} '
        'steps=${request.steps} backend=${request.preferredBackend.id} '
        'promptLen=${request.composedPrompt.length}',
      );

      final engine = InferenceEngineFactory(
        capabilities,
        nativeAvailable: platform.isNativeAvailable,
      ).resolve(settings.preferredBackend);
      final outcome = await engine.generate(
        request,
        outputDirectory: outputDirectory,
        onProgress: (p) {
          progress = p;
          statusMessage = p.stage.label;
          notifyListeners();
        },
      );

      final record = GenerationRecord(
        id: '${outcome.seed}_${outcome.durationMs}',
        prompt: request.prompt,
        composedPrompt: request.composedPrompt,
        seed: request.seed,
        filePath: outcome.filePath,
        createdAt: DateTime.now(),
        backend: outcome.backend,
        context: context,
      );
      debugLog.info('generate', 'done seed=${request.seed} '
          'duration=${outcome.durationMs}ms backend=${outcome.backend.id} '
          'path=${outcome.filePath}');
      await historyRepository.add(record);
      records = historyRepository.records;
      uniquenessGuard.accept(request);

      if (apply) {
        final success = await wallpaperService.apply(record, settings);
        if (success) {
          await historyRepository.markApplied(record.id);
          records = historyRepository.records;
          statusMessage = '已应用';
        } else {
          statusMessage = wallpaperService.lastError ?? '壁纸替换失败';
        }
      } else {
        statusMessage = '已生成';
      }
      notifyListeners();
      return record;
    } catch (e, stack) {
      lastError = e.toString();
      statusMessage = '生成失败';
      debugLog.error('generate', 'failed: $e\n$stack');
      notifyListeners();
      return null;
    } finally {
      isGenerating = false;
      progress = null;
      notifyListeners();
    }
  }

  Future<bool> applyRecord(GenerationRecord record) async {
    final success = await wallpaperService.apply(record, settings);
    if (success) {
      await historyRepository.markApplied(record.id);
      records = historyRepository.records;
      statusMessage = '已应用';
      notifyListeners();
    }
    return success;
  }

  Future<void> clearHistory() async {
    await historyRepository.clear();
    records = const <GenerationRecord>[];
    statusMessage = '历史记录已清空';
    notifyListeners();
  }

  void setUserMood(String? mood) => enricher.setUserMood(mood);

  /// Refreshes installation status of all market entries. Curated entries are
  /// bundled in the app, so this works fully offline.
  void refreshMarket() {
    marketModels = List<MarketModel>.from(marketModels);
    notifyListeners();
  }

  Future<void> downloadModel(MarketModel model) async {
    if (downloadingModelId != null) return;
    downloadingModelId = model.id;
    downloadProgress = null;
    marketError = null;
    statusMessage = '下载中';
    notifyListeners();
    await debugLog.checkpoint('download', 'begin ${model.id} '
        'source=${model.source.name} files=${model.files.length}');

    // On Android, hand the download to a foreground service so it keeps
    // running after the user leaves the app. Other platforms use the
    // in-process Dart downloader.
    if (platform.isNativeAvailable && defaultTargetPlatform == TargetPlatform.android) {
      final files = model.files
          .map((f) => <String, dynamic>{'path': f.path, 'size': f.size})
          .toList();
      final started = await platform.startModelDownload(
        modelId: model.id,
        modelName: model.name,
        files: jsonEncode(files),
        baseUrl: model.source.resolveBaseUrl(model.repoId),
        destDir: modelsDirectory,
      );
      if (started) {
        _nativeDownloadId = model.id;
        _startDownloadPolling(model);
        return;
      }
      debugLog.warn('download', 'foreground service unavailable, using in-process downloader');
    }

    try {
      await downloadService.download(
        model,
        modelsRoot: modelsDirectory,
        onProgress: (progress) {
          downloadProgress = progress;
          notifyListeners();
        },
      );
      debugLog.info('download', 'done ${model.id}');
      statusMessage = '已下载';
    } catch (e) {
      marketError = e.toString();
      debugLog.error('download', 'failed ${model.id}: $e');
      statusMessage = '下载失败';
    } finally {
      downloadingModelId = null;
      downloadProgress = null;
      refreshMarket();
    }
  }

  void _startDownloadPolling(MarketModel model) {
    _downloadPollTimer?.cancel();
    _downloadPollTimer = Timer.periodic(const Duration(milliseconds: 500), (_) async {
      final status = await platform.queryModelDownload();
      if (status == null || status['modelId'] != model.id) return;
      final state = status['state'] as String?;
      if (state == 'running') {
        downloadProgress = DownloadProgress(
          modelId: model.id,
          fileName: (status['fileName'] as String?) ?? '',
          fileIndex: (status['fileIndex'] as num?)?.toInt() ?? 0,
          fileCount: (status['fileCount'] as num?)?.toInt() ?? 0,
          downloadedBytes: (status['downloadedBytes'] as num?)?.toInt() ?? 0,
          totalBytes: (status['totalBytes'] as num?)?.toInt() ?? 0,
        );
        notifyListeners();
      } else if (state == 'done' || state == 'error' || state == 'cancelled') {
        _downloadPollTimer?.cancel();
        _downloadPollTimer = null;
        _nativeDownloadId = null;
        if (state == 'done') {
          debugLog.info('download', 'done ${model.id} (foreground)');
          statusMessage = '已下载';
        } else if (state == 'error') {
          marketError = status['error']?.toString() ?? '下载失败';
          debugLog.error('download', 'failed ${model.id}: $marketError');
          statusMessage = '下载失败';
        } else {
          statusMessage = '下载已取消';
        }
        downloadingModelId = null;
        downloadProgress = null;
        refreshMarket();
        notifyListeners();
      }
    });
  }

  void cancelDownload() {
    if (_nativeDownloadId != null) {
      platform.cancelModelDownload(modelId: _nativeDownloadId);
      _downloadPollTimer?.cancel();
      _downloadPollTimer = null;
      _nativeDownloadId = null;
      downloadingModelId = null;
      downloadProgress = null;
      statusMessage = '下载已取消';
      notifyListeners();
      return;
    }
    downloadService.cancel();
    statusMessage = '下载已取消';
    notifyListeners();
  }

  Future<void> addCustomRepo({
    required String repoId,
    required MarketSource source,
    InferenceBackend backend = InferenceBackend.mnnCpu,
  }) async {
    marketLoading = true;
    marketError = null;
    notifyListeners();
    try {
      final model = await marketCatalog.resolveRepo(
        repoId: repoId.trim(),
        source: source,
        backend: backend,
      );
      marketModels = <MarketModel>[...marketModels, model];
    } catch (e) {
      marketError = e.toString();
    } finally {
      marketLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteModel(MarketModel model) async {
    final dir = Directory('$modelsDirectory/${model.id}');
    if (dir.existsSync()) {
      await dir.delete(recursive: true);
    }
    statusMessage = '已删除';
    refreshMarket();
  }

  @override
  void dispose() {
    scheduler.stop();
    _downloadPollTimer?.cancel();
    downloadService.cancel();
    super.dispose();
  }
}
