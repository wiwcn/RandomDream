import 'dart:async';

import '../../data/models/app_settings.dart';
import '../platform/random_dream_platform.dart';

class SchedulerDecision {
  final bool canRun;
  final String reason;

  const SchedulerDecision({required this.canRun, required this.reason});
}

/// Decides when background generation is allowed and mirrors the policy to the
/// native side (JobScheduler / AlarmManager on Android, BGTaskScheduler on iOS).
///
/// The default policy is deliberately conservative: generation is user
/// initiated. Opt-in automation can be restricted to night-time and charging
/// so inference never competes with the user or drains the battery.
class InferenceScheduler {
  InferenceScheduler(this._platform);

  final RandomDreamPlatform _platform;
  Timer? _timer;

  SchedulerDecision evaluate(AppSettings settings, Map<String, dynamic> deviceInfo) {
    if (!settings.autoRotate) {
      return const SchedulerDecision(
        canRun: false,
        reason: '自动轮换未开启',
      );
    }
    final now = DateTime.now();
    if (settings.onlyAtNight && !settings.isNightTime(now)) {
      return const SchedulerDecision(
        canRun: false,
        reason: '当前不在设定夜间时段',
      );
    }
    if (settings.onlyWhenCharging) {
      final charging = deviceInfo['isCharging'] as bool? ?? false;
      if (!charging) {
        return const SchedulerDecision(
          canRun: false,
          reason: '仅在充电时生成',
        );
      }
    }
    final level = deviceInfo['batteryLevel'] as num? ?? -1;
    if (level >= 0 && level < 15 && !(deviceInfo['isCharging'] as bool? ?? false)) {
      return const SchedulerDecision(
        canRun: false,
        reason: '电量低于 15%',
      );
    }
    return const SchedulerDecision(canRun: true, reason: '条件满足');
  }

  Future<void> applyPolicy(AppSettings settings) async {
    await _platform.scheduleNightJob(
      enabled: settings.autoRotate,
      startHour: settings.nightStartHour,
      endHour: settings.nightEndHour,
    );
  }

  /// Demo timer used when the app runs without the native plugin.
  void startDemoLoop({
    required AppSettings settings,
    required void Function() onTick,
  }) {
    _timer?.cancel();
    if (!settings.autoRotate) return;
    _timer = Timer.periodic(
      Duration(minutes: settings.rotateIntervalMinutes.clamp(1, 1440)),
      (_) => onTick(),
    );
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }
}
