import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Tappable card used for exclusive choices, ported from GPT Mobile's
/// `DestinationCard`: 20 dp inset, `titleMedium` + 4 dp + `bodyMedium`,
/// `surfaceContainerLow` normally and `secondaryContainer` when selected.
class DestinationCard extends StatelessWidget {
  const DestinationCard({
    Key? key,
    required this.title,
    required this.description,
    required this.onTap,
    this.selected = false,
    this.enabled = true,
    this.leadingIcon,
    this.trailing,
    this.contentPadding = const EdgeInsets.all(20),
  }) : super(key: key);

  final String title;
  final String description;
  final VoidCallback onTap;
  final bool selected;
  final bool enabled;
  final IconData? leadingIcon;
  final Widget? trailing;
  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Color container =
        selected ? palette.secondaryContainer : palette.surfaceContainerLow;
    Color content = selected ? palette.onSecondaryContainer : palette.onSurface;
    Color support =
        selected ? palette.onSecondaryContainer : palette.onSurfaceVariant;
    if (!enabled) {
      content = content.withOpacity(0.55);
      support = support.withOpacity(0.7);
    }

    return Material(
      color: container,
      borderRadius: AppRadius.mediumAll,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: contentPadding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              if (leadingIcon != null) ...<Widget>[
                Icon(leadingIcon, size: 24, color: content),
                const SizedBox(width: 16),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: text.titleMedium!.copyWith(color: content),
                    ),
                    if (description.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: text.bodyMedium!.copyWith(color: support),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 16),
              trailing ??
                  (enabled
                      ? Icon(
                          selected ? Icons.check : Icons.chevron_right,
                          size: 24,
                          color: support,
                        )
                      : Text(
                          '不可用',
                          style: text.labelSmall!.copyWith(color: support),
                        )),
            ],
          ),
        ),
      ),
    );
  }
}

/// Radio row with title and optional description, ported from GPT Mobile's
/// `RadioItem`: 56 dp minimum height, 20 dp horizontal / 12 dp vertical inset.
class RadioRow extends StatelessWidget {
  const RadioRow({
    Key? key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.description,
    this.enabled = true,
  }) : super(key: key);

  final String title;
  final String? description;
  final bool selected;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Color titleColor =
        enabled ? palette.onSurface : palette.onSurface.withOpacity(0.38);
    final Color descColor = enabled
        ? palette.onSurfaceVariant
        : palette.onSurfaceVariant.withOpacity(0.38);

    return InkWell(
      onTap: enabled ? onTap : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: <Widget>[
              IgnorePointer(
                child: Radio<bool>(
                  value: true,
                  groupValue: selected,
                  onChanged: enabled ? (_) {} : null,
                  activeColor: palette.primary,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: text.titleMedium!.copyWith(color: titleColor),
                    ),
                    if (description != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          description!,
                          style: text.bodySmall!.copyWith(color: descColor),
                        ),
                      ),
                  ],
                ),
              ),
              if (selected) Icon(Icons.check, size: 20, color: palette.primary),
            ],
          ),
        ),
      ),
    );
  }
}
