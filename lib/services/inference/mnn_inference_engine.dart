import 'dart:async';

import '../../data/models/generation_request.dart';
import '../../data/models/inference_backend.dart';
import '../debug_log.dart';
import '../platform/random_dream_platform.dart';
import 'inference_engine.dart';

/// Thin Dart wrapper around the native inference bridge.
///
/// On Android the bridge dispatches to:
///  * Qualcomm QNN (Hexagon NPU, W8A16 static quantization) for SD1.5-class
///    models on Hexagon V68+,
///  * MNN (W8 dynamic quantization, NEON / Vulkan) as the universal fallback.
/// Model weights are memory-mapped (mmap) and never copied into the Java heap,
/// which keeps peak RSS low enough for 6 GiB devices.
class MnnInferenceEngine implements InferenceEngine {
  MnnInferenceEngine({
    required this.backend,
    RandomDreamPlatform? platform,
  }) : _platform = platform ?? RandomDreamPlatform();

  @override
  final InferenceBackend backend;
  final RandomDreamPlatform _platform;
  Timer? _progressTimer;
  double _progress = 0.05;

  @override
  Future<void> cancel() async {
    _progressTimer?.cancel();
    _progressTimer = null;
    await _platform.cancelInference();
  }

  @override
  Future<GenerationOutcome> generate(
    GenerationRequest request, {
    required String outputDirectory,
    void Function(GenerationProgress)? onProgress,
  }) async {
    final stopwatch = Stopwatch()..start();
    _progress = 0.05;
    onProgress?.call(const GenerationProgress(
      stage: GenerationStage.preparing,
      progress: 0.05,
    ));

    // Native inference is synchronous from Dart's perspective but runs on a
    // background isolate/thread in the plugin. A Dart timer drives the
    // progress indicator while we wait for the result.
    _progressTimer = Timer.periodic(const Duration(milliseconds: 400), (_) {
      _progress = (_progress + 0.06).clamp(0.0, 0.92);
      final stage = _progress < 0.3
          ? GenerationStage.promptEncoding
          : (_progress < 0.8
              ? GenerationStage.denoising
              : GenerationStage.decoding);
      onProgress?.call(GenerationProgress(stage: stage, progress: _progress));
    });

    try {
      final payload = request.toJson()
        ..['outputDirectory'] = outputDirectory
        ..['backend'] = backend.id;
      // 进入 native 推理前最后一道 checkpoint：崩溃也能定位到"已发起推理"。
      await debugLog.checkpoint('native',
          'startInference backend=${backend.id} promptLen=${request.composedPrompt.length} '
          'size=${request.width}x${request.height} seed=${request.seed}');
      final path = await _platform.startInference(payload);
      debugLog.info('native', 'startInference returned length=${path?.length ?? 0}');
      if (path == null || path.isEmpty) {
        throw StateError(
          '端侧推理未返回结果。请确认已导入模型包，或前往设置页改用演示渲染器。',
        );
      }
      _progressTimer?.cancel();
      _progressTimer = null;
      onProgress?.call(const GenerationProgress(
        stage: GenerationStage.finishing,
        progress: 0.98,
      ));
      stopwatch.stop();
      return GenerationOutcome(
        filePath: path,
        backend: backend,
        durationMs: stopwatch.elapsedMilliseconds,
        seed: request.seed,
      );
    } finally {
      _progressTimer?.cancel();
      _progressTimer = null;
    }
  }
}
