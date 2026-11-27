import 'package:flutter/material.dart';

import '../../data/models/inference_backend.dart';
import '../../data/models/market_model.dart';
import '../../state/app_controller.dart';
import '../theme/app_theme.dart';

/// Model marketplace. Material 3 tonal cards and primary-colored banner,
/// following the clean, card-based language of GPT Mobile's settings.
class ModelsScreen extends StatefulWidget {
  const ModelsScreen({
    Key? key,
    required this.controller,
    required this.onIndexChanged,
  }) : super(key: key);

  final AppController controller;
  final ValueChanged<int> onIndexChanged;

  @override
  State<ModelsScreen> createState() => _ModelsScreenState();
}

class _ModelsScreenState extends State<ModelsScreen> {
  final TextEditingController _repo = TextEditingController();
  MarketSource _source = MarketSource.modelScope;
  InferenceBackend _backend = InferenceBackend.mnnCpu;

  @override
  void dispose() {
    _repo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final containerLow = isDark
        ? AppTheme.darkSurfaceContainerLow
        : AppTheme.lightSurfaceContainerLow;

    return Scaffold(
      appBar: AppBar(
        title: const Text('模型市场'),
        actions: <Widget>[
          IconButton(
            tooltip: '刷新状态',
            icon: const Icon(Icons.refresh),
            onPressed: controller.refreshMarket,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
            child: Text('模型市场',
                style: theme.textTheme.headlineSmall?.copyWith(fontSize: 28)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              '从大陆可直连的镜像，下载你的端侧模型',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 20),

          // Source info banner (primaryContainer tonal).
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: <Widget>[
                  Icon(Icons.public, color: scheme.onPrimaryContainer, size: 28),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '默认下载源 · 魔搭 ModelScope',
                          style: TextStyle(
                            color: scheme.onPrimaryContainer,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '中国大陆可直连，无需代理。文件保存在应用私有目录，不随 APK 分发。',
                          style: TextStyle(
                            color: scheme.onPrimaryContainer.withOpacity(0.85),
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text('精选模型',
                style: theme.textTheme.titleSmall
                    ?.copyWith(color: scheme.onSurfaceVariant)),
          ),
          const SizedBox(height: 8),
          ...controller.marketModels.map(
            (model) => _ModelCard(
              model: model,
              controller: controller,
              color: containerLow,
            ),
          ),

          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text('添加自定义仓库',
                style: theme.textTheme.titleSmall
                    ?.copyWith(color: scheme.onSurfaceVariant)),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: containerLow,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  TextField(
                    controller: _repo,
                    decoration: const InputDecoration(
                      labelText: '仓库 ID',
                      hintText: '例如 MNN/stable-diffusion-v1-5-mnn',
                      prefixIcon: Icon(Icons.folder_open_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<MarketSource>(
                    value: _source,
                    decoration: const InputDecoration(
                      labelText: '下载源',
                      prefixIcon: Icon(Icons.cloud_outlined),
                    ),
                    isExpanded: true,
                    items: MarketSource.values
                        .map((s) => DropdownMenuItem<MarketSource>(
                              value: s,
                              child: Text(s.label),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _source = v);
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<InferenceBackend>(
                    value: _backend,
                    decoration: const InputDecoration(
                      labelText: '目标后端',
                      prefixIcon: Icon(Icons.memory_outlined),
                    ),
                    isExpanded: true,
                    items: const <InferenceBackend>[
                      InferenceBackend.mnnCpu,
                      InferenceBackend.mnnGpu,
                      InferenceBackend.qnnNpu,
                    ]
                        .map((b) => DropdownMenuItem<InferenceBackend>(
                              value: b,
                              child: Text(b.label),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _backend = v);
                    },
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: controller.marketLoading ||
                              _repo.text.trim().isEmpty
                          ? null
                          : () => controller.addCustomRepo(
                                repoId: _repo.text,
                                source: _source,
                                backend: _backend,
                              ),
                      icon: const Icon(Icons.add),
                      label: Text(controller.marketLoading
                          ? '正在读取仓库…'
                          : '读取仓库并加入市场'),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (controller.marketError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Text(controller.marketError!,
                  style: TextStyle(color: scheme.error)),
            ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Text(
              '提示：模型文件较大（约 1.1 GB），建议在 Wi-Fi 下下载。'
              '下载支持断点续传，中断后重新点击即可继续。',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModelCard extends StatelessWidget {
  const _ModelCard({
    required this.model,
    required this.controller,
    required this.color,
  });

  final MarketModel model;
  final AppController controller;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final installed = controller.isModelInstalled(model);
    final downloading = controller.downloadingModelId == model.id;
    final progress = downloading ? controller.downloadProgress : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.auto_awesome, color: scheme.primary, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(model.name, style: theme.textTheme.titleMedium),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: scheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(model.source.shortLabel,
                      style: TextStyle(
                        color: scheme.onSecondaryContainer,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      )),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(model.description,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant, height: 1.4)),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _MetaChip(icon: Icons.storage_outlined, label: model.sizeLabel),
                _MetaChip(
                    icon: Icons.memory_outlined,
                    label: model.backend.shortLabel),
                _MetaChip(icon: Icons.gavel_outlined, label: model.license),
                ...model.tags.map(
                  (tag) => _MetaChip(icon: Icons.local_offer_outlined, label: tag),
                ),
              ],
            ),
            if (progress != null) ...<Widget>[
              const SizedBox(height: 14),
              LinearProgressIndicator(value: progress.percent, minHeight: 6),
              const SizedBox(height: 6),
              Text(
                '${progress.fileName} · ${progress.fileIndex}/${progress.fileCount} · '
                '${(progress.percent * 100).toStringAsFixed(0)}%',
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: downloading || installed
                        ? null
                        : () => controller.downloadModel(model),
                    icon: Icon(installed
                        ? Icons.check_circle
                        : Icons.download),
                    label: Text(installed
                        ? '已安装'
                        : (downloading ? '下载中…' : '下载模型')),
                  ),
                ),
                if (installed) ...<Widget>[
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: '删除',
                    icon: Icon(Icons.delete_outline, color: scheme.error),
                    onPressed: () => controller.deleteModel(model),
                  ),
                ],
                if (downloading) ...<Widget>[
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: '取消',
                    icon: Icon(Icons.close, color: scheme.error),
                    onPressed: controller.cancelDownload,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: scheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              )),
        ],
      ),
    );
  }
}
