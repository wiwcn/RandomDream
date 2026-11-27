import 'package:flutter/foundation.dart';

/// Application wide constants. Keep channel names in sync with the native side.
class AppConstants {
  static const String appName = 'RandomDream';
  static const String channelPrefix = 'com.randomdream.random_dream';

  /// Default generated image size. 512x512 keeps SD1.5-class models inside the
  /// memory budget of Snapdragon 855 / Kirin 980 / Dimensity 800 class devices.
  static const int defaultImageSize = 512;
  static const int defaultSteps = 20;
  static const int maxModelMemoryMb = 2048;

  static const String defaultPrompt =
      'a dreamlike landscape, cinematic light, highly detailed, wallpaper';
  static const String defaultNegativePrompt =
      'text, watermark, lowres, blurry, distorted anatomy, nsfw';

  /// Only used by the demo renderer when no MNN model is installed.
  static const bool demoModeEnabled = kIsWeb ? true : true;

  static const List<int> supportedImageSizes = [256, 384, 512, 768];
}
