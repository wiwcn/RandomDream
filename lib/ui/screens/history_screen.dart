import 'package:flutter/material.dart';

import '../../data/models/generation_record.dart';
import '../../data/models/inference_backend.dart';
import '../../state/app_controller.dart';
import '../components/empty_state.dart';
import '../components/page_header.dart';
import '../theme/app_theme.dart';
import '../widgets/wallpaper_image.dart';

/// Gallery tab: a two-column grid of tonal cards, 12 dp gutters and 20 dp
/// corners — the same visual language as GPT Mobile's card list, denser.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({
    Key? key,
    required this.controller,
    required this.onIndexChanged,
  }) : super(key: key);

  final AppController controller;
  final ValueChanged<int> onIndexChanged;

  Future<void> _apply(BuildContext context, GenerationRecord record) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool ok = await controller.applyRecord(record);
    messenger.showSnackBar(
      SnackBar(content: Text(ok ? '已设为壁纸' : (controller.statusMessage))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: '画廊',
      subtitle: controller.records.isEmpty
          ? '所有生成记录都会留在这里'
          : '共 ${controller.records.length} 张 · 点击任意一张设为壁纸',
      actions: <Widget>[
        if (controller.records.isNotEmpty)
          IconButton(
            tooltip: '清空历史',
            onPressed: () => _confirmClear(context),
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
      ],
      body: controller.records.isEmpty
          ? const EmptyState(
              icon: Icons.photo_library_outlined,
              title: '还没有壁纸',
              description: '回到「梦境」或「创作」生成第一张，它会自动出现在这里。',
            )
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.66,
              ),
              itemCount: controller.records.length,
              itemBuilder: (BuildContext context, int index) {
                final GenerationRecord record = controller.records[index];
                return _GalleryTile(
                  record: record,
                  onTap: () => _apply(context, record),
                );
              },
            ),
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final AppPalette palette = context.palette;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('清空历史记录'),
        content: const Text('该操作无法撤销，已应用的壁纸不会被移除。'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              '清空',
              style: TextStyle(color: palette.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.clearHistory();
    }
  }
}

class _GalleryTile extends StatelessWidget {
  const _GalleryTile({Key? key, required this.record, required this.onTap})
      : super(key: key);

  final GenerationRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Material(
      color: Colors.transparent,
      borderRadius: AppRadius.mediumAll,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  ClipRRect(
                    borderRadius: AppRadius.mediumAll,
                    child: WallpaperImage(
                      filePath: record.filePath,
                      iconSize: 28,
                      placeholderText: '文件缺失',
                    ),
                  ),
                  if (record.appliedAsWallpaper)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: palette.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '当前壁纸',
                          style: text.labelSmall!.copyWith(
                            color: palette.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _formatTime(record.createdAt),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall!.copyWith(color: palette.onSurface),
            ),
            const SizedBox(height: 2),
            Text(
              '${record.backend.shortLabel} · seed ${record.seed}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.labelSmall!.copyWith(color: palette.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${time.month}/${time.day} ${two(time.hour)}:${two(time.minute)}';
  }
}
