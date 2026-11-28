import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../debug_log.dart';
import '../platform/random_dream_platform.dart';

class WeatherSnapshot {
  final String condition;
  final double temperatureC;
  final DateTime fetchedAt;
  final String source;

  const WeatherSnapshot({
    required this.condition,
    required this.temperatureC,
    required this.fetchedAt,
    required this.source,
  });
}

abstract class WeatherProvider {
  Future<WeatherSnapshot?> fetch();
}

/// Always returns a snapshot supplied by the user (or none). Zero network
/// traffic, works in airplane mode.
class ManualWeatherProvider implements WeatherProvider {
  ManualWeatherProvider({this.condition, this.temperatureC});

  final String? condition;
  final double? temperatureC;

  @override
  Future<WeatherSnapshot?> fetch() async {
    if (condition == null && temperatureC == null) return null;
    return WeatherSnapshot(
      condition: condition ?? 'clear sky',
      temperatureC: temperatureC ?? 20,
      fetchedAt: DateTime.now(),
      source: 'manual',
    );
  }
}

/// Keyless weather source built on Open-Meteo. The request is best-effort:
/// timeout and failure both degrade to a context without weather tokens.
class OpenMeteoWeatherProvider implements WeatherProvider {
  OpenMeteoWeatherProvider(this._platform);

  final RandomDreamPlatform _platform;

  static const double _fallbackLatitude = 39.9042;
  static const double _fallbackLongitude = 116.4074;

  static const Map<int, String> _wmoConditions = <int, String>{
    0: 'clear sky',
    1: 'mostly clear',
    2: 'partly cloudy',
    3: 'overcast',
    45: 'mist',
    48: 'rime fog',
    51: 'light drizzle',
    53: 'drizzle',
    55: 'heavy drizzle',
    61: 'light rain',
    63: 'rain',
    65: 'heavy rain',
    71: 'light snow',
    73: 'snowfall',
    75: 'heavy snow',
    80: 'rain showers',
    81: 'rain showers',
    82: 'violent rain showers',
    95: 'thunderstorm',
  };

  @override
  Future<WeatherSnapshot?> fetch() async {
    if (kIsWeb) return null;
    try {
      final location = await _platform.getCurrentLocation();
      final lat = location?.first ?? _fallbackLatitude;
      final lon = location?.last ?? _fallbackLongitude;
      final uri = Uri.https('api.open-meteo.com', '/v1/forecast', <String, String>{
        'latitude': lat.toStringAsFixed(4),
        'longitude': lon.toStringAsFixed(4),
        'current': 'temperature_2m,weather_code',
        'timezone': 'auto',
      });
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 4);
      try {
        final request = await client.getUrl(uri);
        final response = await request.close().timeout(const Duration(seconds: 6));
        final body = await utf8.decoder.bind(response).join();
        final json = jsonDecode(body) as Map<String, dynamic>;
        final current = json['current'] as Map<String, dynamic>?;
        if (current == null) return null;
        final code = (current['weather_code'] as num?)?.toInt() ?? 0;
        final temperature = (current['temperature_2m'] as num?)?.toDouble();
        return WeatherSnapshot(
          condition: _wmoConditions[code] ?? 'cloudy',
          temperatureC: temperature ?? 20,
          fetchedAt: DateTime.now(),
          source: 'open-meteo',
        );
      } finally {
        client.close();
      }
    } catch (e) {
      debugLog.warn('weather', 'fetch failed, continuing without weather: $e');
      return null;
    }
  }
}
