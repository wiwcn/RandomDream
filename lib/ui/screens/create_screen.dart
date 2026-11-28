import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../data/models/app_settings.dart';
import '../../data/models/generation_record.dart';
import '../../data/models/inference_backend.dart';
import '../../state/app_controller.dart';
import '../components/page_header.dart';
import '../components/primary_button.dart';
import '../components/selection_card.dart';
import '../theme/app_theme.dart';

/// Prompt tab: two fields, a backend list and one action. Nothing else — the
/// parameters live in settings, the explanation lives in the docs.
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

  void _save() {
    widget.controller.updateSettings(
      widget.controller.settings.copyWith(
        promptTemplate: _prompt.text.trim(),
        negativePrompt: _negative.text.trim(),
      ),
    );
  }

  Future<void> _generate() async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    _save();
    final GenerationRecord? record = await widget.controller.generateAndApply(
      promptOverride: _prompt.text,
      apply: true,
    );
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          record == null ? (widget.controller.lastError ?? '生成失败') : '已应用',
        ),
      ),
    );
    if (record != null) {
      widget.onIndexChanged(0);
    }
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
            const PageHeader(title: '提示词'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: <Widget>[
                  TextField(
                    controller: _prompt,
                    maxLines: 3,
                    minLines: 2,
                    textInputAction: TextInputAction.newline,
                    onChanged: (_) => _save(),
                    decoration: const InputDecoration(labelText: '画面'),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _negative,
                    maxLines: 2,
                    minLines: 1,
                    onChanged: (_) => _save(),
                    decoration: const InputDecoration(labelText: '负向'),
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: EdgeInsets.zero,
                    child: Text(
                      '尺寸',
                      style: text.titleMedium!.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _sizeSelector(),
                  const SizedBox(height: 24),
                  Padding(
                    padding: EdgeInsets.zero,
                    child: Text(
                      '后端',
                      style: text.titleMedium!.copyWith(
                        color: palette.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._backendCards(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: PrimaryButton(
          label: busy ? '生成中' : '生成壁纸',
          busy: busy,
          onPressed: busy ? null : _generate,
        ),
      ),
    );
  }

  Widget _sizeSelector() {
    final AppPalette palette = context.palette;
    final AppSettings settings = widget.controller.settings;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: AppConstants.wallpaperSizes.map((WallpaperSize size) {
        final bool selected =
            settings.imageWidth == size.width && settings.imageHeight == size.height;
        return ChoiceChip(
          label: Text('${size.label} · ${size.summary}'),
          selected: selected,
          onSelected: (_) => widget.controller.updateSettings(
            settings.copyWith(
              imageWidth: size.width,
              imageHeight: size.height,
            ),
          ),
          selectedColor: palette.primary.withOpacity(0.15),
        );
      }).toList(),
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
      cards.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: DestinationCard(
            title: backend.label,
            description: '',
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            selected: effective == backend,
            enabled: _isAvailable(backend),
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
    for (final BackendCapability capability in widget.controller.capabilities) {
      if (capability.backend == backend) {
        return capability.available;
      }
    }
    return false;
  }
}
