import '../../data/models/generation_request.dart';

/// Guarantees that consecutive wallpapers are never identical.
///
/// The guard combines the seed with the composed prompt and context tokens,
/// so even a repeated seed with a different season/weather produces a distinct
/// outcome. Only the most recent [windowSize] signatures are retained.
class UniquenessGuard {
  UniquenessGuard({this.windowSize = 32});

  final int windowSize;
  final List<String> _signatures = <String>[];

  bool isDuplicate(GenerationRequest request) =>
      _signatures.contains(_signature(request));

  /// Returns a seed guaranteed not to collide with the recent window.
  int makeUniqueSeed(GenerationRequest request, int candidate) {
    var seed = candidate;
    var attempt = 0;
    while (_signatures.contains(_signature(request.copyWith(seed: seed)))) {
      seed = (seed + 1) & 0x7fffffff;
      attempt++;
      if (attempt > windowSize * 4) break;
    }
    return seed;
  }

  void accept(GenerationRequest request) {
    _signatures.add(_signature(request));
    while (_signatures.length > windowSize) {
      _signatures.removeAt(0);
    }
  }

  String _signature(GenerationRequest request) {
    final buffer = StringBuffer()
      ..writeln(request.seed)
      ..writeln(request.composedPrompt)
      ..writeln(request.width)
      ..writeln(request.height)
      ..writeln(request.context.season)
      ..writeln(request.context.timeOfDay)
      ..writeln(request.context.weatherCondition);
    return buffer.toString();
  }
}
