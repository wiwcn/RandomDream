/// Inference backends supported by RandomDream.
///
/// The order reflects the preferred fallback chain on Android:
/// Qualcomm Hexagon NPU (QNN) -> MNN CPU -> MNN GPU.
/// Apple Silicon Metal is reserved for a future iOS/macOS implementation.
enum InferenceBackend {
  qnnNpu,
  mnnCpu,
  mnnGpu,
  metalGpu,
  demoRenderer,
}

extension InferenceBackendX on InferenceBackend {
  String get id {
    switch (this) {
      case InferenceBackend.qnnNpu:
        return 'qnn_npu';
      case InferenceBackend.mnnCpu:
        return 'mnn_cpu';
      case InferenceBackend.mnnGpu:
        return 'mnn_gpu';
      case InferenceBackend.metalGpu:
        return 'metal_gpu';
      case InferenceBackend.demoRenderer:
        return 'demo_renderer';
    }
  }

  String get label {
    switch (this) {
      case InferenceBackend.qnnNpu:
        return 'NPU 推理';
      case InferenceBackend.mnnCpu:
        return 'CPU 推理';
      case InferenceBackend.mnnGpu:
        return 'GPU 推理';
      case InferenceBackend.metalGpu:
        return 'Metal 推理';
      case InferenceBackend.demoRenderer:
        return '演示模式';
    }
  }

  String get shortLabel {
    switch (this) {
      case InferenceBackend.qnnNpu:
        return 'NPU';
      case InferenceBackend.mnnCpu:
        return 'CPU';
      case InferenceBackend.mnnGpu:
        return 'GPU';
      case InferenceBackend.metalGpu:
        return 'Metal';
      case InferenceBackend.demoRenderer:
        return 'DEMO';
    }
  }

  bool get isHardwareAccelerated =>
      this == InferenceBackend.qnnNpu ||
      this == InferenceBackend.mnnGpu ||
      this == InferenceBackend.metalGpu;
}

/// Runtime capability reported by the native layer.
class BackendCapability {
  final InferenceBackend backend;
  final bool available;
  final String reason;
  final int? estimatedMemoryMb;

  const BackendCapability({
    required this.backend,
    required this.available,
    required this.reason,
    this.estimatedMemoryMb,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'backend': backend.id,
        'available': available,
        'reason': reason,
        'estimatedMemoryMb': estimatedMemoryMb,
      };

  static BackendCapability fromJson(Map<dynamic, dynamic> json) {
    final id = json['backend'] as String? ?? '';
    return BackendCapability(
      backend: InferenceBackend.values.firstWhere(
        (b) => b.id == id,
        orElse: () => InferenceBackend.demoRenderer,
      ),
      available: json['available'] as bool? ?? false,
      reason: json['reason'] as String? ?? '',
      estimatedMemoryMb: json['estimatedMemoryMb'] as int?,
    );
  }
}
