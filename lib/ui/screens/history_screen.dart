import 'package:flutter/material.dart';

import '../../data/models/generation_record.dart';
import '../../data/models/inference_backend.dart';
import '../../state/app_controller.dart';
import '../widgets/context_chips.dart';
import '../widgets/wallpaper_image.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({Key? key, required this.controller, required this.onIndexChanged})
      : super(key: key);

  final AppController controller;
  final ValueChanged<int> onIndexChanged;

  @override
  Widget build(BuildContext context) {
    final records = controller.records;
    return Scaffold(
      appBar: AppBar(
        title: Text('生成历史 (${records.length})'),
        actions: <Widget>[
          IconButton(
            tooltip: '清空历史',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: records.isEmpty
                ? null
                : () => _confirmClear(context),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 2,
        onDestinationSelected: onIndexChanged,
        destinations: const <NavigationDestination>[
          NavigationDestination(icon: Icon(Icons.image_outlined), label: '壁纸'),
          NavigationDestination(icon: Icon(Icons.edit_outlined), label: '创作'),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: '历史',
          ),
          NavigationDestination(icon: Icon(Icons.settings_outlined), label: '设置'),
        ],
      ),
      body: records.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(Icons.photo_library_outlined,
                      size: 64,
                      color: Theme.of(context).colorScheme.outline),
                  const SizedBox(height: 12),
                  const Text('还没有生成记录'),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => onIndexChanged(1),
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('去生成第一张'),
                  ),
                ],
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.82,
              ),
              itemCount: records.length,
              itemBuilder: (context, index) {
                final record = records[index];
                return _RecordTile(
                  record: record,
                  onTap: () => _showDetail(context, record),
                );
              },
            ),
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('清空历史？'),
        content: const Text('已生成的图片文件也会从应用目录中删除吗？本操作仅清除记录索引。'),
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
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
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
              const SizedBox(height: 16),
              Text(
                '生成于 ${record.createdAt.toLocal()}',
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text('后端：${record.backend.label} · 种子：${record.seed}'),
              const SizedBox(height: 12),
              ContextChips(wallpaperContext: record.context),
              const SizedBox(height: 12),
              Text(record.composedPrompt),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final navigator = Navigator.of(sheetContext);
                    await controller.applyRecord(record);
                    navigator.pop();
                  },
                  icon: const Icon(Icons.wallpaper_outlined),
                  label: const Text('重新应用为壁纸'),
                ),
              ),
            ],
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
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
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
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.42),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      record.appliedAsWallpaper
                          ? Icons.check_circle_outline
                          : Icons.bolt_outlined,
                      size: 14,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${record.backend.shortLabel} · ${record.seed}',
                        style: const TextStyle(color: Colors.white, fontSize: 11),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
