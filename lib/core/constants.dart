import 'package:flutter/foundation.dart';

/// A selectable output resolution. Dimensions are multiples of 8 so they map
/// cleanly onto SD1.5 latent space.
class WallpaperSize {
  const WallpaperSize({
    required this.label,
    required this.width,
    required this.height,
  });

  final String label;
  final int width;
  final int height;

  String get summary => '$width × $height';

  @override
  bool operator ==(Object other) =>
      other is WallpaperSize && other.width == width && other.height == height;

  @override
  int get hashCode => Object.hash(width, height);
}

/// Application wide constants. Keep channel names in sync with the native side.
class AppConstants {
  static const String appName = 'RandomDream';
  static const String channelPrefix = 'com.randomdream.random_dream';

  /// Default generated image size. 512x512 keeps SD1.5-class models inside the
  /// memory budget of Snapdragon 855 / Kirin 980 / Dimensity 800 class devices.
  static const int defaultImageSize = 512;
  static const int defaultSteps = 20;

  /// Wallpaper output presets. SD1.5 latents are pixel/8, so each dimension is
  /// a multiple of 8. Portrait presets target 9:16 phone wallpapers.
  static const List<WallpaperSize> wallpaperSizes = <WallpaperSize>[
    WallpaperSize(label: '方形', width: 512, height: 512),
    WallpaperSize(label: '竖屏', width: 576, height: 1024),
    WallpaperSize(label: '轻量竖屏', width: 448, height: 800),
  ];
  static const int maxModelMemoryMb = 2048;

  static const String defaultPrompt =
      'a dreamlike landscape, cinematic light, highly detailed, wallpaper';
  static const String defaultNegativePrompt =
      'text, watermark, lowres, blurry, distorted anatomy, nsfw';

  /// Only used by the demo renderer when no MNN model is installed.
  static const bool demoModeEnabled = kIsWeb ? true : true;

  static const List<int> supportedImageSizes = [256, 384, 512, 768];
}
