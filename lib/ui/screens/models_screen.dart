import 'package:flutter/material.dart';

import '../../data/models/inference_backend.dart';
import '../../data/models/market_model.dart';
import '../../services/model_market/model_download_service.dart';
import '../../state/app_controller.dart';
import '../components/page_header.dart';
import '../components/selection_card.dart';
import '../components/setting_item.dart';
import '../components/settings_section.dart';
import '../theme/app_theme.dart';

/// Model tab: 48 packages, grouped by family, filtered by a search field.
/// Each card is a name, one meta line and one action — the repository blurb and
/// the tag list said nothing the name did not already say.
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
  final TextEditingController _query = TextEditingController();

  AppController get controller => widget.controller;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final int installed = controller.marketModels
        .where((MarketModel model) => controller.isModelInstalled(model))
        .length;
    final String query = _query.text.trim().toLowerCase();
    final List<MarketModel> visible = controller.marketModels
        .where((MarketModel model) =>
            query.isEmpty ||
            model.name.toLowerCase().contains(query) ||
            model.family.toLowerCase().contains(query))
        .toList();
    final Map<String, List<MarketModel>> groups = <String, List<MarketModel>>{};
    for (final MarketModel model in visible) {
      groups.putIfAbsent(model.family, () => <MarketModel>[]).add(model);
    }

    return PageScaffold(
      title: '模型',
      subtitle: '已安装 $installed / ${controller.marketModels.length}',
      actions: <Widget>[
        IconButton(
          tooltip: '刷新',
          onPressed: controller.refreshMarket,
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 24),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _query,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: '搜索',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          if (controller.marketError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: palette.errorContainer,
                  borderRadius: AppRadius.mediumAll,
                ),
                child: Text(
                  controller.marketError!,
                  style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                        color: palette.onErrorContainer,
                      ),
                ),
              ),
            ),
          for (final MapEntry<String, List<MarketModel>> group
              in groups.entries) ...<Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(
                group.key,
                style: Theme.of(context).textTheme.titleSmall!.copyWith(
                      color: palette.onSurfaceVariant,
                    ),
              ),
            ),
            for (final MarketModel model in group.value)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: _ModelCard(model: model, controller: controller),
              ),
          ],
          if (visible.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                '无匹配',
                style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                      color: palette.onSurfaceVariant,
                    ),
              ),
            ),
          SettingsSection(
            children: <Widget>[
              SettingItem(
                leading: Icon(Icons.add, color: palette.primary),
                title: '添加仓库',
                showChevron: true,
                onTap: () => _showAddRepoSheet(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showAddRepoSheet(BuildContext context) async {
    final TextEditingController repo =
        TextEditingController(text: 'MNN/stable-diffusion-v1-5-mnn');
    MarketSource source = MarketSource.modelScope;
    final AppPalette palette = context.palette;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 12,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Center(
                    child: Container(
                      width: 32,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: palette.outlineVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    child: Text(
                      '添加仓库',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: TextField(
                      controller: repo,
                      decoration: const InputDecoration(labelText: '仓库 ID'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  RadioRow(
                    title: '魔搭',
                    selected: source == MarketSource.modelScope,
                    onTap: () =>
                        setState(() => source = MarketSource.modelScope),
                  ),
                  RadioRow(
                    title: 'HF-Mirror',
                    selected: source == MarketSource.hfMirror,
                    onTap: () => setState(() => source = MarketSource.hfMirror),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        controller.addCustomRepo(
                          repoId: repo.text,
                          source: source,
                        );
                      },
                      child: Text(controller.marketLoading ? '解析中' : '添加'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    repo.dispose();
  }
}

class _ModelCard extends StatelessWidget {
  const _ModelCard({Key? key, required this.model, required this.controller})
      : super(key: key);

  final MarketModel model;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final bool installed = controller.isModelInstalled(model);
    final bool downloading = controller.downloadingModelId == model.id;
    final DownloadProgress? progress =
        downloading ? controller.downloadProgress : null;

    final Widget action;
    if (installed) {
      action = Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.check_circle, size: 16, color: palette.primary),
          const SizedBox(width: 4),
          Text(
            '已下载',
            style: text.labelLarge!.copyWith(color: palette.primary),
          ),
          IconButton(
            tooltip: '删除',
            onPressed: () => _confirmDelete(context),
            icon: Icon(Icons.delete_outline, size: 20, color: palette.error),
          ),
        ],
      );
    } else {
      action = OutlinedButton.icon(
        onPressed: () => controller.downloadModel(model),
        icon: const Icon(Icons.download, size: 16),
        label: const Text('下载'),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          minimumSize: const Size(0, 36),
          textStyle: text.labelLarge,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      );
    }

    return Material(
      color: palette.surfaceContainerLow,
      borderRadius: AppRadius.mediumAll,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        model.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleMedium!
                            .copyWith(color: palette.onSurface),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${model.sizeLabel} · ${model.backend.shortLabel}',
                        style: text.bodySmall!
                            .copyWith(color: palette.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (downloading)
                  TextButton(
                    onPressed: controller.cancelDownload,
                    child: const Text('取消'),
                  )
                else
                  action,
              ],
            ),
            if (downloading) ...<Widget>[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: progress?.percent,
                  minHeight: 4,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                progress == null
                    ? '连接中'
                    : '${(progress.percent * 100).toStringAsFixed(0)}%',
                style:
                    text.bodySmall!.copyWith(color: palette.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final AppPalette palette = context.palette;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('删除模型'),
        content: Text('${model.name} 将从本地移除。'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('删除', style: TextStyle(color: palette.error)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.deleteModel(model);
    }
  }
}
