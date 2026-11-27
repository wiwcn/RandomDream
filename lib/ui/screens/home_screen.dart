import 'package:flutter/material.dart';

import '../../data/models/inference_backend.dart';
import '../../data/models/wallpaper_context.dart';
import '../../state/app_controller.dart';
import '../widgets/context_chips.dart';
import '../widgets/wallpaper_image.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({Key? key, required this.controller, required this.onIndexChanged})
      : super(key: key);

  final AppController controller;
  final ValueChanged<int> onIndexChanged;

  @override
  Widget build(BuildContext context) {
    final record = controller.records.isEmpty ? null : controller.records.first;
    final wallpaperContext = record?.context ??
        WallpaperContext(
          capturedAt: DateTime.now(),
          season: WallpaperContext.seasonForMonth(DateTime.now().month),
          timeOfDay: WallpaperContext.timeOfDayForHour(DateTime.now().hour),
        );
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('RandomDream'),
        actions: <Widget>[
          IconButton(
            tooltip: '生成设置',
            icon: const Icon(Icons.tune_outlined),
            onPressed: () => onIndexChanged(1),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: controller.isGenerating ? null : () => controller.generateAndApply(),
        icon: controller.isGenerating
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.auto_awesome),
        label: Text(controller.isGenerating ? '生成中…' : '生成并应用'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: onIndexChanged,
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.image_outlined),
            selectedIcon: Icon(Icons.image),
            label: '壁纸',
          ),
          NavigationDestination(
            icon: Icon(Icons.edit_outlined),
            selectedIcon: Icon(Icons.edit),
            label: '创作',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: '历史',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: '设置',
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: <Widget>[
            Text(
              '每次点亮屏幕，都是一张新的画',
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              controller.statusMessage,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    WallpaperImage(
                      filePath: record?.filePath,
                      seed: record?.seed ?? 0,
                      isNight: wallpaperContext.isNight ?? false,
                    ),
                    Positioned(
                      left: 12,
                      top: 12,
                      child: _Badge(
                        label: controller.isDemo ? '演示渲染' : '端侧推理',
                        icon: controller.isDemo
                            ? Icons.science_outlined
                            : Icons.memory_outlined,
                      ),
                    ),
                    if (record != null)
                      Positioned(
                        right: 12,
                        top: 12,
                        child: _Badge(
                          label: record.backend.shortLabel,
                          icon: Icons.bolt_outlined,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('本次环境元素', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            ContextChips(wallpaperContext: wallpaperContext),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('最终提示词', style: theme.textTheme.titleSmall),
                    const SizedBox(height: 8),
                    Text(
                      record?.composedPrompt ??
                          '${controller.settings.promptTemplate}（尚未生成）',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => onIndexChanged(1),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('自定义提示词'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => onIndexChanged(2),
                    icon: const Icon(Icons.grid_view_outlined),
                    label: const Text('查看历史'),
                  ),
                ),
              ],
            ),
            if (controller.lastError != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                controller.lastError!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.42),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
        ],
      ),
    );
  }
}
