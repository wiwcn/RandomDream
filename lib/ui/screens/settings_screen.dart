import 'package:flutter/material.dart';

import '../../data/models/app_settings.dart';
import '../../data/models/inference_backend.dart';
import '../../state/app_controller.dart';
import '../theme/app_theme.dart';

/// Settings screen modeled 1:1 after GPT Mobile's SettingScreen:
/// a plain top app bar, a large headline, and grouped SettingSections whose
/// items are transparent ListTiles with trailing arrows - no cards, no glass.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    Key? key,
    required this.controller,
    required this.onIndexChanged,
  }) : super(key: key);

  final AppController controller;
  final ValueChanged<int> onIndexChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _prompt;
  late final TextEditingController _negative;

  @override
  void initState() {
    super.initState();
    _prompt =
        TextEditingController(text: widget.controller.settings.promptTemplate);
    _negative =
        TextEditingController(text: widget.controller.settings.negativePrompt);
  }

  @override
  void dispose() {
    _prompt.dispose();
    _negative.dispose();
    super.dispose();
  }

  Future<void> _update(AppSettings next) =>
      widget.controller.updateSettings(next);

  @override
  Widget build(BuildContext context) {
    final settings = widget.controller.settings;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final decision = widget.controller.scheduler.evaluate(
      settings,
      widget.controller.deviceInfo,
    );
    final device = widget.controller.deviceInfo;
    final isDark = theme.brightness == Brightness.dark;
    final containerLow = isDark
        ? AppTheme.darkSurfaceContainerLow
        : AppTheme.lightSurfaceContainerLow;

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
            child: Text('设置',
                style: theme.textTheme.headlineSmall?.copyWith(fontSize: 28)),
          ),

          // Device & inference capabilities.
          _Section(
            title: '设备与推理能力',
            color: containerLow,
            children: <Widget>[
              _InfoRow(
                icon: Icons.devices,
                title: '${device['model'] ?? '未知设备'}',
                subtitle: 'SoC: ${device['soc'] ?? 'unknown'} · '
                    '充电: ${device['isCharging'] == true ? '是' : '否'} · '
                    '电量: ${device['batteryLevel'] ?? '-'}',
              ),
              ...widget.controller.capabilities.map(
                (c) => _InfoRow(
                  icon: c.available
                      ? Icons.check_circle
                      : Icons.remove_circle_outline,
                  iconColor: c.available ? scheme.primary : null,
                  title: c.backend.label,
                  subtitle: c.reason,
                ),
              ),
            ],
          ),

          // Auto generation.
          _Section(
            title: '自动生成',
            color: containerLow,
            children: <Widget>[
              _SwitchRow(
                title: '自动轮换壁纸',
                subtitle: '按设定间隔在后台生成并替换',
                value: settings.autoRotate,
                onChanged: (v) => _update(settings.copyWith(autoRotate: v)),
              ),
              _SliderRow(
                title: '轮换间隔',
                value: settings.rotateIntervalMinutes.toDouble().clamp(15, 720),
                min: 15,
                max: 720,
                divisions: 47,
                label: '${settings.rotateIntervalMinutes} 分钟',
                onChanged: (v) => _update(
                    settings.copyWith(rotateIntervalMinutes: v.round())),
              ),
              _SwitchRow(
                title: '仅在充电时生成',
                subtitle: '避免推理消耗电池',
                value: settings.onlyWhenCharging,
                onChanged: (v) =>
                    _update(settings.copyWith(onlyWhenCharging: v)),
              ),
              _SwitchRow(
                title: '仅在深夜生成',
                subtitle: '${settings.nightStartHour}:00 – ${settings.nightEndHour}:00',
                value: settings.onlyAtNight,
                onChanged: (v) => _update(settings.copyWith(onlyAtNight: v)),
              ),
              _InfoRow(
                icon: Icons.schedule,
                title: '当前调度判断',
                subtitle: '${decision.canRun ? '允许' : '暂缓'}：${decision.reason}',
                iconColor: decision.canRun ? scheme.primary : Colors.orange,
              ),
              _ActionRow(
                icon: Icons.battery_saver,
                title: '忽略电池优化',
                subtitle: '保证后台任务在深夜仍可运行',
                onTap: () => widget.controller.platform
                    .requestIgnoreBatteryOptimizations(),
              ),
            ],
          ),

          // Wallpaper & context.
          _Section(
            title: '壁纸与上下文',
            color: containerLow,
            children: <Widget>[
              _SwitchRow(
                title: '注入天气 / 时间 / 季节',
                value: settings.contextAware,
                onChanged: (v) => _update(settings.copyWith(contextAware: v)),
              ),
              _SwitchRow(
                title: '应用到主屏幕',
                value: settings.applyToHomeScreen,
                onChanged: (v) =>
                    _update(settings.copyWith(applyToHomeScreen: v)),
              ),
              _SwitchRow(
                title: '应用到锁屏',
                value: settings.applyToLockScreen,
                onChanged: (v) =>
                    _update(settings.copyWith(applyToLockScreen: v)),
              ),
              _DropdownRow<WeatherSource>(
                icon: Icons.cloud_outlined,
                title: '天气数据源',
                subtitle: '联网可获取实时天气；离线时使用手动条件',
                value: settings.weatherSource,
                items: WeatherSource.values,
                label: (s) => s.label,
                onChanged: (v) => _update(settings.copyWith(weatherSource: v)),
              ),
            ],
          ),

          // Model & resources.
          _Section(
            title: '模型与资源',
            color: containerLow,
            children: <Widget>[
              _DropdownRow<InferenceBackend>(
                icon: Icons.bolt,
                title: '首选推理后端',
                value: settings.preferredBackend,
                items: InferenceBackend.values,
                label: (b) => b.shortLabel,
                onChanged: (v) =>
                    _update(settings.copyWith(preferredBackend: v)),
              ),
              _SliderRow(
                title: '模型内存上限',
                value: settings.maxModelMemoryMb.toDouble().clamp(512, 2048),
                min: 512,
                max: 2048,
                divisions: 6,
                label: '${settings.maxModelMemoryMb} MB',
                onChanged: (v) =>
                    _update(settings.copyWith(maxModelMemoryMb: v.round())),
              ),
              _ActionRow(
                icon: Icons.folder_open_outlined,
                title: '导入本地模型包',
                subtitle: '支持 .mnn / .dlc，导入后优先使用端侧推理',
                onTap: () => _showImportHint(context),
              ),
            ],
          ),

          // Prompt templates.
          _Section(
            title: '默认提示词',
            color: containerLow,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: TextField(
                  controller: _prompt,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: '正向提示词'),
                  onChanged: (v) =>
                      _update(settings.copyWith(promptTemplate: v)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  controller: _negative,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: '负向提示词'),
                  onChanged: (v) =>
                      _update(settings.copyWith(negativePrompt: v)),
                ),
              ),
            ],
          ),

          // About card (primaryContainer tonal).
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(Icons.auto_awesome,
                        color: scheme.onPrimaryContainer, size: 22),
                      const SizedBox(width: 12),
                      Text('RandomDream 1.0.0',
                          style: TextStyle(
                            color: scheme.onPrimaryContainer,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          )),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '完全在设备端生成壁纸：提示词来自你，画面元素来自当下的天气、时间与季节。'
                    '同一组合不会重复出现。模型权重与生成结果均不离开设备。',
                    style: TextStyle(
                      color: scheme.onPrimaryContainer.withOpacity(0.9),
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '推理层参考 MNN / QNN 架构思路独立实现，未复用 Local Dream 代码（CC BY-NC）。',
                    style: TextStyle(
                      color: scheme.onPrimaryContainer.withOpacity(0.75),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showImportHint(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('导入模型包'),
        content: const Text(
          '在 Android 上通过系统文件选择器选择 .mnn 或 .dlc 模型包。'
          'RandomDream 使用 mmap 映射权重，不会把模型复制进 Java 堆。'
          '当前构建尚未接入文件选择器 UI，可通过平台通道 importModel 调用。',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }
}

// -- GPT Mobile-style grouped settings ------------------------------------

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.color,
    required this.children,
  });

  final String title;
  final Color color;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.iconColor,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: <Widget>[
          Icon(icon,
              size: 20,
              color: iconColor ?? Theme.of(context).colorScheme.primary),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title, style: Theme.of(context).textTheme.bodyMedium),
      subtitle: Text(subtitle,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant)),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
      title: Text(title, style: Theme.of(context).textTheme.bodyMedium),
      subtitle: subtitle == null
          ? null
          : Text(subtitle!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
      value: value,
      onChanged: onChanged,
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.title,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.label,
    required this.onChanged,
  });

  final String title;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String label;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(title, style: Theme.of(context).textTheme.bodyMedium),
              Text(label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600)),
            ],
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _DropdownRow<T> extends StatelessWidget {
  const _DropdownRow({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.value,
    required this.items,
    required this.label,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final T value;
  final List<T> items;
  final String Function(T) label;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title, style: Theme.of(context).textTheme.bodyMedium),
      subtitle: subtitle == null
          ? null
          : Text(subtitle!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
      trailing: DropdownButton<T>(
        value: value,
        underline: const SizedBox.shrink(),
        items: items
            .map((e) => DropdownMenuItem<T>(value: e, child: Text(label(e))))
            .toList(),
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      ),
    );
  }
}
