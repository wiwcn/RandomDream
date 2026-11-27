import 'package:flutter/material.dart';

import '../../data/models/generation_record.dart';
import '../../data/models/inference_backend.dart';
import '../../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/context_chips.dart';
import '../widgets/wallpaper_image.dart';

/// Gallery screen. Material 3 tonal grid cards, plain top app bar and a
/// standard modal bottom sheet - matching GPT Mobile's visual language.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({
    Key? key,
    required this.controller,
    required this.onIndexChanged,
  }) : super(key: key);

  final AppController controller;
  final ValueChanged<int> onIndexChanged;

  @override
  Widget build(BuildContext context) {
    final records = controller.records;

    return Scaffold(
      appBar: AppBar(
        title: const Text('画廊'),
        actions: <Widget>[
          if (records.isNotEmpty)
            IconButton(
              tooltip: '清空历史',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _confirmClear(context),
            ),
        ],
      ),
      body: records.isEmpty
          ? _EmptyState(onGenerate: () => onIndexChanged(1))
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.8,
              ),
              itemCount: records.length,
              itemBuilder: (context, index) => _RecordTile(
                record: records[index],
                onTap: () => _showDetail(context, records[index]),
              ),
            ),
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('清空历史？'),
        content: const Text('将清除全部生成记录索引（不会删除已应用的系统壁纸）。'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (confirmed == true) await controller.clearHistory();
  }

  void _showDetail(BuildContext context, GenerationRecord record) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final containerLow = isDark
        ? AppTheme.darkSurfaceContainerLow
        : AppTheme.lightSurfaceContainerLow;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => DraggableScrollableSheet(
        initialChildSize: 0.82,
        maxChildSize: 0.94,
        minChildSize: 0.5,
        expand: false,
        builder: (context, scrollController) => Container(
          decoration: BoxDecoration(
            color: containerLow,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 18),
                    decoration: BoxDecoration(
                      color: scheme.onSurfaceVariant.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: WallpaperImage(
                      filePath: record.filePath,
                      seed: record.seed,
                      isNight: record.context.isNight ?? false,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text('生成于 ${record.createdAt.toLocal()}',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                Text('后端：${record.backend.label} · 种子：${record.seed}',
                    style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 14),
                ContextChips(wallpaperContext: record.context),
                const SizedBox(height: 14),
                Text(record.composedPrompt,
                    style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final navigator = Navigator.of(sheetContext);
                      await controller.applyRecord(record);
                      navigator.pop();
                    },
                    icon: const Icon(Icons.wallpaper),
                    label: const Text('重新应用为壁纸'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RecordTile extends StatelessWidget {
  const _RecordTile({required this.record, required this.onTap});

  final GenerationRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Material(
        color: isDark
            ? AppTheme.darkSurfaceContainer
            : AppTheme.lightSurfaceContainer,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              WallpaperImage(
                filePath: record.filePath,
                seed: record.seed,
                isNight: record.context.isNight ?? false,
              ),
              Positioned(
                left: 8,
                bottom: 8,
                right: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: scheme.secondaryContainer.withOpacity(0.92),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        record.appliedAsWallpaper
                            ? Icons.check_circle
                            : Icons.bolt,
                        size: 14,
                        color: scheme.onSecondaryContainer,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${record.backend.shortLabel} · ${record.seed}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: scheme.onSecondaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onGenerate});

  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: scheme.primaryContainer,
              ),
              child: Icon(Icons.auto_awesome,
                  size: 44, color: scheme.onPrimaryContainer),
            ),
            const SizedBox(height: 24),
            Text('画廊还是空的', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(
              '生成第一张壁纸，它会自动出现在这里',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onGenerate,
              icon: const Icon(Icons.edit),
              label: const Text('去创作'),
            ),
          ],
        ),
      ),
    );
  }
}
