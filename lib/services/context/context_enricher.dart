import '../../data/models/app_settings.dart';
import '../../data/models/wallpaper_context.dart';
import 'weather_provider.dart';

/// Builds a [WallpaperContext] from the current time, season, weather and
/// optional user mood. Every source is optional and failures are silent.
class ContextEnricher {
  ContextEnricher({
    WeatherProvider? weatherProvider,
    String? userMood,
  })  : _weatherProvider = weatherProvider,
        _userMood = userMood;

  final WeatherProvider? _weatherProvider;
  String? _userMood;
  WeatherSnapshot? _lastWeather;
  DateTime? _lastWeatherAt;

  Future<WallpaperContext> build(AppSettings settings) async {
    final now = DateTime.now();
    WeatherSnapshot? weather;

    if (settings.contextAware) {
      // Cache weather for 30 minutes to avoid excessive requests.
      final cacheValid = _lastWeatherAt != null &&
          now.difference(_lastWeatherAt!).inMinutes < 30;
      if (cacheValid) {
        weather = _lastWeather;
      } else if (_weatherProvider != null) {
        weather = await _weatherProvider!.fetch();
        _lastWeather = weather;
        _lastWeatherAt = now;
      }
    }

    return WallpaperContext(
      capturedAt: now,
      season: settings.contextAware
          ? WallpaperContext.seasonForMonth(now.month)
          : null,
      timeOfDay: settings.contextAware
          ? WallpaperContext.timeOfDayForHour(now.hour)
          : null,
      weatherCondition: weather?.condition,
      temperatureC: weather?.temperatureC,
      isNight: settings.isNightTime(now),
      userMood: settings.contextAware ? _userMood : null,
    );
  }

  void setUserMood(String? mood) {
    _userMood = (mood == null || mood.trim().isEmpty) ? null : mood.trim();
  }
}
