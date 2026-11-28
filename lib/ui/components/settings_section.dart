import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A titled group of rows on a tonal Material 3 surface.
///
/// Mirrors GPT Mobile's `SettingsSection`: the title is a `titleSmall` label in
/// `onSurfaceVariant`, the body sits on `surfaceContainerLow` with a 20 dp
/// radius, and the whole block is inset 16 dp from the screen edge.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    Key? key,
    this.title,
    required this.children,
    this.trailing,
  }) : super(key: key);

  final String? title;
  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (title != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      title!,
                      style: Theme.of(context).textTheme.titleSmall!.copyWith(
                            color: palette.onSurfaceVariant,
                          ),
                    ),
                  ),
                  if (trailing != null) trailing!,
                ],
              ),
            ),
          Material(
            color: palette.surfaceContainerLow,
            borderRadius: AppRadius.mediumAll,
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

/// A full-width divider used between rows inside a [SettingsSection].
class SectionDivider extends StatelessWidget {
  const SectionDivider({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 16,
      endIndent: 16,
      color: context.palette.outlineVariant.withOpacity(0.6),
    );
  }
}
