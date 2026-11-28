import 'dart:io';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Shows a generated wallpaper file, or a quiet tonal placeholder before the
/// first generation. The placeholder uses a 40 dp primary icon and a single
/// `bodyMedium` line so it never looks oversized next to the surrounding text.
class WallpaperImage extends StatelessWidget {
  const WallpaperImage({
    Key? key,
    this.filePath,
    this.fit = BoxFit.cover,
    this.iconSize = 40,
    this.placeholderText = '首次生成后，这里会显示你的专属壁纸',
  }) : super(key: key);

  final String? filePath;
  final BoxFit fit;
  final double iconSize;
  final String placeholderText;

  @override
  Widget build(BuildContext context) {
    if (filePath != null && filePath!.isNotEmpty) {
      final File file = File(filePath!);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: fit,
          width: double.infinity,
          height: double.infinity,
          errorBuilder:
              (BuildContext context, Object error, StackTrace? stack) =>
                  _placeholder(context),
        );
      }
    }
    return _placeholder(context);
  }

  Widget _placeholder(BuildContext context) {
    final AppPalette palette = context.palette;
    return Container(
      color: palette.surfaceContainerLow,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.auto_awesome, size: iconSize, color: palette.primary),
          const SizedBox(height: 16),
          Text(
            placeholderText,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodyMedium!
                .copyWith(color: palette.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
