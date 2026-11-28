import 'package:flutter/material.dart';

import '../../data/models/app_settings.dart';
import '../../state/app_controller.dart';
import '../components/page_header.dart';
import '../components/setting_item.dart';
import '../components/settings_section.dart';
import '../theme/app_theme.dart';

/// Settings tab, a direct port of GPT Mobile's `SettingScreen`: stacked
/// `SettingsSection` groups with 24 dp spacing, plain rows and trailing
/// controls, no cards inside cards.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    Key? key,
    required this.controller,
    required this.onIndexChanged,
  }) : super(key: key);

  final AppController controller;
  final ValueChanged<int> onIndexChanged;

  AppSettings get _settings => controller.settings;

  void _update(AppSettings next) => controller.updateSettings(next);

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final AppSettings settings = _settings;

    return PageScaffold(
      title: '设置',
      subtitle: '全部推理在设备本地完成',
      body: ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 24),
        children: <Widget>[
          SettingsSection(
            title: '壁纸',
            children: <Widget>[
              SettingItem(
                leading: const Icon(Icons.home_outlined),
                title: '应用到主屏幕',
                trailing: Switch(
                  value: settings.applyToHomeScreen,
                  onChanged: (bool value) =>
                      _update(settings.copyWith(applyToHomeScreen: value)),
                ),
              ),
              const SectionDivider(),
              SettingItem(
                leading: const Icon(Icons.lock_outline),
                title: '应用到锁屏',
                trailing: Switch(
                  value: settings.applyToLockScreen,
                  onChanged: (bool value) =>
                      _update(settings.copyWith(applyToLockScreen: value)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SettingsSection(
            title: '自动生成',
            children: <Widget>[
              SettingItem(
                leading: const Icon(Icons.autorenew),
                title: '自动轮换壁纸',
                description: '按固定间隔在后台生成并替换',
                trailing: Switch(
                  value: settings.autoRotate,
                  onChanged: (bool value) =>
                      _update(settings.copyWith(autoRotate: value)),
                ),
              ),
              const SectionDivider(),
              _SliderRow(
                title: '轮换间隔',
                valueLabel: '${settings.rotateIntervalMinutes} 分钟',
                value: settings.rotateIntervalMinutes.toDouble(),
                min: 15,
                max: 180,
                divisions: 11,
                onChanged: (double value) => _update(
                  settings.copyWith(rotateIntervalMinutes: value.round()),
                ),
              ),
              const SectionDivider(),
              SettingItem(
                leading: const Icon(Icons.battery_charging_full),
                title: '仅在充电时生成',
                description: '深夜插电时调度，第二天早上换新',
                trailing: Switch(
                  value: settings.onlyWhenCharging,
                  onChanged: (bool value) =>
                      _update(settings.copyWith(onlyWhenCharging: value)),
                ),
              ),
              const SectionDivider(),
              SettingItem(
                leading: const Icon(Icons.bedtime_outlined),
                title: '仅在夜间生成',
                trailing: Switch(
                  value: settings.onlyAtNight,
                  onChanged: (bool value) =>
                      _update(settings.copyWith(onlyAtNight: value)),
                ),
              ),
              const SectionDivider(),
              SettingItem(
                leading: const Icon(Icons.nights_stay_outlined),
                title: '夜间时段',
                description:
                    '${_hour(settings.nightStartHour)} – ${_hour(settings.nightEndHour)}',
                showChevron: true,
                onTap: () => _pickNightWindow(context),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SettingsSection(
            title: '生成',
            children: <Widget>[
              SettingItem(
                leading: const Icon(Icons.wb_sunny_outlined),
                title: '注入环境元素',
                description: '把季节、时段、天气写入提示词',
                trailing: Switch(
                  value: settings.contextAware,
                  onChanged: (bool value) =>
                      _update(settings.copyWith(contextAware: value)),
                ),
              ),
              const SectionDivider(),
              SettingItem(
                leading: const Icon(Icons.cloud_outlined),
                title: '天气来源',
                description: settings.weatherSource.label,
                showChevron: true,
                onTap: () => _pickWeatherSource(context),
              ),
              const SectionDivider(),
              _SliderRow(
                title: '模型内存上限',
                valueLabel: '${settings.maxModelMemoryMb} MB',
                value: settings.maxModelMemoryMb.toDouble(),
                min: 1024,
                max: 4096,
                divisions: 12,
                onChanged: (double value) => _update(
                  settings.copyWith(maxModelMemoryMb: value.round()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SettingsSection(
            title: '提示词',
            children: <Widget>[
              SettingItem(
                leading: const Icon(Icons.text_fields),
                title: '提示词模板',
                description: settings.promptTemplate,
                showChevron: true,
                onTap: () => _editPrompt(
                  context,
                  title: '提示词模板',
                  initial: settings.promptTemplate,
                  onSave: (String value) =>
                      _update(settings.copyWith(promptTemplate: value)),
                ),
              ),
              const SectionDivider(),
              SettingItem(
                leading: const Icon(Icons.block),
                title: '负向提示',
                description: settings.negativePrompt,
                showChevron: true,
                onTap: () => _editPrompt(
                  context,
                  title: '负向提示',
                  initial: settings.negativePrompt,
                  onSave: (String value) =>
                      _update(settings.copyWith(negativePrompt: value)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SettingsSection(
            title: '关于',
            children: <Widget>[
              const SettingItem(
                leading: Icon(Icons.info_outline),
                title: '版本',
                description: '1.2.0 (3) · Flutter 3.0',
              ),
              const SectionDivider(),
              SettingItem(
                leading: const Icon(Icons.devices_other),
                title: '设备',
                description: controller.deviceInfo.isEmpty
                    ? '读取中…'
                    : controller.deviceInfo.entries
                        .take(2)
                        .map((MapEntry<String, dynamic> e) =>
                            '${e.key}: ${e.value}')
                        .join(' · '),
              ),
              const SectionDivider(),
              SettingItem(
                leading: const Icon(Icons.code),
                title: '开源许可',
                description: 'MIT License',
                showChevron: true,
                onTap: () => _showLicense(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'RandomDream · 每次点亮都是新的一张',
              style: text.labelSmall!.copyWith(color: palette.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }

  String _hour(int hour) => '${hour.toString().padLeft(2, '0')}:00';

  Future<void> _pickWeatherSource(BuildContext context) async {
    final AppPalette palette = context.palette;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                  child: Text(
                    '天气来源',
                    style: Theme.of(sheetContext).textTheme.headlineSmall,
                  ),
                ),
                for (final WeatherSource source in WeatherSource.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _ChoiceTile(
                      title: source.label,
                      selected: _settings.weatherSource == source,
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        _update(_settings.copyWith(weatherSource: source));
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickNightWindow(BuildContext context) async {
    final AppPalette palette = context.palette;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                  child: Text(
                    '夜间时段',
                    style: Theme.of(sheetContext).textTheme.headlineSmall,
                  ),
                ),
                _SliderRow(
                  title: '开始',
                  valueLabel: _hour(_settings.nightStartHour),
                  value: _settings.nightStartHour.toDouble(),
                  min: 20,
                  max: 23,
                  divisions: 3,
                  onChanged: (double value) => _update(
                    _settings.copyWith(nightStartHour: value.round()),
                  ),
                ),
                _SliderRow(
                  title: '结束',
                  valueLabel: _hour(_settings.nightEndHour),
                  value: _settings.nightEndHour.toDouble(),
                  min: 4,
                  max: 9,
                  divisions: 5,
                  onChanged: (double value) => _update(
                    _settings.copyWith(nightEndHour: value.round()),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _editPrompt(
    BuildContext context, {
    required String title,
    required String initial,
    required ValueChanged<String> onSave,
  }) async {
    final TextEditingController field = TextEditingController(text: initial);
    final String? result = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: field,
          maxLines: 4,
          minLines: 3,
          decoration: const InputDecoration(hintText: '输入提示词'),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(field.text),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    field.dispose();
    if (result != null && result.trim().isNotEmpty) {
      onSave(result.trim());
    }
  }

  Future<void> _showLicense(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('MIT License'),
        content: const SingleChildScrollView(
          child: Text(
            'Copyright (c) 2026 RandomDream\n\n'
            'Permission is hereby granted, free of charge, to any person '
            'obtaining a copy of this software and associated documentation '
            'files (the "Software"), to deal in the Software without '
            'restriction, including without limitation the rights to use, '
            'copy, modify, merge, publish, distribute, sublicense, and/or '
            'sell copies of the Software, and to permit persons to whom the '
            'Software is furnished to do so, subject to the following '
            'conditions:\n\n'
            'The above copyright notice and this permission notice shall be '
            'included in all copies or substantial portions of the Software.',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    Key? key,
    required this.title,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  }) : super(key: key);

  final String title;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  title,
                  style: text.bodyLarge!.copyWith(color: palette.onSurface),
                ),
              ),
              Text(
                valueLabel,
                style: text.labelLarge!.copyWith(color: palette.primary),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            label: valueLabel,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    Key? key,
    required this.title,
    required this.selected,
    required this.onTap,
  }) : super(key: key);

  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Material(
      color:
          selected ? palette.secondaryContainer : palette.surfaceContainerHigh,
      borderRadius: AppRadius.smallAll,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium!.copyWith(
                        color: selected
                            ? palette.onSecondaryContainer
                            : palette.onSurface,
                      ),
                ),
              ),
              if (selected)
                Icon(Icons.check,
                    size: 20, color: palette.onSecondaryContainer),
            ],
          ),
        ),
      ),
    );
  }
}
