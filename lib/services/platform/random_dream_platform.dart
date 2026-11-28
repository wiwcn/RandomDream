import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/constants.dart';
import '../../data/models/inference_backend.dart';
import '../debug_log.dart';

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
      final result = await _channel.invokeMethod<T>(method, arguments);
      debugLog.debug('platform', '$method ok -> ${_brief(result)}');
      return result;
    } on MissingPluginException {
      debugLog.warn('platform', '$method missing plugin');
      return null;
    } on PlatformException catch (e) {
      debugLog.error('platform', '$method failed: ${e.code} ${e.message}');
      return null;
    }
  }

  /// 日志里只保留值的简述，避免把完整提示词/路径刷屏。
  String _brief(Object? value) {
    if (value == null) return 'null';
    final s = value.toString();
    return s.length > 120 ? '${s.substring(0, 120)}…' : s;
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

  /// Returns the generated file path on success. Unlike [_invoke], native
  /// errors are rethrown with their real message (e.g. "未找到 SD 1.5 MNN 模型"
  /// or "端侧推理库加载失败") so the UI can show the actual cause instead of a
  /// generic failure that looks like demo mode.
  Future<String> startInference(Map<String, dynamic> request) async {
    if (!isNativeAvailable) {
      throw StateError('当前平台不支持端侧推理');
    }
    try {
      final result = await _channel.invokeMethod<String>('startInference', request);
      if (result == null || result.isEmpty) {
        throw StateError('端侧推理未返回结果');
      }
      return result;
    } on MissingPluginException {
      throw StateError('端侧推理插件未注册');
    } on PlatformException catch (e) {
      throw StateError(e.message ?? '端侧推理失败 (${e.code})');
    }
  }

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

  /// Starts a native foreground-service download that survives the app being
  /// backgrounded. [files] is a JSON array of {"path","size"} entries; [baseUrl]
  /// is the resolved repository base and [destDir] the models root. Returns
  /// false on web/desktop or when the service could not be started (the caller
  /// then falls back to the in-process Dart downloader).
  Future<bool> startModelDownload({
    required String modelId,
    required String modelName,
    required String files,
    required String baseUrl,
    required String destDir,
  }) async {
    final result = await _invoke<bool>('startModelDownload', <String, dynamic>{
      'modelId': modelId,
      'modelName': modelName,
      'files': files,
      'baseUrl': baseUrl,
      'destDir': destDir,
    });
    return result ?? false;
  }

  /// Polls the last published download status. Returns a map with a `state`
  /// key (running/done/error/cancelled) or null when no download has run.
  Future<Map<String, dynamic>?> queryModelDownload() async {
    final raw = await _invoke<Map<dynamic, dynamic>>('queryModelDownload');
    if (raw == null) return null;
    return Map<String, dynamic>.from(raw);
  }

  Future<void> cancelModelDownload({String? modelId}) =>
      _invoke<void>('cancelModelDownload', <String, dynamic>{
        'modelId': modelId ?? '',
      });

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

  /// Shares a private file (e.g. debug.log) through the system share sheet via
  /// a FileProvider. Returns false when unsupported (web/desktop).
  Future<bool> shareFile(String path, {String mimeType = 'text/plain'}) async {
    final result = await _invoke<bool>('shareFile', <String, dynamic>{
      'path': path,
      'mimeType': mimeType,
    });
    return result ?? false;
  }
}
