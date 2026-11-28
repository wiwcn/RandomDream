import 'dart:async';

import '../../data/models/generation_request.dart';
import '../../data/models/inference_backend.dart';
import 'demo_renderer.dart';
import 'mnn_inference_engine.dart';

enum GenerationStage { preparing, promptEncoding, denoising, decoding, finishing }

extension GenerationStageX on GenerationStage {
  String get label {
    switch (this) {
      case GenerationStage.preparing:
        return '准备模型';
      case GenerationStage.promptEncoding:
        return '编码提示词';
      case GenerationStage.denoising:
        return '扩散去噪';
      case GenerationStage.decoding:
        return '解码图像';
      case GenerationStage.finishing:
        return '保存壁纸';
    }
  }
}

class GenerationProgress {
  final GenerationStage stage;
  final double progress;
  final String? message;

  const GenerationProgress({
    required this.stage,
    required this.progress,
    this.message,
  });
}

class GenerationOutcome {
  final String filePath;
  final InferenceBackend backend;
  final int durationMs;
  final int seed;

  const GenerationOutcome({
    required this.filePath,
    required this.backend,
    required this.durationMs,
    required this.seed,
  });
}

abstract class InferenceEngine {
  InferenceBackend get backend;

  Future<GenerationOutcome> generate(
    GenerationRequest request, {
    required String outputDirectory,
    void Function(GenerationProgress)? onProgress,
  });

  Future<void> cancel();
}

/// Selects the best available engine using the device capability report.
///
/// IMPORTANT: the deterministic demo renderer is a last resort ONLY for
/// non-native platforms (desktop/web) or when the user explicitly requests it.
/// On a native platform the MNN bridge is compiled into the APK, so a missing
/// capability entry must never silently downgrade generation to fake wallpapers
/// — that was the root cause of "only demo mode" reports. If the native bridge
/// is genuinely broken, [MnnInferenceEngine] surfaces the real error instead.
class InferenceEngineFactory {
  InferenceEngineFactory(this._capabilities, {this.nativeAvailable = true});

  final List<BackendCapability> _capabilities;
  final bool nativeAvailable;

  InferenceEngine resolve(InferenceBackend preferred) {
    // The user explicitly picked demo — respect that choice.
    if (preferred == InferenceBackend.demoRenderer) {
      return DemoInferenceEngine();
    }

    final available = _capabilities
        .where((c) => c.available && c.backend != InferenceBackend.demoRenderer)
        .map((c) => c.backend)
        .toSet();

    if (available.contains(preferred)) {
      return MnnInferenceEngine(backend: preferred);
    }
    // Pick the first reported hardware backend (MNN/QNN), never demo here.
    for (final backend in available) {
      return MnnInferenceEngine(backend: backend);
    }
    // No capability report at all (e.g. channel hiccup) but we are on a native
    // platform with MNN bundled: still try the real engine with the requested
    // backend. The native layer will report a concrete error if it fails.
    if (nativeAvailable) {
      return MnnInferenceEngine(backend: preferred);
    }
    return DemoInferenceEngine();
  }
}

class DemoInferenceEngine implements InferenceEngine {
  final DemoRenderer _renderer = DemoRenderer();
  bool _cancelled = false;

  @override
  InferenceBackend get backend => InferenceBackend.demoRenderer;

  @override
  Future<void> cancel() async {
    _cancelled = true;
  }

  @override
  Future<GenerationOutcome> generate(
    GenerationRequest request, {
    required String outputDirectory,
    void Function(GenerationProgress)? onProgress,
  }) async {
    _cancelled = false;
    final stopwatch = Stopwatch()..start();
    onProgress?.call(const GenerationProgress(
      stage: GenerationStage.preparing,
      progress: 0.05,
    ));
    await _delay(const Duration(milliseconds: 120));
    if (_cancelled) throw const CancelledException();

    onProgress?.call(GenerationProgress(
      stage: GenerationStage.promptEncoding,
      progress: 0.25,
      message: 'context tokens: ${request.context.tokens.length}',
    ));
    await _delay(const Duration(milliseconds: 140));

    onProgress?.call(const GenerationProgress(
      stage: GenerationStage.denoising,
      progress: 0.55,
    ));
    await _delay(const Duration(milliseconds: 180));
    if (_cancelled) throw const CancelledException();

    onProgress?.call(const GenerationProgress(
      stage: GenerationStage.decoding,
      progress: 0.8,
    ));
    final path = await _renderer.render(request, outputDirectory);

    onProgress?.call(const GenerationProgress(
      stage: GenerationStage.finishing,
      progress: 0.96,
    ));
    stopwatch.stop();
    return GenerationOutcome(
      filePath: path,
      backend: backend,
      durationMs: stopwatch.elapsedMilliseconds,
      seed: request.seed,
    );
  }

  static Future<void> _delay(Duration duration) => Future<void>.delayed(duration);
}

class CancelledException implements Exception {
  const CancelledException();

  @override
  String toString() => 'Generation cancelled';
}
