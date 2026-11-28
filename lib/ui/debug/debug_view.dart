import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../services/debug_log.dart';
import '../../services/platform/random_dream_platform.dart';
import '../theme/app_theme.dart';

/// 调试日志查看/导出页。日志落盘在应用私有目录，可复制或通过系统分享导出，
/// 便于在没有 logcat 的场景排查原生推理崩溃。
class DebugView extends StatefulWidget {
  const DebugView({Key? key}) : super(key: key);

  @override
  State<DebugView> createState() => _DebugViewState();
}

class _DebugViewState extends State<DebugView> {
  final RandomDreamPlatform _platform = RandomDreamPlatform();
  String _content = '正在读取…';
  String _path = '—';
  String _size = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final content = await debugLog.read();
    final f = await debugLog.file;
    int bytes = 0;
    try {
      if (f != null && f.existsSync()) bytes = await f.length();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _content = content;
      _path = f?.path ?? '不可用';
      _size = bytes > 0 ? '${(bytes / 1024).toStringAsFixed(1)} KB' : '';
      _loading = false;
    });
  }

  Future<void> _clear() async {
    await debugLog.clear();
    await _reload();
    _toast('已清空');
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _content));
    _toast('已复制到剪贴板');
  }

  Future<void> _share() async {
    try {
      // 合并内存缓冲与磁盘内容，确保最后一步日志一并带出。
      final dir = await getApplicationSupportDirectory();
      final bundle = File(p.join(dir.path, 'randomdream_debug.log'));
      final buffer = debugLog.entries.map((e) => e.format()).join('\n');
      await bundle.writeAsString(
        '$_content\n===== MEMORY BUFFER =====\n$buffer\n',
      );
      final ok = await _platform.shareFile(bundle.path);
      if (!ok && mounted) _toast('当前设备不支持分享');
    } catch (e) {
      debugLog.error('debugView', 'share failed: $e');
      if (mounted) _toast('导出失败');
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        title: const Text('调试日志'),
        backgroundColor: palette.background,
        leading: IconButton(
          tooltip: '返回',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back),
        ),
        actions: <Widget>[
          IconButton(
            tooltip: '刷新',
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: '复制全部',
            onPressed: _copy,
            icon: const Icon(Icons.copy_all),
          ),
          IconButton(
            tooltip: '分享',
            onPressed: _share,
            icon: const Icon(Icons.ios_share),
          ),
          IconButton(
            tooltip: '清空',
            onPressed: _clear,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            color: palette.surfaceContainerLow,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '记录启动、下载、推理与错误。关键操作前会先写检查点，'
                  '原生崩溃后重新打开即可看到最后一步。',
                  style: text.bodyMedium?.copyWith(color: palette.onSurfaceVariant),
                ),
                const SizedBox(height: 6),
                Text(
                  '开启 · $_path $_size',
                  style: text.bodySmall?.copyWith(color: palette.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: SelectableText(
                      _content.isEmpty ? '（暂无日志）' : _content,
                      style: text.bodySmall?.copyWith(
                        fontFamily: 'monospace',
                        color: palette.onSurface,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
