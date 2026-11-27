import 'package:flutter/material.dart';

import '../../data/models/wallpaper_context.dart';

class ContextChips extends StatelessWidget {
  const ContextChips({Key? key, required this.wallpaperContext}) : super(key: key);

  final WallpaperContext wallpaperContext;

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[];
    _add(chips, Icons.calendar_today_outlined, _seasonLabel(wallpaperContext.season));
    _add(chips, Icons.schedule_outlined, wallpaperContext.timeOfDay);
    _add(chips, Icons.cloud_outlined, wallpaperContext.weatherCondition);
    if (wallpaperContext.temperatureC != null) {
      _add(chips, Icons.thermostat_outlined,
          '${wallpaperContext.temperatureC!.toStringAsFixed(0)}°C');
    }
    if (chips.isEmpty) {
      return Text(
        '未注入环境元素',
        style: Theme.of(context).textTheme.bodySmall,
      );
    }
    return Wrap(spacing: 8, runSpacing: 6, children: chips);
  }

  static void _add(List<Widget> chips, IconData icon, String? label) {
    if (label == null || label.isEmpty) return;
    chips.add(
      Chip(
        avatar: Icon(icon, size: 16),
        label: Text(label),
        visualDensity: VisualDensity.compact,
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
