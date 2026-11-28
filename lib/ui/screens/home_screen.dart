import 'package:flutter/material.dart';

import '../../data/models/generation_record.dart';
import '../../data/models/inference_backend.dart';
import '../../data/models/wallpaper_context.dart';
import '../../state/app_controller.dart';
import '../components/primary_button.dart';
import '../components/setting_item.dart';
import '../components/settings_section.dart';
import '../theme/app_theme.dart';
import '../widgets/wallpaper_image.dart';

/// Today screen, laid out like GPT Mobile's chat list: a compact top bar with a
/// single action, one `headlineLarge` statement, then tonal cards.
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
    if (record == null) {
      messenger.showSnackBar(
        SnackBar(content: Text(controller.lastError ?? '生成失败，请检查模型设置')),
      );
      return;
    }
    messenger.showSnackBar(
      SnackBar(content: Text(controller.statusMessage)),
    );
  }

  String get _seasonLabel {
    switch (WallpaperContext.seasonForMonth(DateTime.now().month)) {
      case 'spring':
        return '春';
      case 'summer':
        return '夏';
      case 'autumn':
        return '秋';
      default:
        return '冬';
    }
  }

  String get _timeOfDayLabel {
    final String slot = WallpaperContext.timeOfDayForHour(DateTime.now().hour);
    switch (slot) {
      case 'early morning':
        return '清晨';
      case 'morning':
        return '上午';
      case 'afternoon':
        return '午后';
      case 'golden hour':
        return '傍晚';
      case 'night':
        return '夜间';
      default:
        return '白天';
    }
  }

  String get _engineLabel {
    return controller.effectiveCapability.backend.label;
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final GenerationRecord? latest =
        controller.records.isEmpty ? null : controller.records.first;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 0),
              child: Row(
                children: <Widget>[
                  _ModePill(
                    label: controller.isDemo ? '演示模式' : '端侧推理',
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => onIndexChanged(4),
                    icon: const Icon(Icons.settings_outlined),
                    tooltip: '设置',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Text(
                '每次点亮\n都是一张新的画',
                style: text.headlineLarge!.copyWith(
                  color: palette.onBackground,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Material(
                  color: palette.surfaceContainerLow,
                  borderRadius: AppRadius.largeAll,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: controller.isGenerating
                        ? null
                        : () => _generate(context),
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        WallpaperImage(
                          filePath: latest?.filePath,
                          iconSize: 44,
                        ),
                        if (controller.isGenerating)
                          Positioned.fill(
                            child: _GeneratingOverlay(
                              status: controller.statusMessage,
                              progress: controller.progress?.progress ?? 0,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: PrimaryButton(
                label: controller.isGenerating ? '生成中…' : '生成并设为壁纸',
                busy: controller.isGenerating,
                onPressed:
                    controller.isGenerating ? null : () => _generate(context),
              ),
            ),
            const SizedBox(height: 24),
            SettingsSection(
              title: '当前状态',
              children: <Widget>[
                SettingItem(
                  leading: const Icon(Icons.memory),
                  title: '推理后端',
                  description: _engineLabel,
                ),
                const SectionDivider(),
                SettingItem(
                  leading: const Icon(Icons.wb_twilight),
                  title: '环境元素',
                  description: '$_seasonLabel · $_timeOfDayLabel · '
                      '${controller.settings.contextAware ? '已注入提示词' : '未启用'}',
                ),
                const SectionDivider(),
                SettingItem(
                  leading: const Icon(Icons.autorenew),
                  title: '自动轮换',
                  description: controller.settings.autoRotate
                      ? '每 ${controller.settings.rotateIntervalMinutes} 分钟'
                      : '已关闭',
                  trailing: Text(
                    controller.settings.autoRotate ? '运行中' : '关闭',
                    style: text.labelMedium!.copyWith(
                      color: controller.settings.autoRotate
                          ? palette.primary
                          : palette.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SettingsSection(
              title: '最近生成',
              children: <Widget>[
                if (latest == null)
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      '还没有生成记录。点击下方按钮，用端侧模型画第一张壁纸。',
                      style: text.bodyMedium!.copyWith(
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  SettingItem(
                    leading: const Icon(Icons.image_outlined),
                    title: _formatTime(latest.createdAt),
                    description: '${latest.backend.shortLabel} · '
                        'seed ${latest.seed} · ${latest.composedPrompt.isEmpty ? latest.prompt : latest.composedPrompt}',
                    showChevron: true,
                    onTap: () => onIndexChanged(2),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    two(int v) => v.toString().padLeft(2, '0');
    return '${time.month} 月 ${time.day} 日 ${two(time.hour)}:${two(time.minute)}';
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Container(
      margin: const EdgeInsets.only(left: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: palette.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium!.copyWith(
              color: palette.onSecondaryContainer,
            ),
      ),
    );
  }
}

class _GeneratingOverlay extends StatelessWidget {
  const _GeneratingOverlay({required this.status, required this.progress});

  final String status;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return ColoredBox(
      color: palette.surface.withOpacity(0.82),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          SizedBox(
            width: 48,
            height: 48,
            child: CircularProgressIndicator(
              value: progress <= 0 ? null : progress,
              strokeWidth: 4,
            ),
          ),
          const SizedBox(height: 20),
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
