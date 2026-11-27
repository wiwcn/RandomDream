import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../data/models/inference_backend.dart';
import '../../services/inference/inference_engine.dart';
import '../../state/app_controller.dart';

class CreateScreen extends StatefulWidget {
  const CreateScreen({Key? key, required this.controller, required this.onIndexChanged})
      : super(key: key);

  final AppController controller;
  final ValueChanged<int> onIndexChanged;

  @override
  State<CreateScreen> createState() => _CreateScreenState();
}

class _CreateScreenState extends State<CreateScreen> {
  late final TextEditingController _prompt;
  late final TextEditingController _negative;
  late final TextEditingController _reference;
  String? _mood;

  @override
  void initState() {
    super.initState();
    _prompt = TextEditingController(text: widget.controller.settings.promptTemplate);
    _negative = TextEditingController(text: widget.controller.settings.negativePrompt);
    _reference = TextEditingController();
  }

  @override
  void dispose() {
    _prompt.dispose();
    _negative.dispose();
    _reference.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = widget.controller;
    final progress = controller.progress;
    final backends = <InferenceBackend>{
      InferenceBackend.qnnNpu,
      InferenceBackend.mnnGpu,
      InferenceBackend.mnnCpu,
      InferenceBackend.demoRenderer,
    }.toList();

    return Scaffold(
      appBar: AppBar(title: const Text('创作壁纸')),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 1,
        onDestinationSelected: widget.onIndexChanged,
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.image_outlined),
            label: '壁纸',
          ),
          NavigationDestination(
            icon: Icon(Icons.edit_outlined),
            selectedIcon: Icon(Icons.edit),
            label: '创作',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            label: '历史',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            label: '设置',
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: <Widget>[
            TextField(
              controller: _prompt,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: '提示词',
                hintText: '描述你想要的画面',
                prefixIcon: Icon(Icons.auto_awesome_outlined),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _negative,
              minLines: 2,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: '负向提示词',
                hintText: '不希望出现的内容',
                prefixIcon: Icon(Icons.block_outlined),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _reference,
              decoration: const InputDecoration(
                labelText: '参考图路径（可选）',
                hintText: '/storage/emulated/0/DCIM/photo.jpg',
                prefixIcon: Icon(Icons.image_outlined),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: <Widget>[
                Text('推理后端', style: theme.textTheme.titleMedium),
                const SizedBox(width: 8),
                Text(
                  controller.isDemo ? '当前无可用模型' : '已检测到端侧模型',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: backends.map((backend) {
                final available = controller.capabilities.any(
                  (c) => c.backend == backend && c.available,
                );
                return ChoiceChip(
                  label: Text(backend.shortLabel),
                  avatar: Icon(
                    backend.isHardwareAccelerated
                        ? Icons.flash_on_outlined
                        : Icons.memory_outlined,
                    size: 16,
                  ),
                  selected: controller.settings.preferredBackend == backend,
                  onSelected: available
                      ? (_) => _changeBackend(backend)
                      : null,
                  tooltip: available ? backend.label : '此设备不可用',
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            Text('气氛标签', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: <String>['宁静', '治愈', '赛博朋克', '极简'].map((mood) {
                return FilterChip(
                  label: Text(mood),
                  selected: _mood == mood,
                  onSelected: (selected) {
                    setState(() => _mood = selected ? mood : null);
                    controller.setUserMood(selected ? mood : null);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            if (progress != null) ...<Widget>[
              LinearProgressIndicator(value: progress.progress),
              const SizedBox(height: 8),
              Text(
                '${progress.stage.label} · ${(progress.progress * 100).toStringAsFixed(0)}%',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
            ],
            ElevatedButton.icon(
              onPressed: controller.isGenerating
                  ? null
                  : () => controller.generateAndApply(
                        promptOverride: _prompt.text,
                        referenceImagePath: _reference.text.trim().isEmpty
                            ? null
                            : _reference.text.trim(),
                      ),
              icon: const Icon(Icons.auto_awesome),
              label: Text(controller.isGenerating ? '正在生成…' : '生成并设为壁纸'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: controller.isGenerating
                  ? null
                  : () => controller.generateAndApply(
                        promptOverride: _prompt.text,
                        referenceImagePath: _reference.text.trim().isEmpty
                            ? null
                            : _reference.text.trim(),
                        apply: false,
                      ),
              icon: const Icon(Icons.preview_outlined),
              label: const Text('仅生成预览'),
            ),
            const SizedBox(height: 24),
            Text(
              '默认输出 ${AppConstants.defaultImageSize}×${AppConstants.defaultImageSize}，'
              '${AppConstants.defaultSteps} 步采样。模型权重通过 mmap 映射，不会复制到 Java 堆。',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _changeBackend(InferenceBackend backend) async {
    await widget.controller.updateSettings(
      widget.controller.settings.copyWith(preferredBackend: backend),
    );
    setState(() {});
  }
}
