import 'inference_backend.dart';
import 'wallpaper_context.dart';

class GenerationRequest {
  final String prompt;
  final String negativePrompt;
  final String? referenceImagePath;
  final int seed;
  final int width;
  final int height;
  final int steps;
  final InferenceBackend preferredBackend;
  final WallpaperContext context;
  final bool applyContext;

  const GenerationRequest({
    required this.prompt,
    required this.negativePrompt,
    required this.seed,
    required this.width,
    required this.height,
    required this.steps,
    required this.preferredBackend,
    required this.context,
    this.referenceImagePath,
    this.applyContext = true,
  });

  GenerationRequest copyWith({
    String? prompt,
    String? negativePrompt,
    String? referenceImagePath,
    int? seed,
    int? width,
    int? height,
    int? steps,
    InferenceBackend? preferredBackend,
    WallpaperContext? context,
    bool? applyContext,
  }) {
    return GenerationRequest(
      prompt: prompt ?? this.prompt,
      negativePrompt: negativePrompt ?? this.negativePrompt,
      referenceImagePath: referenceImagePath ?? this.referenceImagePath,
      seed: seed ?? this.seed,
      width: width ?? this.width,
      height: height ?? this.height,
      steps: steps ?? this.steps,
      preferredBackend: preferredBackend ?? this.preferredBackend,
      context: context ?? this.context,
      applyContext: applyContext ?? this.applyContext,
    );
  }

  /// The final prompt sent to the inference engine, with ambient context
  /// appended as a suffix so the user's own words stay dominant.
  String get composedPrompt {
    if (!applyContext) return prompt;
    final fragment = context.promptFragment;
    if (fragment.isEmpty) return prompt;
    return '$prompt, $fragment';
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'prompt': composedPrompt,
        'negativePrompt': negativePrompt,
        'referenceImagePath': referenceImagePath,
        'seed': seed,
        'width': width,
        'height': height,
        'steps': steps,
        'backend': preferredBackend.id,
        'context': context.toJson(),
      };
}
