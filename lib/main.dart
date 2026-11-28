import 'dart:async';

import 'package:flutter/material.dart';

import 'services/debug_log.dart';
import 'ui/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 先初始化落盘文件，确保启动阶段及后续 checkpoint 的日志立即写入磁盘，
  // 即使随后原生层崩溃，磁盘上也有"崩溃前最后一步"。
  await debugLog.init();

  // Flutter 框架异常（build/layout 等）写入落盘日志。
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugLog.error(
      'flutter',
      '${details.exceptionAsString()} @ ${details.library ?? 'unknown'}',
    );
  };

  // async 异常用 zone 捕获（Flutter 3.0 尚无 PlatformDispatcher.onError）。
  runZonedGuarded<void>(
    () {
      debugLog.info('app', 'launched');
      runApp(const RandomDreamApp());
    },
    (Object error, StackTrace stack) {
      debugLog.error('async', '$error\n$stack');
    },
  );
}
