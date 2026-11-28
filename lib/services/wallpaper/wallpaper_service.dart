import '../../data/models/app_settings.dart';
import '../../data/models/generation_record.dart';
import '../debug_log.dart';
import '../platform/random_dream_platform.dart';

class WallpaperTarget {
  static const int home = 1;
  static const int lock = 2;
  static const int both = 3;

  static int fromSettings(AppSettings settings) {
    if (settings.applyToHomeScreen && settings.applyToLockScreen) return both;
    if (settings.applyToHomeScreen) return home;
    if (settings.applyToLockScreen) return lock;
    return home;
  }
}

class WallpaperService {
  WallpaperService(this._platform);

  final RandomDreamPlatform _platform;
  String? lastError;

  /// Applies a generated image to the system wallpaper. iOS does not expose a
  /// public API for this, so the call is a no-op there and we keep the image in
  /// the app gallery instead.
  Future<bool> apply(GenerationRecord record, AppSettings settings) async {
    if (!_platform.isNativeAvailable) {
      debugLog.info('wallpaper', 'demo mode, skipped: ${record.filePath}');
      return true;
    }
    await debugLog.checkpoint('wallpaper', 'apply ${record.filePath}');
    try {
      await _platform.setWallpaper(
        record.filePath,
        WallpaperTarget.fromSettings(settings),
      );
      lastError = null;
      debugLog.info('wallpaper', 'applied ${record.filePath}');
      return true;
    } catch (e) {
      lastError = e.toString();
      debugLog.error('wallpaper', 'apply failed: $e');
      return false;
    }
  }
}
