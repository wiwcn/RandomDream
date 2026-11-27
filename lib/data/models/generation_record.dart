import 'inference_backend.dart';
import 'wallpaper_context.dart';

class GenerationRecord {
  final String id;
  final String prompt;
  final String composedPrompt;
  final int seed;
  final String filePath;
  final DateTime createdAt;
  final InferenceBackend backend;
  final WallpaperContext context;
  final bool appliedAsWallpaper;

  const GenerationRecord({
    required this.id,
    required this.prompt,
    required this.composedPrompt,
    required this.seed,
    required this.filePath,
    required this.createdAt,
    required this.backend,
    required this.context,
    this.appliedAsWallpaper = false,
  });

  GenerationRecord copyWith({bool? appliedAsWallpaper}) => GenerationRecord(
        id: id,
        prompt: prompt,
        composedPrompt: composedPrompt,
        seed: seed,
        filePath: filePath,
        createdAt: createdAt,
        backend: backend,
        context: context,
        appliedAsWallpaper: appliedAsWallpaper ?? this.appliedAsWallpaper,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'prompt': prompt,
        'composedPrompt': composedPrompt,
        'seed': seed,
        'filePath': filePath,
        'createdAt': createdAt.toIso8601String(),
        'backend': backend.id,
        'context': context.toJson(),
        'appliedAsWallpaper': appliedAsWallpaper,
      };

  factory GenerationRecord.fromJson(Map<dynamic, dynamic> json) {
    final backendId = json['backend'] as String? ?? '';
    return GenerationRecord(
      id: json['id'] as String? ?? '',
      prompt: json['prompt'] as String? ?? '',
      composedPrompt: json['composedPrompt'] as String? ?? '',
      seed: json['seed'] as int? ?? 0,
      filePath: json['filePath'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      backend: InferenceBackend.values.firstWhere(
        (b) => b.id == backendId,
        orElse: () => InferenceBackend.demoRenderer,
      ),
      context: json['context'] is Map
          ? WallpaperContext.fromJson(json['context'] as Map<dynamic, dynamic>)
          : WallpaperContext(capturedAt: DateTime.now()),
      appliedAsWallpaper: json['appliedAsWallpaper'] as bool? ?? false,
    );
  }
}
