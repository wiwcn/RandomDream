import 'package:flutter/material.dart';

import '../../data/models/inference_backend.dart';
import '../../data/models/wallpaper_context.dart';
import '../../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/context_chips.dart';
import '../widgets/wallpaper_image.dart';

/// The home/"dream" screen. Layout follows GPT Mobile's chat list:
/// a plain TopAppBar, a large headline, tonal ListItem cards on a soft
/// surface, and an ExtendedFloatingActionButton for the main action.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    Key? key,
    required this.controller,
    required this.onIndexChanged,
  }) : super(key: key);

  final AppController controller;
  final ValueChanged<int> onIndexChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final containerLow = isDark
        ? AppTheme.darkSurfaceContainerLow
        : AppTheme.lightSurfaceContainerLow;
    final record =
        controller.records.isEmpty ? null : controller.records.first;
    final WallpaperContext wallpaperContext =
        record?.context ?? WallpaperContext(capturedAt: DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text('RandomDream'),
        actions: <Widget>[
          IconButton(
            tooltip: '搜索',
            icon: const Icon(Icons.search),
            onPressed: () => onIndexChanged(2),
          ),
          IconButton(
            tooltip: '设置',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => onIndexChanged(4),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed:
            controller.isGenerating ? null : () => controller.generateAndApply(),
        icon: controller.isGenerating
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.auto_awesome),
        label: Text(controller.isGenerating ? '生成中…' : '生成壁纸'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: <Widget>[
          // Large headline (ChatsTitle in the reference).
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 16),
            child: Text(
              '每次点亮\n都是一张新的画',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontSize: 30,
                    fontWeight: FontWeight.w400,
                  ),
            ),
          ),

          // Hero wallpaper card (tonal surface, rounded 20).
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: AspectRatio(
                aspectRatio: 0.9,
                child: WallpaperImage(
                  filePath: record?.filePath,
                  seed: record?.seed ?? 0,
                  isNight: wallpaperContext.isNight ?? false,
                ),
              ),
            ),
          ),

          // Status + context tonal chips.
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              controller.statusMessage,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ContextChips(wallpaperContext: wallpaperContext),
          ),

          const SizedBox(height: 28),

          // Section title like the reference's list heading.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              '最近生成',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ),
          const SizedBox(height: 8),

          // Tonal ListItem cards.
          ...controller.records.take(5).map(
                (r) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: ListTile(
                      tileColor: containerLow,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      leading: CircleAvatar(
                        backgroundColor: scheme.secondaryContainer,
                        child: Icon(
                          Icons.image_outlined,
                          size: 20,
                          color: scheme.onSecondaryContainer,
                        ),
                      ),
                      title: Text(
                        r.prompt,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${r.backend.shortLabel} · ${_timeLabel(r.createdAt)}',
                        maxLines: 1,
                      ),
                      trailing: r.appliedAsWallpaper
                          ? Icon(Icons.check_circle,
                              size: 20, color: scheme.primary)
                          : const Icon(Icons.chevron_right),
                      onTap: () => controller.applyRecord(r),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  String _timeLabel(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inMinutes < 60) return '${diff.inMinutes} 分钟前';
    if (diff.inHours < 24) return '${diff.inHours} 小时前';
    return '${time.month}/${time.day}';
  }
}
