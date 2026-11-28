import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// One row inside a [SettingsSection], equivalent to a Material 3 `ListItem`
/// as used by GPT Mobile: 56 dp minimum height for a single line, 72 dp with
/// supporting text, 16 dp horizontal inset and a 24 dp trailing chevron.
class SettingItem extends StatelessWidget {
  const SettingItem({
    Key? key,
    required this.title,
    this.description,
    this.leading,
    this.trailing,
    this.showChevron = false,
    this.onTap,
    this.enabled = true,
    this.contentPadding =
        const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  }) : super(key: key);

  final String title;
  final String? description;
  final Widget? leading;
  final Widget? trailing;
  final bool showChevron;
  final VoidCallback? onTap;
  final bool enabled;
  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Color titleColor =
        enabled ? palette.onSurface : palette.onSurface.withOpacity(0.38);
    final Color supportColor = enabled
        ? palette.onSurfaceVariant
        : palette.onSurfaceVariant.withOpacity(0.38);

    final Widget row = Padding(
      padding: contentPadding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          if (leading != null) ...<Widget>[
            IconTheme(
              data: IconThemeData(
                size: 24,
                color: enabled
                    ? palette.onSurfaceVariant
                    : palette.onSurfaceVariant.withOpacity(0.38),
              ),
              child: leading!,
            ),
            const SizedBox(width: 16),
          ],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyLarge!.copyWith(color: titleColor),
                ),
                if (description != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium!.copyWith(color: supportColor),
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...<Widget>[
            const SizedBox(width: 16),
            trailing!,
          ],
          if (showChevron) ...<Widget>[
            const SizedBox(width: 16),
            Icon(
              Icons.chevron_right,
              size: 24,
              color: supportColor,
            ),
          ],
        ],
      ),
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: description == null ? 56 : 72),
          child: row,
        ),
      ),
    );
  }
}
