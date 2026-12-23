import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';
import '../common/brand_mark.dart';
import 'nav_item.dart';

const String quickAccessLogout = 'logout';

const Color _drawerBackground = Color(0xFFF4F9F8);

const List<(Color, Color)> _menuColors = [
  (Color(0xFFDAE6E4), AppColors.primary),
  (Color(0xFFF3EEE5), AppColors.orangeAccent),
  (Color(0xFFD8E6E4), Color(0xFF285F59)),
  (Color(0xFFF7ECF0), Color(0xFFA45A6A)),
  (Color(0xFFE8EFEE), AppColors.tealDark),
  (Color(0xFFDBE8E6), Color(0xFF2D6C65)),
  (Color(0xFFEAF4F3), Color(0xFF3C8D84)),
];

// =====================================================
// OPEN DRAWER
// =====================================================

Future<String?> showQuickAccess(
    BuildContext context,
    String title,
    List<NavItem> items,
    ) {
  final currentPath =
      ModalRoute.of(context)?.settings.name ?? '/';

  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: tr('Close navigation drawer'),
    barrierColor: Colors.black45,
    transitionDuration: const Duration(milliseconds: 320),

    transitionBuilder: (context, animation, _, child) {
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(-1, 0),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          ),
        ),
        child: child,
      );
    },

    pageBuilder: (dialog, _, __) {
      final screenWidth = MediaQuery.sizeOf(dialog).width;

      return Align(
        alignment: Alignment.centerLeft,
        child: SizedBox(
          width: (screenWidth * 0.85)
              .clamp(0.0, 340.0)
              .toDouble(),
          height: double.infinity,
          child: Material(
            color: _drawerBackground,
            elevation: 18,
            shadowColor: AppColors.primaryDark,
            borderRadius: const BorderRadius.only(
              topRight: Radius.circular(26),
              bottomRight: Radius.circular(26),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [

                // PREMIUM HEADER

                _PremiumDrawerHeader(
                  title: title,
                  onClose: () => Navigator.pop(dialog),
                ),

                // MENU LIST

                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      18, 12, 18, 12,
                    ),
                    itemCount: items.length,
                    separatorBuilder: (_, __) =>
                    const SizedBox(height: 5),
                    itemBuilder: (context, index) {
                      final item = items[index];

                      return _PremiumMenuTile(
                        item: item,
                        selected: currentPath == item.path,
                        colors: _menuColors[
                        index % _menuColors.length],
                        onTap: () => Navigator.pop(
                          dialog,
                          item.path,
                        ),
                      );
                    },
                  ),
                ),

                // LOGOUT BUTTON

                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    20, 10, 20, 12,
                  ),
                  child: Material(
                    color: const Color(0xFFF7ECF1),
                    borderRadius: BorderRadius.circular(16),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Navigator.pop(
                        dialog,
                        quickAccessLogout,
                      ),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.logout_rounded,
                              color: AppColors.danger,
                              size: 24,
                            ),
                            SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                'Log out',
                                style: TextStyle(
                                  color: AppColors.danger,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.danger,
                              size: 21,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // DECORATIVE BOTTOM WAVE

                SizedBox(
                  height: 32,
                  child: CustomPaint(
                    painter: _BottomWavePainter(),
                    child: const SizedBox.expand(),
                  ),
                ),

                Container(
                  height: MediaQuery.paddingOf(dialog).bottom,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

// =====================================================
// PREMIUM DRAWER HEADER
// =====================================================

class _PremiumDrawerHeader extends StatelessWidget {
  const _PremiumDrawerHeader({
    required this.title,
    required this.onClose,
  });

  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 650;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1D3835),
            AppColors.primaryDark,
            AppColors.primary,
            Color(0xFF4D867E),
          ],
        ),
      ),
      child: Stack(
        children: [

          // BACKGROUND DECORATION

          Positioned(
            top: -65,
            right: -55,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
          ),

          Positioned(
            bottom: 15,
            left: -65,
            child: Container(
              width: 220,
              height: 180,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(100),
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
          ),

          SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [

                // EXISTING LOGO AND TITLE

                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    18, 12, 10, 4,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: const Center(
                          child: BrandMark(size: 38),
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFFDAE6E4),
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),

                            const SizedBox(height: 4),

                            const Text(
                              'Quick Access',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        ),
                      ),

                      IconButton(
                        tooltip: tr('Close drawer'),
                        onPressed: onClose,
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                ),

                // HEALTHCARE ILLUSTRATION

                SizedBox(
                  height: compact ? 90 : 145,
                  child: const Align(
                    alignment: Alignment.bottomRight,
                    child: _HealthcareIllustration(),
                  ),
                ),

                // HEADER WAVE

                SizedBox(
                  height: 22,
                  child: CustomPaint(
                    painter: _HeaderWavePainter(),
                    child: const SizedBox.expand(),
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

// =====================================================
// HEALTHCARE HEART ILLUSTRATION
// =====================================================

class _HealthcareIllustration extends StatelessWidget {
  const _HealthcareIllustration();

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/care_heart.png',
      width: double.infinity,
      fit: BoxFit.contain,
      alignment: Alignment.bottomRight,
    );
  }
}

// =====================================================
// PREMIUM MENU TILE
// =====================================================

class _PremiumMenuTile extends StatelessWidget {
  const _PremiumMenuTile({
    required this.item,
    required this.selected,
    required this.colors,
    required this.onTap,
  });

  final NavItem item;
  final bool selected;
  final (Color, Color) colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 9,
            ),
            decoration: BoxDecoration(
              gradient: selected
                  ? const LinearGradient(
                colors: [
                  Color(0xFFC4DAD7),
                  Color(0xFFACC9C5),
                ],
              )
                  : null,
              color: selected
                  ? null
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [

                // PASTEL MENU ICON

                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.45)
                        : colors.$1,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    selected
                        ? item.selectedIcon ?? item.icon
                        : item.icon,
                    size: 23,
                    color: selected
                        ? AppColors.primary
                        : colors.$2,
                  ),
                ),

                const SizedBox(width: 14),

                // MENU TITLE

                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected
                          ? AppColors.primaryDark
                          : AppColors.text,
                      fontSize: 14,
                      fontWeight: selected
                          ? FontWeight.w800
                          : FontWeight.w600,
                    ),
                  ),
                ),

                const SizedBox(width: 6),

                Icon(
                  Icons.chevron_right_rounded,
                  size: 21,
                  color: selected
                      ? AppColors.primary
                      : AppColors.primaryDark,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =====================================================
// HEADER WAVE PAINTER
// =====================================================

class _HeaderWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final backPaint = Paint()
      ..color = const Color(0xFFB6D0CD);

    final backPath = Path()
      ..moveTo(0, size.height * 0.65)
      ..cubicTo(
        size.width * 0.30,
        -18,
        size.width * 0.60,
        size.height * 1.5,
        size.width,
        0,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(backPath, backPaint);

    final frontPaint = Paint()
      ..color = _drawerBackground;

    final frontPath = Path()
      ..moveTo(0, size.height)
      ..cubicTo(
        size.width * 0.30,
        -2,
        size.width * 0.60,
        size.height * 1.65,
        size.width,
        size.height * 0.35,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(frontPath, frontPaint);
  }

  @override
  bool shouldRepaint(
      covariant _HeaderWavePainter oldDelegate,
      ) => false;
}

// =====================================================
// BOTTOM WAVE PAINTER
// =====================================================

class _BottomWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final lightPaint = Paint()
      ..color = const Color(0xFFBED5D2);

    final lightPath = Path()
      ..moveTo(0, size.height * 0.25)
      ..cubicTo(
        size.width * 0.30,
        -10,
        size.width * 0.55,
        size.height * 1.6,
        size.width,
        size.height * 0.1,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(lightPath, lightPaint);

    final gradientPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          AppColors.primaryDark,
          AppColors.primary,
          Color(0xFF4D867E),
        ],
      ).createShader(
        Rect.fromLTWH(
          0, 0, size.width, size.height,
        ),
      );

    final darkPath = Path()
      ..moveTo(0, size.height * 0.65)
      ..cubicTo(
        size.width * 0.35,
        -5,
        size.width * 0.65,
        size.height * 1.6,
        size.width,
        size.height * 0.65,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(darkPath, gradientPaint);
  }

  @override
  bool shouldRepaint(
      covariant _BottomWavePainter oldDelegate,
      ) => false;
}
