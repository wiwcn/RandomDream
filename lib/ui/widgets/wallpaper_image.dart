import 'dart:io';

import 'package:flutter/material.dart';

/// Displays a generated wallpaper file, with a painted placeholder when no
/// image has been generated yet or when the file has been removed.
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
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isNight
              ? const <Color>[Color(0xFF0B1026), Color(0xFF2B3A67)]
              : const <Color>[Color(0xFF9BB8E8), Color(0xFFF3E6D0)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              isNight ? Icons.nights_stay_outlined : Icons.auto_awesome_outlined,
              size: 56,
              color: Theme.of(context).colorScheme.onPrimaryContainer.withOpacity(0.7),
            ),
            const SizedBox(height: 12),
            Text(
              '首次生成后，这里会显示你的专属壁纸',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withOpacity(0.85),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
