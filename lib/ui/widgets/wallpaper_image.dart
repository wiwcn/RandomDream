import 'dart:io';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Displays a generated wallpaper file. When there is no image yet, shows a
/// plain Material 3 surface placeholder (tonal surface + primary icon),
/// matching the clean, card-free look of GPT Mobile.
class WallpaperImage extends StatelessWidget {
  const WallpaperImage({
    Key? key,
    this.filePath,
    this.seed = 0,
    this.isNight = false,
    this.fit = BoxFit.cover,
  }) : super(key: key);

  final String? filePath;
  final int seed;
  final bool isNight;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (filePath != null && filePath!.isNotEmpty) {
      final file = File(filePath!);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: fit,
          errorBuilder: (_, __, ___) => _placeholder(context),
        );
      }
    }
    return _placeholder(context);
  }

  Widget _placeholder(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final container = isDark
        ? AppTheme.darkSurfaceContainer
        : AppTheme.lightSurfaceContainer;
    return Container(
      color: container,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.auto_awesome,
              size: 56,
              color: scheme.primary.withOpacity(0.7),
            ),
            const SizedBox(height: 16),
            Text(
              '首次生成后，这里会显示你的专属壁纸',
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}
