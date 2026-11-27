import '../../services/platform/random_dream_platform.dart';
import '../models/app_settings.dart';

class SettingsRepository {
  SettingsRepository(this._platform);

  final RandomDreamPlatform _platform;
  static const _settingsKey = 'app_settings_v1';

  AppSettings _cache = const AppSettings();

  AppSettings get current => _cache;

  Future<AppSettings> load() async {
    final raw = await _platform.readSetting(_settingsKey);
    if (raw is Map) {
      _cache = AppSettings.fromJson(raw);
    }
    return _cache;
  }

  Future<void> save(AppSettings settings) async {
    _cache = settings;
    await _platform.writeSetting(_settingsKey, settings.toJson());
  }

  Future<AppSettings> update(AppSettings Function(AppSettings) updater) async {
    final next = updater(_cache);
    await save(next);
    return next;
  }
}
