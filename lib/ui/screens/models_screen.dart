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

/// Model market tab, laid out like GPT Mobile's `LocalModelsScreen`: one
/// `SettingsSection` per package, 20 dp inner padding, inline download action.
class ModelsScreen extends StatelessWidget {
  const ModelsScreen({
    Key? key,
    required this.controller,
    required this.onIndexChanged,
  }) : super(key: key);

  final AppController controller;
  final ValueChanged<int> onIndexChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final int installed = controller.marketModels
        .where((MarketModel model) => controller.isModelInstalled(model))
        .length;

    return PageScaffold(
      title: '模型',
      subtitle: '已安装 $installed / ${controller.marketModels.length} · '
          '默认使用魔搭（中国大陆直连）',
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
          if (controller.marketError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: palette.errorContainer,
                  borderRadius: AppRadius.mediumAll,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(Icons.error_outline,
                        size: 20, color: palette.onErrorContainer),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        controller.marketError!,
                        style: text.bodyMedium!.copyWith(
                          color: palette.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          SettingsSection(
            title: '下载源',
            children: <Widget>[
              SettingItem(
                leading: const Icon(Icons.public),
                title: '魔搭 ModelScope',
                description: '官方直连，中国大陆无需代理',
                trailing: Text(
                  '默认',
                  style: text.labelMedium!.copyWith(color: palette.primary),
                ),
              ),
              const SectionDivider(),
              SettingItem(
                leading: const Icon(Icons.swap_horiz),
                title: 'HF-Mirror 镜像',
                description: '适用于自定义仓库的备用镜像',
                trailing: Text(
                  '备用',
                  style: text.labelMedium!.copyWith(
                    color: palette.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          for (final MarketModel model in controller.marketModels) ...<Widget>[
            SettingsSection(
              title: model.name,
              children: <Widget>[
                _ModelBody(model: model, controller: controller),
              ],
            ),
            const SizedBox(height: 24),
          ],
          SettingsSection(
            title: '自定义',
            children: <Widget>[
              SettingItem(
                leading: Icon(Icons.add, color: palette.primary),
                title: '添加自定义仓库',
                description: '从魔搭或 HF-Mirror 拉取任意 MNN 仓库',
                showChevron: true,
                onTap: () => _showAddRepoSheet(context),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SettingsSection(
            title: '存储',
            children: <Widget>[
              SettingItem(
                leading: const Icon(Icons.folder_outlined),
                title: '模型目录',
                description: controller.modelsDirectory,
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
                      decoration: const InputDecoration(
                        labelText: '仓库 ID',
                        helperText: '例如 MNN/stable-diffusion-v1-5-mnn',
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  RadioRow(
                    title: '魔搭 ModelScope',
                    description: '默认，国内直连',
                    selected: source == MarketSource.modelScope,
                    onTap: () =>
                        setState(() => source = MarketSource.modelScope),
                  ),
                  RadioRow(
                    title: 'HF-Mirror 镜像',
                    description: 'Hugging Face 国内镜像',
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
                      child: Text(controller.marketLoading ? '解析中…' : '添加'),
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

class _ModelBody extends StatelessWidget {
  const _ModelBody({Key? key, required this.model, required this.controller})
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

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.inventory_2_outlined,
                  size: 16, color: palette.onSurfaceVariant),
              const SizedBox(width: 6),
              Text(
                '${model.sizeLabel} · ${model.backend.shortLabel}',
                style:
                    text.bodySmall!.copyWith(color: palette.onSurfaceVariant),
              ),
              const Spacer(),
              Text(
                model.license,
                style:
                    text.labelSmall!.copyWith(color: palette.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            model.description,
            style: text.bodyMedium!.copyWith(color: palette.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final String tag in model.tags)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: palette.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    tag,
                    style: text.labelSmall!
                        .copyWith(color: palette.onSurfaceVariant),
                  ),
                ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: palette.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  model.source.shortLabel,
                  style: text.labelSmall!
                      .copyWith(color: palette.onSurfaceVariant),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (downloading) ...<Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: progress?.percent,
                minHeight: 4,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    progress == null
                        ? '正在连接…'
                        : '${(progress.percent * 100).toStringAsFixed(0)}% · '
                            '${progress.fileName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall!
                        .copyWith(color: palette.onSurfaceVariant),
                  ),
                ),
                TextButton(
                  onPressed: controller.cancelDownload,
                  child: const Text('取消'),
                ),
              ],
            ),
          ] else if (installed)
            Row(
              children: <Widget>[
                Icon(Icons.check_circle, size: 18, color: palette.primary),
                const SizedBox(width: 6),
                Text(
                  '已下载',
                  style: text.labelLarge!.copyWith(color: palette.primary),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => _confirmDelete(context),
                  child: Text(
                    '删除',
                    style: TextStyle(color: palette.error),
                  ),
                ),
              ],
            )
          else
            SizedBox(
              height: 48,
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => controller.downloadModel(model),
                icon: const Icon(Icons.download, size: 18),
                label: const Text('下载并安装'),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final AppPalette palette = context.palette;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('删除模型'),
        content: Text('将删除 ${model.name} 的全部本地文件，可重新下载。'),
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
