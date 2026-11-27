import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/constants.dart';
import '../../data/models/inference_backend.dart';

/// Facade over the native platform channel.
///
/// Every call fails soft: on desktop/web or when the native plugin is missing,
/// the app transparently falls back to its in-memory/demo implementation so the
/// UI remains fully explorable. This is intentional — RandomDream is
/// offline-first and should never crash because a device lacks an NPU.
class RandomDreamPlatform {
  RandomDreamPlatform({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('${AppConstants.channelPrefix}/core');

  final MethodChannel _channel;
  final Map<String, Object?> _memorySettings = <String, Object?>{};

  bool get isNativeAvailable =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<T?> _invoke<T>(String method, [Object? arguments]) async {
    if (!isNativeAvailable) return null;
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on MissingPluginException {
      return null;
    } on PlatformException catch (e) {
      debugPrint('RandomDream platform $method failed: ${e.code} ${e.message}');
      return null;
    }
  }

  /// Capabilities reported by the native inference bridge. When running in
  /// demo mode we report the procedural renderer only.
  Future<List<BackendCapability>> getDeviceCapabilities() async {
    final raw = await _invoke<List<dynamic>>('getDeviceCapabilities');
    if (raw == null || raw.isEmpty) {
      return const <BackendCapability>[
        BackendCapability(
          backend: InferenceBackend.demoRenderer,
          available: true,
          reason: '当前为演示模式：未检测到已安装的端侧模型',
        ),
      ];
    }
    return raw
        .whereType<Map<dynamic, dynamic>>()
        .map(BackendCapability.fromJson)
        .toList(growable: false);
  }

  Future<Map<String, dynamic>> getDeviceInfo() async {
    final raw = await _invoke<Map<dynamic, dynamic>>('getDeviceInfo');
    if (raw == null) {
      return <String, dynamic>{
        'model': kIsWeb ? 'Web / Demo' : defaultTargetPlatform.name,
        'soc': 'demo',
        'isCharging': false,
        'batteryLevel': -1,
        'androidVersion': '',
      };
    }
    return Map<String, dynamic>.from(raw);
  }

  Future<String?> getStorageDirectory() => _invoke<String>('getStorageDirectory');

  /// Returns [latitude, longitude] when the user granted a coarse location
  /// permission. Weather is optional so a denial is not an error.
  Future<List<double>?> getCurrentLocation() async {
    final raw = await _invoke<List<dynamic>>('getCurrentLocation');
    if (raw == null || raw.length < 2) return null;
    return <double>[
      (raw[0] as num).toDouble(),
      (raw[1] as num).toDouble(),
    ];
  }

  Future<Object?> readSetting(String key) async {
    final raw = await _invoke<String>('readSetting', <String, dynamic>{'key': key});
    if (raw != null && raw.isNotEmpty) {
      try {
        return jsonDecode(raw);
      } on FormatException {
        return raw;
      }
    }
    return _memorySettings[key];
  }

  Future<void> writeSetting(String key, Object? value) async {
    _memorySettings[key] = value;
    await _invoke<void>('writeSetting', <String, dynamic>{
      'key': key,
      'value': jsonEncode(value),
    });
  }

  /// Returns the generated file path on success.
  Future<String?> startInference(Map<String, dynamic> request) =>
      _invoke<String>('startInference', request);

  Future<void> cancelInference() => _invoke<void>('cancelInference');

  Future<void> setWallpaper(String filePath, int target) =>
      _invoke<void>('setWallpaper', <String, dynamic>{
        'filePath': filePath,
        'target': target,
      });

  Future<List<dynamic>> listModels() async =>
      await _invoke<List<dynamic>>('listModels') ?? const <dynamic>[];

  Future<void> importModel(String sourcePath) =>
      _invoke<void>('importModel', <String, dynamic>{'sourcePath': sourcePath});

  Future<void> scheduleNightJob({
    required bool enabled,
    required int startHour,
    required int endHour,
  }) =>
      _invoke<void>('scheduleNightJob', <String, dynamic>{
        'enabled': enabled,
        'startHour': startHour,
        'endHour': endHour,
      });

  Future<void> requestIgnoreBatteryOptimizations() =>
      _invoke<void>('requestIgnoreBatteryOptimizations');
}
