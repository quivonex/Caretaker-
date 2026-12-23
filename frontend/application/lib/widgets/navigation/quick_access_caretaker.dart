
import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';
import 'nav_item.dart';

const String quickAccessLogout = 'logout';

const Color _primary = AppColors.primary;
const Color _primaryDark = AppColors.primaryDark;
const Color _textColor = AppColors.text;
const double _tileIconSize = 36;
const double _tileRadius = 17;
const EdgeInsets _tilePadding = EdgeInsets.symmetric(
  horizontal: 10,
  vertical: 8,
);

const LinearGradient _purpleGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [
    AppColors.primaryLight,
    AppColors.primary,
    AppColors.primaryDark,
    AppColors.primaryDark,
  ],
  stops: [0, 0.35, 0.70, 1],
);

Future<String?> showQuickAccess(
    BuildContext context,
    String title,
    List<NavItem> items, {
      String? selectedPath,
    }) {
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: tr('Close menu'),
    barrierColor: AppColors.text.withAlpha(153),
    transitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (dialogContext, _, __) {
      return _PremiumDrawer(
        title: title,
        items: items,
        selectedPath: selectedPath,
      );
    },
    transitionBuilder: (context, animation, _, child) {
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(-1, 0),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          ),
        ),
        child: child,
      );
    },
  );
}

// Premium drawer layout
class _PremiumDrawer extends StatelessWidget {
  const _PremiumDrawer({
    required this.title,
    required this.items,
    required this.selectedPath,
  });

  final String title;
  final List<NavItem> items;
  final String? selectedPath;

  String _getSection(NavItem item) {
    final label = item.label.toLowerCase();
    final path = item.path.toLowerCase();
    final value = '$label $path';

    if (value.contains('performance') ||
        value.contains('rating') ||
        value.contains('report') ||
        value.contains('analytics')) {
      return 'INSIGHTS';
    }

    if (value.contains('profile') ||
        value.contains('notification') ||
        value.contains('document') ||
        value.contains('setting') ||
        value.contains('account')) {
      return 'ACCOUNT';
    }

    return 'WORKSPACE';
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final screenWidth = media.size.width;

    final drawerWidth = screenWidth >= 600
        ? 365.0
        : screenWidth * 0.82;

    final sections = <String, List<NavItem>>{
      'WORKSPACE': [],
      'INSIGHTS': [],
      'ACCOUNT': [],
    };

    for (final item in items) {
      sections[_getSection(item)]!.add(item);
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        width: drawerWidth,
        height: double.infinity,
        margin: const EdgeInsets.only(left: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryDark.withAlpha(112),
              blurRadius: 25,
              spreadRadius: 2,
              offset: const Offset(5, 0),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(25),
          clipBehavior: Clip.antiAlias,
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.surface,
                  AppColors.tonal,
                  AppColors.tonalBorder,
                  AppColors.background,
                ],
              ),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(
                color: Colors.white,
                width: 2,
              ),
            ),
            child: SafeArea(
              left: false,
              right: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Fixed menu header
                  _MenuHeader(
                    title: title,
                    onClose: () => Navigator.pop(context),
                  ),

                  // Scrollable navigation items
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        12,
                        10,
                        12,
                        12,
                      ),
                      physics: const BouncingScrollPhysics(),
                      children: [
                        for (final section in sections.entries)
                          if (section.value.isNotEmpty) ...[
                            _SectionHeading(
                              title: section.key,
                            ),
                            const SizedBox(height: 8),
                            for (final item in section.value)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: 6,
                                ),
                                child: _MenuTile(
                                  item: item,
                                  selected: selectedPath == item.path,
                                  onTap: () {
                                    Navigator.pop(
                                      context,
                                      item.path,
                                    );
                                  },
                                ),
                              ),
                            const SizedBox(height: 7),
                          ],
                      ],
                    ),
                  ),

                  // Fixed logout button
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      12,
                      8,
                      12,
                      14,
                    ),
                    child: _LogoutButton(
                      onTap: () {
                        Navigator.pop(
                          context,
                          quickAccessLogout,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Gradient menu header banner
class _MenuHeader extends StatelessWidget {
  const _MenuHeader({
    required this.title,
    required this.onClose,
  });

  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(5, 5, 5, 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.background,
            AppColors.tonalBorder,
            AppColors.primaryLight,
          ],
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _WavePainter(
                  color: AppColors.primary.withAlpha(85),
                  showLine: true,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 16,
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: _purpleGradient,
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withAlpha(64),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.menu_rounded,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Menu',
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            color: _primaryDark,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          title.isEmpty ? 'Caretaker ERP' : title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 5),
                  Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: tr('Close menu'),
                      onPressed: onClose,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 36,
                        height: 36,
                      ),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: _primaryDark,
                        size: 23,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Section title with horizontal divider
class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
  });

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 3,
        vertical: 3,
      ),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Divider(
              height: 1,
              thickness: 1,
              color: AppColors.primaryLight,
            ),
          ),
        ],
      ),
    );
  }
}

