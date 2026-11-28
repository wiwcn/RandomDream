import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Top area of a tab screen: an optional row of icon actions followed by a
/// large `headlineMedium` title, matching the expanded state of GPT Mobile's
/// `LargeTopAppBar` (28 sp title, 16 dp leading inset, transparent on the
/// background colour).
class PageHeader extends StatelessWidget {
  const PageHeader({
    Key? key,
    required this.title,
    this.subtitle,
    this.actions = const <Widget>[],
    this.leading,
  }) : super(key: key);

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            height: 48,
            child: Row(
              children: <Widget>[
                if (leading != null) leading!,
                const Spacer(),
                ...actions,
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 4, bottom: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.headlineMedium!.copyWith(
                    color: palette.onBackground,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium!.copyWith(
                        color: palette.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Standard screen shell for the tab pages: background colour, safe area and
/// the [PageHeader] pinned above a scrolling body.
class PageScaffold extends StatelessWidget {
  const PageScaffold({
    Key? key,
    required this.title,
    required this.body,
    this.subtitle,
    this.actions = const <Widget>[],
    this.leading,
    this.floatingActionButton,
  }) : super(key: key);

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget? leading;
  final Widget body;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            PageHeader(
              title: title,
              subtitle: subtitle,
              actions: actions,
              leading: leading,
            ),
            Expanded(child: body),
          ],
        ),
      ),
      floatingActionButton: floatingActionButton,
    );
  }
}
