import 'package:flutter/material.dart';

import '../../data/models/wallpaper_context.dart';

/// Material 3 tonal chips that visualize the contextual elements injected
/// into the prompt (season / time / weather / temperature). Styled after the
/// plain, card-free MD3 language in GPT Mobile - no glass, no gradients.
class ContextChips extends StatelessWidget {
  const ContextChips({Key? key, required this.wallpaperContext})
      : super(key: key);

  final WallpaperContext wallpaperContext;

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[];
    _add(context, chips, Icons.calendar_today_outlined,
        _seasonLabel(wallpaperContext.season));
    _add(context, chips, Icons.schedule_outlined, wallpaperContext.timeOfDay);
    _add(context, chips, Icons.cloud_outlined,
        wallpaperContext.weatherCondition);
    if (wallpaperContext.temperatureC != null) {
      _add(context, chips, Icons.thermostat_outlined,
          '${wallpaperContext.temperatureC!.toStringAsFixed(0)}°C');
    }
    if (chips.isEmpty) {
      return Text('未注入环境元素', style: Theme.of(context).textTheme.bodySmall);
    }
    return Wrap(spacing: 8, runSpacing: 8, children: chips);
  }

  void _add(BuildContext context, List<Widget> chips, IconData icon, String? label) {
    if (label == null || label.isEmpty) return;
    final scheme = Theme.of(context).colorScheme;
    chips.add(
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: scheme.secondaryContainer,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 16, color: scheme.onSecondaryContainer),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: scheme.onSecondaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _seasonLabel(String? season) {
    switch (season) {
      case 'spring':
        return '春季';
      case 'summer':
        return '夏季';
      case 'autumn':
        return '秋季';
      case 'winter':
        return '冬季';
      default:
        return season ?? '';
    }
  }
}
