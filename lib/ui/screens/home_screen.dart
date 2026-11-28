import 'package:flutter/material.dart';

import '../../data/models/generation_record.dart';
import '../../data/models/inference_backend.dart';
import '../../data/models/market_model.dart';
import '../../state/app_controller.dart';
import '../components/page_header.dart';
import '../components/primary_button.dart';
import '../components/settings_section.dart';
import '../theme/app_theme.dart';
import '../widgets/wallpaper_image.dart';

/// Setup flow. The app needs a model and a prompt before it can paint, so the
/// first tab is a three-step checklist rather than a dashboard: pick a model,
/// set a prompt, generate. Copy is kept to bare labels — the state is carried
/// by the tick and the trailing value, not by sentences.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    Key? key,
    required this.controller,
    required this.onIndexChanged,
  }) : super(key: key);

  final AppController controller;
  final ValueChanged<int> onIndexChanged;

  Future<void> _generate(BuildContext context) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final GenerationRecord? record = await controller.generateAndApply();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          record == null ? (controller.lastError ?? '生成失败') : '已应用',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final GenerationRecord? latest =
        controller.records.isEmpty ? null : controller.records.first;
    // Only an MNN SD 1.5 package can be loaded by the bundled renderer. NPU
    // (.dlc) packages require a QNN SDK that is not compiled into this build,
    // so counting those as "installed" would falsely mark setup complete.
    final bool hasModel = controller.marketModels.any(
      (MarketModel model) =>
          (model.backend == InferenceBackend.mnnCpu ||
              model.backend == InferenceBackend.mnnGpu) &&
          controller.isModelInstalled(model),
    );
    final bool hasPrompt = controller.settings.promptTemplate.trim().isNotEmpty;
    final bool busy = controller.isGenerating;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const PageHeader(title: '开始'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(top: 8, bottom: 24),
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: AspectRatio(
                      aspectRatio: 4 / 5,
                      child: Material(
                        color: palette.surfaceContainerLow,
                        borderRadius: AppRadius.largeAll,
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => onIndexChanged(2),
                          child: Stack(
                            fit: StackFit.expand,
                            children: <Widget>[
                              if (latest == null)
                                Center(
                                  child: Icon(
                                    Icons.image_outlined,
                                    size: 40,
                                    color: palette.onSurfaceVariant
                                        .withOpacity(0.5),
                                  ),
                                )
                              else
                                WallpaperImage(
                                  filePath: latest.filePath,
                                  iconSize: 40,
                                ),
                              if (busy)
                                _ProgressOverlay(
                                  status: controller.statusMessage,
                                  value: controller.progress?.progress ?? 0,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SettingsSection(
                    children: <Widget>[
                      _FlowRow(
                        number: '1',
                        title: '下载模型',
                        value: hasModel ? '已安装' : '需下载 SD 1.5 · MNN',
                        done: hasModel,
                        onTap: () => onIndexChanged(3),
                      ),
                      const SectionDivider(),
                      _FlowRow(
                        number: '2',
                        title: '设置提示词',
                        value: hasPrompt ? '已设置' : '未设置',
                        done: hasPrompt,
                        onTap: () => onIndexChanged(1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: PrimaryButton(
                      label: busy ? '生成中' : '生成壁纸',
                      busy: busy,
                      onPressed: busy ? null : () => _generate(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FlowRow extends StatelessWidget {
  const _FlowRow({
    required this.number,
    required this.title,
    required this.value,
    required this.done,
    required this.onTap,
  });

  final String number;
  final String title;
  final String value;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: <Widget>[
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: done
                      ? palette.primaryContainer
                      : palette.surfaceContainerHigh,
                  shape: BoxShape.circle,
                ),
                child: done
                    ? Icon(
                        Icons.check,
                        size: 16,
                        color: palette.onPrimaryContainer,
                      )
                    : Text(
                        number,
                        style: text.labelMedium!.copyWith(
                          color: palette.onSurfaceVariant,
                        ),
                      ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: text.bodyLarge!.copyWith(color: palette.onSurface),
                ),
              ),
              Text(
                value,
                style: text.labelLarge!.copyWith(
                  color: done ? palette.primary : palette.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right,
                size: 24,
                color: palette.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressOverlay extends StatelessWidget {
  const _ProgressOverlay({required this.status, required this.value});

  final String status;
  final double value;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return ColoredBox(
      color: palette.surface.withOpacity(0.82),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          SizedBox(
            width: 44,
            height: 44,
            child: CircularProgressIndicator(
              value: value <= 0 ? null : value,
              strokeWidth: 4,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            status,
            style: Theme.of(context)
                .textTheme
                .bodyMedium!
                .copyWith(color: palette.onSurface),
          ),
        ],
      ),
    );
  }
}
