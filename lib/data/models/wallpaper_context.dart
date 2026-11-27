/// A snapshot of the ambient context injected into the generation prompt.
/// All fields are optional so the app degrades gracefully when a sensor or
/// data source is unavailable (offline-first design).
class WallpaperContext {
  final DateTime capturedAt;
  final String? season;
  final String? timeOfDay;
  final String? weatherCondition;
  final double? temperatureC;
  final bool? isNight;
  final String? userMood;

  const WallpaperContext({
    required this.capturedAt,
    this.season,
    this.timeOfDay,
    this.weatherCondition,
    this.temperatureC,
    this.isNight,
    this.userMood,
  });

  static String seasonForMonth(int month) {
    if (month >= 3 && month <= 5) return 'spring';
    if (month >= 6 && month <= 8) return 'summer';
    if (month >= 9 && month <= 11) return 'autumn';
    return 'winter';
  }

  static String timeOfDayForHour(int hour) {
    if (hour >= 5 && hour < 9) return 'early morning';
    if (hour >= 9 && hour < 12) return 'morning';
    if (hour >= 12 && hour < 17) return 'afternoon';
    if (hour >= 17 && hour < 20) return 'golden hour';
    if (hour >= 20 || hour < 5) return 'night';
    return 'daytime';
  }

  /// Stable token list used by the prompt composer. Order is deterministic so
  /// the same context always produces the same token sequence.
  List<String> get tokens {
    final tokens = <String>[];
    if (season != null) tokens.add(season!);
    if (timeOfDay != null) tokens.add(timeOfDay!);
    if (weatherCondition != null) tokens.add(weatherCondition!);
    if (temperatureC != null) {
      final t = temperatureC!;
      if (t <= 0) {
        tokens.add('snowy cold');
      } else if (t <= 10) {
        tokens.add('crisp cool air');
      } else if (t >= 30) {
        tokens.add('warm summer heat');
      }
    }
    if (userMood != null && userMood!.isNotEmpty) tokens.add(userMood!);
    return tokens;
  }

  String get promptFragment => tokens.join(', ');

  Map<String, dynamic> toJson() => <String, dynamic>{
        'capturedAt': capturedAt.toIso8601String(),
        'season': season,
        'timeOfDay': timeOfDay,
        'weatherCondition': weatherCondition,
        'temperatureC': temperatureC,
        'isNight': isNight,
        'userMood': userMood,
      };

  factory WallpaperContext.fromJson(Map<dynamic, dynamic> json) {
    return WallpaperContext(
      capturedAt:
          DateTime.tryParse(json['capturedAt'] as String? ?? '') ?? DateTime.now(),
      season: json['season'] as String?,
      timeOfDay: json['timeOfDay'] as String?,
      weatherCondition: json['weatherCondition'] as String?,
      temperatureC: (json['temperatureC'] as num?)?.toDouble(),
      isNight: json['isNight'] as bool?,
      userMood: json['userMood'] as String?,
    );
  }
}
