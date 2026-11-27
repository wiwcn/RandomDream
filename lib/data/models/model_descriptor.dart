import 'inference_backend.dart';

enum ModelFormat { mnn, qnn, coreMl }

extension ModelFormatX on ModelFormat {
  String get id {
    switch (this) {
      case ModelFormat.mnn:
        return 'mnn';
      case ModelFormat.qnn:
        return 'qnn';
      case ModelFormat.coreMl:
        return 'coreml';
    }
  }

  String get label {
    switch (this) {
      case ModelFormat.mnn:
        return 'MNN (.mnn)';
      case ModelFormat.qnn:
        return 'QNN (.dlc)';
      case ModelFormat.coreMl:
        return 'Core ML (.mlmodelc)';
    }
  }
}

/// Describes an on-device model package. Model binaries are never bundled in
/// the APK/AAB; they are imported by the user to keep the app small and to
/// respect each model's own license.
class ModelDescriptor {
  final String id;
  final String name;
  final ModelFormat format;
  final InferenceBackend backend;
  final int sizeMb;
  final String path;
  final bool installed;
  final String? note;

  const ModelDescriptor({
    required this.id,
    required this.name,
    required this.format,
    required this.backend,
    required this.sizeMb,
    required this.path,
    required this.installed,
    this.note,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'format': format.id,
        'backend': backend.id,
        'sizeMb': sizeMb,
        'path': path,
        'installed': installed,
        'note': note,
      };

  static ModelDescriptor fromJson(Map<dynamic, dynamic> json) {
    final formatId = json['format'] as String? ?? 'mnn';
    final backendId = json['backend'] as String? ?? 'mnn_cpu';
    return ModelDescriptor(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Unnamed model',
      format: ModelFormat.values.firstWhere(
        (f) => f.id == formatId,
        orElse: () => ModelFormat.mnn,
      ),
      backend: InferenceBackend.values.firstWhere(
        (b) => b.id == backendId,
        orElse: () => InferenceBackend.mnnCpu,
      ),
      sizeMb: json['sizeMb'] as int? ?? 0,
      path: json['path'] as String? ?? '',
      installed: json['installed'] as bool? ?? false,
      note: json['note'] as String?,
    );
  }
}
