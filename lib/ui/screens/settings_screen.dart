import 'package:flutter/material.dart';

import '../../data/models/app_settings.dart';
import '../../data/models/inference_backend.dart';
import '../../state/app_controller.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key, required this.controller, required this.onIndexChanged})
      : super(key: key);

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
    _prompt = TextEditingController(text: widget.controller.settings.promptTemplate);
    _negative = TextEditingController(text: widget.controller.settings.negativePrompt);
  }

  @override
  void dispose() {
    _prompt.dispose();
    _negative.dispose();
    super.dispose();
  }

  Future<void> _update(AppSettings next) => widget.controller.updateSettings(next);

  @override
  Widget build(BuildContext context) {
    final settings = widget.controller.settings;
    final theme = Theme.of(context);
    final decision = widget.controller.scheduler.evaluate(
      settings,
      widget.controller.deviceInfo,
    );
    final device = widget.controller.deviceInfo;

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 3,
        onDestinationSelected: widget.onIndexChanged,
        destinations: const <NavigationDestination>[
          NavigationDestination(icon: Icon(Icons.image_outlined), label: '壁纸'),
          NavigationDestination(icon: Icon(Icons.edit_outlined), label: '创作'),
          NavigationDestination(icon: Icon(Icons.history_outlined), label: '历史'),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: '设置',
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: <Widget>[
            _Section(
              title: '设备与推理能力',
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.smartphone_outlined),
                  title: Text('${device['model'] ?? '未知设备'}'),
                  subtitle: Text(
                    'SoC: ${device['soc'] ?? 'unknown'} · '
                    '充电: ${device['isCharging'] == true ? '是' : '否'} · '
                    '电量: ${device['batteryLevel'] ?? '-'}',
                  ),
                ),
                ...widget.controller.capabilities.map(
                  (c) => ListTile(
                    leading: Icon(
                      c.available ? Icons.check_circle_outline : Icons.remove_circle_outline,
                      color: c.available ? theme.colorScheme.primary : theme.colorScheme.outline,
                    ),
                    title: Text(c.backend.label),
                    subtitle: Text(c.reason),
                  ),
                ),
              ],
            ),
            _Section(
              title: '自动生成',
              children: <Widget>[
                SwitchListTile(
                  title: const Text('自动轮换壁纸'),
                  subtitle: const Text('按设定间隔在后台生成并替换'),
                  value: settings.autoRotate,
                  onChanged: (v) => _update(settings.copyWith(autoRotate: v)),
                ),
                ListTile(
                  title: const Text('轮换间隔'),
                  subtitle: Text('${settings.rotateIntervalMinutes} 分钟'),
                ),
                Slider(
                  value: settings.rotateIntervalMinutes.toDouble().clamp(15, 720),
                  min: 15,
                  max: 720,
                  divisions: 47,
                  label: '${settings.rotateIntervalMinutes} 分钟',
                  onChanged: (v) => _update(
                    settings.copyWith(rotateIntervalMinutes: v.round()),
                  ),
                ),
                SwitchListTile(
                  title: const Text('仅在充电时生成'),
                  subtitle: const Text('避免推理消耗电池'),
                  value: settings.onlyWhenCharging,
                  onChanged: (v) => _update(settings.copyWith(onlyWhenCharging: v)),
                ),
                SwitchListTile(
                  title: const Text('仅在深夜生成'),
                  subtitle: Text(
                    '${settings.nightStartHour}:00 – ${settings.nightEndHour}:00',
                  ),
                  value: settings.onlyAtNight,
                  onChanged: (v) => _update(settings.copyWith(onlyAtNight: v)),
                ),
                ListTile(
                  leading: const Icon(Icons.schedule_outlined),
                  title: const Text('当前调度判断'),
                  subtitle: Text(
                    '${decision.canRun ? '允许' : '暂缓'}：${decision.reason}',
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.battery_saver_outlined),
                  title: const Text('忽略电池优化'),
                  subtitle: const Text('保证后台任务在深夜仍可运行'),
                  onTap: () => widget.controller.platform
                      .requestIgnoreBatteryOptimizations(),
                ),
              ],
            ),
            _Section(
              title: '壁纸与上下文',
              children: <Widget>[
                SwitchListTile(
                  title: const Text('注入天气 / 时间 / 季节'),
                  value: settings.contextAware,
                  onChanged: (v) => _update(settings.copyWith(contextAware: v)),
                ),
                SwitchListTile(
                  title: const Text('应用到主屏幕'),
                  value: settings.applyToHomeScreen,
                  onChanged: (v) => _update(settings.copyWith(applyToHomeScreen: v)),
                ),
                SwitchListTile(
                  title: const Text('应用到锁屏'),
                  value: settings.applyToLockScreen,
                  onChanged: (v) => _update(settings.copyWith(applyToLockScreen: v)),
                ),
                ListTile(
                  leading: const Icon(Icons.cloud_outlined),
                  title: const Text('天气数据源'),
                  subtitle: const Text('联网可获取实时天气；离线时使用手动条件'),
                  trailing: DropdownButton<WeatherSource>(
                    value: settings.weatherSource,
                    onChanged: (v) {
                      if (v != null) {
                        _update(settings.copyWith(weatherSource: v));
                      }
                    },
                    items: WeatherSource.values
                        .map(
                          (s) => DropdownMenuItem<WeatherSource>(
                            value: s,
                            child: Text(s.label),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ),
            _Section(
              title: '模型与资源',
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.memory_outlined),
                  title: const Text('首选推理后端'),
                  trailing: DropdownButton<InferenceBackend>(
                    value: settings.preferredBackend,
                    onChanged: (v) {
                      if (v != null) {
                        _update(settings.copyWith(preferredBackend: v));
                      }
                    },
                    items: InferenceBackend.values
                        .map(
                          (b) => DropdownMenuItem<InferenceBackend>(
                            value: b,
                            child: Text(b.shortLabel),
                          ),
                        )
                        .toList(),
                  ),
                ),
                ListTile(
                  title: const Text('模型内存上限'),
                  subtitle: Text('${settings.maxModelMemoryMb} MB'),
                ),
                Slider(
                  value: settings.maxModelMemoryMb.toDouble().clamp(512, 2048),
                  min: 512,
                  max: 2048,
                  divisions: 6,
                  label: '${settings.maxModelMemoryMb} MB',
                  onChanged: (v) =>
                      _update(settings.copyWith(maxModelMemoryMb: v.round())),
                ),
                ListTile(
                  leading: const Icon(Icons.folder_open_outlined),
                  title: const Text('导入本地模型包'),
                  subtitle: const Text('支持 .mnn / .dlc，导入后优先使用端侧推理'),
                  onTap: () => _showImportHint(context),
                ),
              ],
            ),
            _Section(
              title: '默认提示词',
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: TextField(
                    controller: _prompt,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: '正向提示词'),
                    onChanged: (v) => _update(settings.copyWith(promptTemplate: v)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: TextField(
                    controller: _negative,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: '负向提示词'),
                    onChanged: (v) => _update(settings.copyWith(negativePrompt: v)),
                  ),
                ),
              ],
            ),
            const AboutCard(),
          ],
        ),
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

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                ),
          ),
        ),
        ...children,
        const Divider(height: 1),
      ],
    );
  }
}

class AboutCard extends StatelessWidget {
  const AboutCard({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('RandomDream 1.0.0',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              const Text(
                '完全在设备端生成壁纸：提示词来自你，画面元素来自当下的天气、时间与季节。'
                '同一组合不会重复出现。模型权重与生成结果均不离开设备。',
              ),
              const SizedBox(height: 8),
              const Text(
                '推理层参考 MNN / QNN 架构思路独立实现，未复用 Local Dream 代码（CC BY-NC）。',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
