import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Centred empty / error state, ported from GPT Mobile's `EmptyErrorState`:
/// a `headlineSmall` title, 8 dp gap, `bodyMedium` description and an optional
/// 48 dp full-width action button capped at 360 dp.
class EmptyState extends StatelessWidget {
  const EmptyState({
    Key? key,
    required this.title,
    required this.description,
    this.icon,
    this.actionLabel,
    this.onAction,
    this.isError = false,
  }) : super(key: key);

  final String title;
  final String description;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: isError
                      ? palette.errorContainer
                      : palette.secondaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 40,
                  color: isError
                      ? palette.onErrorContainer
                      : palette.onSecondaryContainer,
                ),
              ),
              const SizedBox(height: 24),
            ],
            Text(
              title,
              textAlign: TextAlign.center,
              style: text.headlineSmall!.copyWith(color: palette.onSurface),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: Text(
                description,
                textAlign: TextAlign.center,
                style:
                    text.bodyMedium!.copyWith(color: palette.onSurfaceVariant),
              ),
            ),
            if (actionLabel != null && onAction != null) ...<Widget>[
              const SizedBox(height: 24),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: onAction,
                    child: Text(actionLabel!),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
