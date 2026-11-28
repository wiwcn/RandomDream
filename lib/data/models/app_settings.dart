import 'inference_backend.dart';

/// Weather data source. `offline` means the user picks a condition manually;
/// `openMeteo` fetches from the keyless Open-Meteo endpoint when online.
enum WeatherSource { offline, openMeteo }

extension WeatherSourceX on WeatherSource {
  String get id => this == WeatherSource.offline ? 'offline' : 'open_meteo';
  String get label => this == WeatherSource.offline ? '手动 / 离线' : 'Open-Meteo（联网）';

  static WeatherSource fromId(String? id) =>
      id == 'open_meteo' ? WeatherSource.openMeteo : WeatherSource.offline;
}

class AppSettings {
  final bool autoRotate;
  final int rotateIntervalMinutes;
  final bool applyToHomeScreen;
  final bool applyToLockScreen;
  final bool contextAware;
  final bool onlyWhenCharging;
  final bool onlyAtNight;
  final int nightStartHour;
  final int nightEndHour;
  final int maxModelMemoryMb;
  final InferenceBackend preferredBackend;
  final WeatherSource weatherSource;
  final String promptTemplate;
  final String negativePrompt;
  final int imageWidth;
  final int imageHeight;

  const AppSettings({
    this.autoRotate = false,
    this.rotateIntervalMinutes = 60,
    this.applyToHomeScreen = true,
    this.applyToLockScreen = true,
    this.contextAware = true,
    this.onlyWhenCharging = false,
    this.onlyAtNight = false,
    this.nightStartHour = 23,
    this.nightEndHour = 6,
    this.maxModelMemoryMb = 2048,
    this.preferredBackend = InferenceBackend.mnnCpu,
    this.weatherSource = WeatherSource.offline,
    this.promptTemplate =
        'a dreamlike landscape, cinematic light, highly detailed, wallpaper',
    this.negativePrompt = 'text, watermark, lowres, blurry, nsfw',
    this.imageWidth = 576,
    this.imageHeight = 1024,
  });

  AppSettings copyWith({
    bool? autoRotate,
    int? rotateIntervalMinutes,
    bool? applyToHomeScreen,
    bool? applyToLockScreen,
    bool? contextAware,
    bool? onlyWhenCharging,
    bool? onlyAtNight,
    int? nightStartHour,
    int? nightEndHour,
    int? maxModelMemoryMb,
    InferenceBackend? preferredBackend,
    WeatherSource? weatherSource,
    String? promptTemplate,
    String? negativePrompt,
    int? imageWidth,
    int? imageHeight,
  }) {
    return AppSettings(
      autoRotate: autoRotate ?? this.autoRotate,
      rotateIntervalMinutes: rotateIntervalMinutes ?? this.rotateIntervalMinutes,
      applyToHomeScreen: applyToHomeScreen ?? this.applyToHomeScreen,
      applyToLockScreen: applyToLockScreen ?? this.applyToLockScreen,
      contextAware: contextAware ?? this.contextAware,
      onlyWhenCharging: onlyWhenCharging ?? this.onlyWhenCharging,
      onlyAtNight: onlyAtNight ?? this.onlyAtNight,
      nightStartHour: nightStartHour ?? this.nightStartHour,
      nightEndHour: nightEndHour ?? this.nightEndHour,
      maxModelMemoryMb: maxModelMemoryMb ?? this.maxModelMemoryMb,
      preferredBackend: preferredBackend ?? this.preferredBackend,
      weatherSource: weatherSource ?? this.weatherSource,
      promptTemplate: promptTemplate ?? this.promptTemplate,
      negativePrompt: negativePrompt ?? this.negativePrompt,
      imageWidth: imageWidth ?? this.imageWidth,
      imageHeight: imageHeight ?? this.imageHeight,
    );
  }

  bool isNightTime(DateTime now) {
    final h = now.hour;
    if (nightStartHour > nightEndHour) {
      return h >= nightStartHour || h < nightEndHour;
    }
    return h >= nightStartHour && h < nightEndHour;
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'autoRotate': autoRotate,
        'rotateIntervalMinutes': rotateIntervalMinutes,
        'applyToHomeScreen': applyToHomeScreen,
        'applyToLockScreen': applyToLockScreen,
        'contextAware': contextAware,
        'onlyWhenCharging': onlyWhenCharging,
        'onlyAtNight': onlyAtNight,
        'nightStartHour': nightStartHour,
        'nightEndHour': nightEndHour,
        'maxModelMemoryMb': maxModelMemoryMb,
        'preferredBackend': preferredBackend.id,
        'weatherSource': weatherSource.id,
        'promptTemplate': promptTemplate,
        'negativePrompt': negativePrompt,
        'imageWidth': imageWidth,
        'imageHeight': imageHeight,
      };

  factory AppSettings.fromJson(Map<dynamic, dynamic> json) {
    final backendId = json['preferredBackend'] as String? ?? '';
    return AppSettings(
      autoRotate: json['autoRotate'] as bool? ?? false,
      rotateIntervalMinutes: json['rotateIntervalMinutes'] as int? ?? 60,
      applyToHomeScreen: json['applyToHomeScreen'] as bool? ?? true,
      applyToLockScreen: json['applyToLockScreen'] as bool? ?? true,
      contextAware: json['contextAware'] as bool? ?? true,
      onlyWhenCharging: json['onlyWhenCharging'] as bool? ?? false,
      onlyAtNight: json['onlyAtNight'] as bool? ?? false,
      nightStartHour: json['nightStartHour'] as int? ?? 23,
      nightEndHour: json['nightEndHour'] as int? ?? 6,
      maxModelMemoryMb: json['maxModelMemoryMb'] as int? ?? 2048,
      preferredBackend: InferenceBackend.values.firstWhere(
        (b) => b.id == backendId,
        orElse: () => InferenceBackend.mnnCpu,
      ),
      weatherSource:
          WeatherSourceX.fromId(json['weatherSource'] as String?),
      promptTemplate: json['promptTemplate'] as String? ??
          'a dreamlike landscape, cinematic light, highly detailed, wallpaper',
      negativePrompt: json['negativePrompt'] as String? ??
          'text, watermark, lowres, blurry, nsfw',
      imageWidth: json['imageWidth'] as int? ?? 576,
      imageHeight: json['imageHeight'] as int? ?? 1024,
    );
  }
}
