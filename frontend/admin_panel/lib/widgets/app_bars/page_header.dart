import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';

/// Outer spacing of a page.
EdgeInsets pagePadding(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 700
        ? const EdgeInsets.all(14)
        : const EdgeInsets.all(24);

/// Tells the pages inside the shell which heading to show.
/// A null [title] hides the heading.
class PageHeaderScope extends InheritedWidget {
  const PageHeaderScope({
    super.key,
    required this.title,
    this.subtitle,
    required super.child,
  });

  final String? title;
  final String? subtitle;

  static PageHeaderScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PageHeaderScope>();

  @override
  bool updateShouldNotify(PageHeaderScope oldWidget) =>
      title != oldWidget.title || subtitle != oldWidget.subtitle;
}

/// Title and description of the current page, with its main buttons.
class SectionPageHeader extends StatelessWidget {
  const SectionPageHeader({super.key, this.actions = const []});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final scope = PageHeaderScope.maybeOf(context);
    final title = scope?.title;
    if (title == null) return const SizedBox.shrink();
    final subtitle = scope?.subtitle;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: AppColors.text,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
        ],
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: actions.isEmpty
          ? Align(alignment: Alignment.centerLeft, child: text)
          : SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 12,
                children: [
                  text,
                  Wrap(spacing: 10, runSpacing: 10, children: actions),
                ],
              ),
            ),
    );
  }
}

/// White app bar of screens opened on top of the shell.
class PanelAppBar extends StatelessWidget implements PreferredSizeWidget {
  const PanelAppBar({super.key, required this.title});

  final String title;

  @override
  Size get preferredSize => const Size.fromHeight(58);

  @override
  Widget build(BuildContext context) => AppBar(
        toolbarHeight: 58,
        backgroundColor: AppColors.surface,
        shape: const Border(bottom: BorderSide(color: AppColors.border)),
        title: Text(title),
      );
}
