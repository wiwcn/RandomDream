import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../data/models/generation_record.dart';
import '../../data/models/inference_backend.dart';
import '../../state/app_controller.dart';
import '../components/page_header.dart';
import '../components/primary_button.dart';
import '../components/selection_card.dart';
import '../components/setting_item.dart';
import '../components/settings_section.dart';
import '../theme/app_theme.dart';

/// Creation tab: prompt fields, backend choice and generation parameters,
/// following GPT Mobile's `AddPlatformScreen` form layout (16 dp gutters,
/// outlined fields, sticky 56 dp action bar).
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
  late final TextEditingController _prompt =
      TextEditingController(text: widget.controller.settings.promptTemplate);
  late final TextEditingController _negative =
      TextEditingController(text: widget.controller.settings.negativePrompt);

  @override
  void dispose() {
    _prompt.dispose();
    _negative.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final GenerationRecord? record = await widget.controller.generateAndApply(
      promptOverride: _prompt.text,
      apply: true,
    );
    if (record == null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(widget.controller.lastError ?? '生成失败，请检查模型设置'),
        ),
      );
      return;
    }
    messenger.showSnackBar(
      SnackBar(content: Text(widget.controller.statusMessage)),
    );
    widget.onIndexChanged(0);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final bool busy = widget.controller.isGenerating;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const PageHeader(title: '创作', subtitle: '描述画面，其余交给端侧模型'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: <Widget>[
                  TextField(
                    controller: _prompt,
                    maxLines: 3,
                    minLines: 2,
                    textInputAction: TextInputAction.newline,
                    decoration: const InputDecoration(
                      labelText: '画面描述',
                      helperText: '会与环境元素（季节、时间、天气）拼接成最终提示词',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _negative,
                    maxLines: 2,
                    minLines: 1,
                    decoration: const InputDecoration(
                      labelText: '负向提示',
                      helperText: '不希望出现的元素',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      '推理后端',
                      style: text.titleMedium!.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._backendCards(),
                  const SizedBox(height: 24),
                  SettingsSection(
                    title: '生成参数',
                    children: <Widget>[
                      const SettingItem(
                        leading: Icon(Icons.aspect_ratio),
                        title: '输出尺寸',
                        description:
                            '${AppConstants.defaultImageSize} × ${AppConstants.defaultImageSize}',
                      ),
                      const SectionDivider(),
                      const SettingItem(
                        leading: Icon(Icons.timelapse),
                        title: '采样步数',
                        description: '${AppConstants.defaultSteps} 步',
                      ),
                      const SectionDivider(),
                      const SettingItem(
                        leading: Icon(Icons.shuffle),
                        title: '随机种子',
                        description: '每次生成自动去重，保证画面不重复',
                      ),
                      const SectionDivider(),
                      SettingItem(
                        leading: const Icon(Icons.memory),
                        title: '内存上限',
                        description:
                            '${widget.controller.settings.maxModelMemoryMb} MB',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: PrimaryButton(
          label: busy ? '生成中…' : '生成并设为壁纸',
          busy: busy,
          onPressed: busy ? null : _generate,
        ),
      ),
    );
  }

  List<Widget> _backendCards() {
    final List<Widget> cards = <Widget>[];
    final InferenceBackend effective =
        widget.controller.effectiveCapability.backend;
    final List<InferenceBackend> ordered = InferenceBackend.values.toList()
      ..sort((InferenceBackend a, InferenceBackend b) {
        final bool aAvailable = _isAvailable(a);
        final bool bAvailable = _isAvailable(b);
        if (aAvailable == bAvailable) {
          return a.index.compareTo(b.index);
        }
        return aAvailable ? -1 : 1;
      });
    for (final InferenceBackend backend in ordered) {
      final BackendCapability? capability = _capabilityOf(backend);
      final bool available = _isAvailable(backend);
      final String reason = capability?.reason ?? '';
      final String description = available
          ? (reason.isEmpty ? '当前可用' : reason)
          : (reason.isEmpty ? '当前设备不可用' : reason);
      cards.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: DestinationCard(
            title: backend.label,
            description: description,
            selected: effective == backend,
            enabled: available,
            leadingIcon: _iconFor(backend),
            onTap: () => widget.controller.updateSettings(
              widget.controller.settings.copyWith(preferredBackend: backend),
            ),
          ),
        ),
      );
    }
    return cards;
  }

  bool _isAvailable(InferenceBackend backend) {
    // The procedural demo renderer is bundled with the app, so it is always
    // usable regardless of what the native bridge reports.
    if (backend == InferenceBackend.demoRenderer) {
      return true;
    }
    return _capabilityOf(backend)?.available ?? false;
  }

  BackendCapability? _capabilityOf(InferenceBackend backend) {
    for (final BackendCapability capability in widget.controller.capabilities) {
      if (capability.backend == backend) {
        return capability;
      }
    }
    return null;
  }

  IconData _iconFor(InferenceBackend backend) {
    switch (backend) {
      case InferenceBackend.qnnNpu:
        return Icons.developer_board;
      case InferenceBackend.mnnCpu:
        return Icons.memory;
      case InferenceBackend.mnnGpu:
        return Icons.bolt;
      case InferenceBackend.metalGpu:
        return Icons.laptop_mac;
      case InferenceBackend.demoRenderer:
        return Icons.auto_awesome;
    }
  }
}