// Individual navigation card
class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final NavItem item;
  final bool selected;
  final VoidCallback onTap;

  Color _iconColor() {
    final label = item.label.toLowerCase();

    if (label.contains('assignment') ||
        label.contains('performance')) {
      return AppColors.warning;
    }

    if (label.contains('attendance') ||
        label.contains('rating')) {
      return AppColors.info;
    }

    if (label.contains('service') ||
        label.contains('document')) {
      return AppColors.success;
    }

    if (label.contains('profile') ||
        label.contains('notification')) {
      return AppColors.primaryDark;
    }

    return _primary;
  }

  Color _iconBackground() {
    final color = _iconColor();

    return Color.alphaBlend(
      color.withOpacity(0.12),
      Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    final iconColor = _iconColor();

    return Semantics(
      button: true,
      selected: selected,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_tileRadius),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? AppColors.primary.withAlpha(69)
                  : AppColors.primary.withAlpha(25),
              blurRadius: selected ? 10 : 7,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(_tileRadius),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(
              color: selected ? null : Colors.white,
              gradient: selected ? _purpleGradient : null,
              borderRadius: BorderRadius.circular(_tileRadius),
              border: Border.all(
                color: Colors.white,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: InkWell(
              onTap: onTap,
              child: Stack(
                children: [
                  if (selected)
                    const Positioned.fill(
                      child: CustomPaint(
                        painter: _WavePainter(
                          color: Color(0x22FFFFFF),
                        ),
                      ),
                    ),
                  Padding(
                    padding: _tilePadding,
                    child: Row(
                      children: [
                        // Left accent line
                        Container(
                          width: 3.5,
                          height: 27,
                          decoration: BoxDecoration(
                            color: selected
                                ? Colors.white
                                : iconColor.withOpacity(0.65),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        const SizedBox(width: 9),

                        // Colored icon container
                        Container(
                          width: _tileIconSize,
                          height: _tileIconSize,
                          decoration: BoxDecoration(
                            color: selected
                                ? const Color(0x35FFFFFF)
                                : _iconBackground(),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            item.icon,
                            color: selected
                                ? Colors.white
                                : iconColor,
                            size: 21,
                          ),
                        ),
                        const SizedBox(width: 11),

                        // Navigation label
                        Expanded(
                          child: Text(
                            item.label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : _textColor,
                              fontSize: 14,
                              fontWeight: selected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),

                        // Selected check or arrow
                        if (selected)
                          Container(
                            width: 23,
                            height: 23,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              color: _primaryDark,
                              size: 17,
                            ),
                          )
                        else
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.primaryDark,
                            size: 23,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Premium purple gradient logout button
class _LogoutButton extends StatelessWidget {
  const _LogoutButton({
    required this.onTap,
  });

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_tileRadius),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha(85),
            blurRadius: 13,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(_tileRadius),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: _purpleGradient,
            borderRadius: BorderRadius.circular(_tileRadius),
            border: Border.all(
              color: Colors.white,
              width: 1,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                const Positioned.fill(
                  child: CustomPaint(
                    painter: _WavePainter(
                      color: Color(0x25FFFFFF),
                    ),
                  ),
                ),
                Padding(
                  padding: _tilePadding,
                  child: Row(
                    children: [
                      Container(
                        width: _tileIconSize,
                        height: _tileIconSize,
                        decoration: BoxDecoration(
                          color: const Color(0x35FFFFFF),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.logout_rounded,
                          color: Colors.white,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 11),
                      const Expanded(
                        child: Text(
                          'Log out',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Colors.white,
                        size: 23,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Decorative wave used in gradient cards
class _WavePainter extends CustomPainter {
  const _WavePainter({
    required this.color,
    this.showLine = false,
  });

  final Color color;
  final bool showLine;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;

    final wave = Path()
      ..moveTo(width * 0.30, height)
      ..cubicTo(
        width * 0.58,
        height * 0.95,
        width * 0.72,
        height * 0.05,
        width,
        height * 0.58,
      )
      ..lineTo(width, height)
      ..close();

    canvas.drawPath(
      wave,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );

    if (showLine) {
      final line = Path()
        ..moveTo(0, height * 0.83)
        ..cubicTo(
          width * 0.45,
          height * 1.15,
          width * 0.75,
          height * 0.08,
          width,
          height * 0.58,
        );

      canvas.drawPath(
        line,
        Paint()
          ..color = const Color(0xBFFFFFFF)
          ..strokeWidth = 1.3
          ..style = PaintingStyle.stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.showLine != showLine;
  }
}
