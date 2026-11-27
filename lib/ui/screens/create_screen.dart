import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../data/models/inference_backend.dart';
import '../../services/inference/inference_engine.dart';
import '../../state/app_controller.dart';
import '../theme/app_theme.dart';

/// Creation screen. Uses plain Material 3 surfaces, tonal section cards and
/// rounded input fields - the same visual language as GPT Mobile's forms.
class CreateScreen extends StatefulWidget {
  const CreateScreen({
    Key? key,
    required this.controller,
    required this.onIndexChanged,
  }) : super(key: key);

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
    _prompt =
        TextEditingController(text: widget.controller.settings.promptTemplate);
    _negative =
        TextEditingController(text: widget.controller.settings.negativePrompt);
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
    final scheme = theme.colorScheme;
    final controller = widget.controller;
    final progress = controller.progress;
    final isDark = theme.brightness == Brightness.dark;
    final containerLow = isDark
        ? AppTheme.darkSurfaceContainerLow
        : AppTheme.lightSurfaceContainerLow;
    final backends = <InferenceBackend>[
      InferenceBackend.qnnNpu,
      InferenceBackend.mnnGpu,
      InferenceBackend.mnnCpu,
      InferenceBackend.demoRenderer,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('创作')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
            child: Text(
              '创作壁纸',
              style: theme.textTheme.headlineSmall?.copyWith(fontSize: 28),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              '用提示词和参考图，编织一张独一无二的梦境',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 20),

          // Prompt fields section.
          _SectionCard(
            color: containerLow,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                TextField(
                  controller: _prompt,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: '提示词',
                    hintText: '描述你想要的画面，例如：雨夜的赛博朋克城市，霓虹倒影…',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _negative,
                  minLines: 2,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: '负向提示词',
                    hintText: '不希望出现的内容（可选）',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _reference,
                  decoration: const InputDecoration(
                    labelText: '参考图路径（可选）',
                    hintText: '/storage/emulated/0/DCIM/photo.jpg',
                  ),
                ),
              ],
            ),
          ),

          // Backend selection.
          _SectionCard(
            color: containerLow,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('推理后端', style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  controller.isDemo
                      ? '当前无可用端侧模型，将使用演示渲染'
                      : '已检测到端侧模型',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: backends.map((backend) {
                    final available = controller.capabilities.any(
                      (c) => c.backend == backend && c.available,
                    );
                    final selected =
                        controller.settings.preferredBackend == backend;
                    return FilterChip(
                      label: Text(backend.shortLabel),
                      avatar: Icon(
                        backend.isHardwareAccelerated
                            ? Icons.flash_on
                            : Icons.memory_outlined,
                        size: 16,
                      ),
                      selected: selected,
                      onSelected: available
                          ? (_) => _changeBackend(backend)
                          : null,
                      tooltip: available ? backend.label : '此设备不可用',
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          // Mood tags.
          _SectionCard(
            color: containerLow,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('气氛标签', style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  '注入到提示词中的风格倾向',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  children: <String>['宁静', '治愈', '赛博朋克', '极简']
                      .map((mood) => FilterChip(
                            label: Text(mood),
                            selected: _mood == mood,
                            onSelected: (selected) {
                              setState(() => _mood = selected ? mood : null);
                              controller.setUserMood(selected ? mood : null);
                            },
                          ))
                      .toList(),
                ),
              ],
            ),
          ),

          // Progress + actions.
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(
              children: <Widget>[
                if (progress != null) ...<Widget>[
                  LinearProgressIndicator(
                    value: progress.progress,
                    minHeight: 6,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          '${progress.stage.label} · ${(progress.progress * 100).toStringAsFixed(0)}%',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: controller.isGenerating
                        ? null
                        : () => _generate(apply: true),
                    icon: controller.isGenerating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.auto_awesome),
                    label: Text(controller.isGenerating
                        ? '正在生成…'
                        : '生成并设为壁纸'),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: OutlinedButton.icon(
                    onPressed: controller.isGenerating
                        ? null
                        : () => _generate(apply: false),
                    icon: const Icon(Icons.preview_outlined),
                    label: const Text('仅生成预览'),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  '默认输出 ${AppConstants.defaultImageSize}×${AppConstants.defaultImageSize}，'
                  '${AppConstants.defaultSteps} 步采样。模型权重通过 mmap 映射，不复制到 Java 堆。',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _generate({required bool apply}) {
    widget.controller.generateAndApply(
      promptOverride: _prompt.text,
      referenceImagePath: _reference.text.trim().isEmpty
          ? null
          : _reference.text.trim(),
      apply: apply,
    );
  }

  Future<void> _changeBackend(InferenceBackend backend) async {
    await widget.controller.updateSettings(
      widget.controller.settings.copyWith(preferredBackend: backend),
    );
    setState(() {});
  }
}

/// A tonal surface container used to group form fields.
class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
        ),
        child: child,
      ),
    );
  }
}
