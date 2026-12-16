import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../utils/app_colors.dart';
import '../common/brand_mark.dart';
import '../common/design_variant.dart';

/// Round back button, divider and brand mark at the start of an inner page.
class PageLeading extends StatelessWidget {
  const PageLeading({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 3),
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.tonal,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.12),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Tooltip(
            message: 'Back',
            child: InkWell(
              borderRadius: BorderRadius.circular(50),
              onTap: onBack,
              child: const Align(
                child: Icon(Icons.chevron_left_rounded,
                    size: 42, color: AppColors.primary),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(width: 10),
      Container(width: 1, height: 48, color: AppColors.border),
      const SizedBox(width: 11),
      const BrandMark(size: 42),
      const SizedBox(width: 10),
    ],
  );
}

/// Small app name above the page title.
class PageTitle extends StatelessWidget {
  const PageTitle({super.key, required this.title, this.eyebrow = 'Caretaker'});

  final String title;
  final String eyebrow;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          eyebrow,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style?.copyWith(
              color: AppColors.primary, fontWeight: FontWeight.w900),
        ),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style?.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.text),
        ),
      ],
    );
  }
}

/// App bar of a page opened on top of a section.
class PageAppBar extends StatelessWidget implements PreferredSizeWidget {
  const PageAppBar(
    this.title, {
    super.key,
    this.useCaretakerStyle = false,
    this.icon = Icons.article_outlined,
  });

  final String title;
  final bool useCaretakerStyle;

  /// Icon shown by the caretaker design's compact header.
  final IconData icon;

  @override
  Size get preferredSize => Size.fromHeight(useCaretakerStyle ? 66 : 68);

  @override
  Widget build(BuildContext context) {
    if (useCaretakerDesign(context)) {
      return CompactPageHeader(
        title,
        icon: useCaretakerStyle ? Icons.login_rounded : icon,
      );
    }
    if (useCaretakerStyle) {
      return _CaretakerHeader(
        appTitle: 'Caretaker ERP',
        pageTitle: title,
        isHome: false,
        onBack: () => Navigator.maybePop(context),
        leadingAction: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            gradient: AppColors.headerGradient,
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(Icons.login_rounded, color: Colors.white),
        ),
      );
    }
    return AppBar(
      toolbarHeight: 68,
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      automaticallyImplyLeading: false,
      leading: IconButton(
        tooltip: 'Back',
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () => Navigator.maybePop(context),
      ),
      centerTitle: true,
      title: Text(title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Colors.white, fontWeight: FontWeight.w600)),
    );
  }
}

/// Shared shell header. Presentation only; navigation is supplied by callbacks.
class ShellPageHeader extends StatelessWidget implements PreferredSizeWidget {
  const ShellPageHeader({super.key, required this.appTitle, required this.pageTitle,
    required this.selectedPath, required this.isCaretaker, required this.showNotifications,
    required this.hasUnread, required this.notificationSelected, required this.onBack,
    required this.onMenu, required this.onNotifications, required this.onProfile});

  final String appTitle, pageTitle, selectedPath;
  final bool isCaretaker, showNotifications, hasUnread, notificationSelected;
  final VoidCallback onBack, onMenu, onNotifications, onProfile;

  @override
  Size get preferredSize => Size.fromHeight(isCaretaker ? 88 : 68);

  @override
  Widget build(BuildContext context) {
    final isHome = selectedPath == '/';
    return isCaretaker ? _floatingHeader(context) : AppBar(
      toolbarHeight: 68,
      automaticallyImplyLeading: false,
      leadingWidth: isHome ? 68 : 125,
      leading: isHome
          ? const Padding(
        padding: EdgeInsets.only(left: 16),
        child: Center(child: BrandMark(size: 40)),
      )
          : PageLeading(onBack: onBack),
      titleSpacing: isHome ? 10 : 0,
      title: isHome
          ? _homeTitle(context)
          : PageTitle(title: pageTitle, eyebrow: appTitle),
      actions: [
        if (showNotifications)
          IconButton(
            tooltip: 'Notifications',
            icon: Icon(selectedPath == '/notifications'
                ? Icons.notifications_rounded
                : Icons.notifications_outlined),
            onPressed: onNotifications,
          ),
        IconButton(
          tooltip: 'Menu',
          color: AppColors.primary,
          icon: const Icon(Icons.menu_rounded),
          onPressed: onMenu,
        ),
        Padding(
          padding: const EdgeInsets.only(left: 2, right: 16),
          child: Material(
            color: selectedPath == '/profile'
                ? AppColors.tonal
                : AppColors.primaryDark,
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onProfile,
              child: Tooltip(
                message: 'Profile',
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(Icons.person_rounded,
                      size: 22,
                      color: selectedPath == '/profile'
                          ? AppColors.primary
                          : Colors.white),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _notificationBell(BuildContext context) {
    final selected = notificationSelected;
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero : const Duration(milliseconds: 220);
    return Semantics(
      label: hasUnread ? 'Unread notifications available' : 'Notifications',
      child: SizedBox(
        width: 34,
        height: 34,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: duration,
              decoration: BoxDecoration(
                color: selected ? AppColors.tonal : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: AnimatedSwitcher(
                  duration: duration,
                  transitionBuilder: (child, animation) => ScaleTransition(
                    scale: animation, child: child,
                  ),
                  child: selected
                      ? ShaderMask(
                    key: const ValueKey(true),
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (bounds) => const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.primaryLight, AppColors.primary, AppColors.primaryDark],
                    ).createShader(bounds),
                    child: const Icon(Icons.notifications_rounded, size: 22, color: Colors.white),
                  )
                      : const Icon(Icons.notifications_outlined,
                      key: ValueKey(false), size: 22, color: AppColors.primary),
                ),
              ),
            ),
            if (hasUnread)
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: const Color(0xFFBA7979),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }


  Widget _homeTitle(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          appTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.labelMedium?.copyWith(
              color: AppColors.primary, fontWeight: FontWeight.w600),
        ),
        Text(
          'My Dashboard',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
        ),
      ],
    );
  }

  Widget _floatingHeader(BuildContext context) => _CaretakerHeader(
    appTitle: appTitle,
    pageTitle: pageTitle,
    isHome: selectedPath == '/',
    onBack: onBack,
    leadingAction: _menuButton(),
    trailingActions: _actionCapsule(context),
  );

  Widget _menuButton() {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withValues(alpha: 0.24), blurRadius: 8,
              offset: Offset(0, 4)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(15),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.primaryLight, AppColors.primary, AppColors.primaryDark],
            ),
          ),
          child: InkWell(
            onTap: onMenu,
            child: const Tooltip(
              message: 'Menu',
              child: Center(
                child: Icon(Icons.menu_rounded, size: 35, color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _actionCapsule(BuildContext context) {
    return SizedBox(
      width: showNotifications ? 98 : 48,
      height: 52,
      child: Stack(
        alignment: Alignment.centerRight,
        children: [
          Positioned.fill(
            top: 6,
            bottom: 6,
            right: 4,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
          Row(
            children: [
              if (showNotifications) ...[
                _capsuleAction(context, 'Notifications',
                    onNotifications),
                Container(width: 1, height: 22, color: AppColors.border),
              ],
              const Spacer(),
              Tooltip(
                message: 'Profile',
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: AppColors.primary.withValues(alpha: 0.20), blurRadius: 8,
                          offset: Offset(0, 3)),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: Ink(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.primaryLight, AppColors.primary, AppColors.primaryDark],
                          stops: [0, 0.55, 1],
                        ),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onProfile,
                        child: const Center(
                          child: Icon(Icons.person_rounded, size: 24, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _capsuleAction(BuildContext context, String tooltip, VoidCallback onTap) {
    return SizedBox(
      width: 44,
      height: 48,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Center(child: _notificationBell(context)),
          ),
        ),
      ),
    );
  }

}

class _CaretakerHeader extends StatelessWidget {
  const _CaretakerHeader({
    required this.appTitle,
    required this.pageTitle,
    required this.isHome,
    required this.onBack,
    required this.leadingAction,
    this.trailingActions,
  });

  final String appTitle, pageTitle;
  final bool isHome;
  final VoidCallback onBack;
  final Widget leadingAction;
  final Widget? trailingActions;

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      toolbarHeight: 88,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      titleSpacing: 0,
      title: Container(
        // Keep the dashboard spacing untouched; inner pages use a tighter
        // left edge so the back/menu group feels less crowded.
        margin: EdgeInsets.symmetric(horizontal: isHome ? 8 : 5),
        padding: EdgeInsets.only(
          left: isHome ? 10 : 3,
          right: 10,
          top: 8,
          bottom: 8,
        ),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.background, AppColors.tonalBorder],
          ),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(color: AppColors.primaryDark.withValues(alpha: 0.28), blurRadius: 12,
                offset: Offset(0, 5)),
            const BoxShadow(
              color: AppColors.primary,
              blurRadius: 0,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            if (!isHome) ...[
              _headerBackButton(),
              const SizedBox(width: 5),
              Container(width: 1, height: 30, color: AppColors.border),
              const SizedBox(width: 6),
            ],
            leadingAction,
            SizedBox(width: isHome ? 11 : 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(appTitle, style: TextStyle(
                      color: AppColors.primary,
                      fontSize: isHome ? 12 : 10.5,
                      fontWeight: FontWeight.w600,
                    )),
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(isHome ? 'My Dashboard' : pageTitle, style: TextStyle(
                      color: AppColors.text,
                      fontSize: isHome ? 18 : 16,
                      fontWeight: isHome ? FontWeight.w700 : FontWeight.w800,
                    )),
                  ),
                ],
              ),
            ),
            if (trailingActions case final actions?) ...[
              SizedBox(width: isHome ? 8 : 16),
              actions,
            ],
          ],
        ),
      ),
    );
  }

  /// Circular back action for inner pages only.
  Widget _headerBackButton() {
    return Tooltip(
      message: 'Back',
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, AppColors.tonal],
          ),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.18),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onBack,
            child: const Center(
              child: CustomPaint(
                size: Size(24, 24),
                painter: _BoldBackChevronPainter(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Draws a rounded chevron with an explicit stroke width.
class _BoldBackChevronPainter extends CustomPainter {
  const _BoldBackChevronPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(size.width * 0.64, size.height * 0.20)
      ..lineTo(size.width * 0.34, size.height * 0.50)
      ..lineTo(size.width * 0.64, size.height * 0.80);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _BoldBackChevronPainter oldDelegate) => false;
}

/// The same header surface, spacing, and title styles for each signed-in page.
class CompactPageHeader extends StatelessWidget implements PreferredSizeWidget {
  const CompactPageHeader(
      this.title, {
        super.key,
        required this.icon,
        this.appTitle = 'Caretaker ERP',
        this.busy = false,
        this.showBack = true,
        this.dashboardStyle = false,
        this.onBack,
        this.onMenu,
        this.onNotifications,
        this.hasUnread = false,
        this.notificationsSelected = false,
        this.showProfile = false,
        this.profileSelected = false,
        this.onProfile,
      });

  final String title;
  final IconData icon;
  final String appTitle;
  final bool busy;
  final bool showBack;
  final bool dashboardStyle;
  final VoidCallback? onBack;
  final VoidCallback? onMenu;
  final VoidCallback? onNotifications;
  final bool hasUnread;
  final bool notificationsSelected;
  final bool showProfile;
  final bool profileSelected;
  final VoidCallback? onProfile;

  @override
  Size get preferredSize => const Size.fromHeight(66);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: preferredSize.height,
      automaticallyImplyLeading: false,
      titleSpacing: 0,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      backgroundColor: Colors.transparent,
      title: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFF7FCFB), Color(0xFFF0EBF5)],
          ),
          border: Border.all(
            color: const Color(0xFFBAA9D0),
            width: dashboardStyle ? 1.2 : 1.5,
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(color: AppColors.primary, offset: Offset(0, 3)),
            BoxShadow(
              color: Color(0x332BB3AC),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.5,
          child: Row(
            children: [
              if (showBack) ...[
                _HeaderControl(
                  icon: Icons.chevron_left_rounded,
                  label: MaterialLocalizations.of(context).backButtonTooltip,
                  gradient: false,
                  isBackButton: true,
                  onPressed: busy
                      ? null
                      : onBack ?? () => Navigator.maybePop(context),
                ),
                const SizedBox(width: 5),
              ],
              _HeaderControl(
                icon: icon,
                label: onMenu == null ? title : 'Quick access',
                gradient: true,
                square: true,
                onPressed: onMenu,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Tooltip(
                  message: title,
                  excludeFromSemantics: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        appTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontSize: 10,
                          height: 1.2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: dashboardStyle ? 17 : 15,
                          height: 1.2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (onNotifications case final openNotifications?) ...[
                const SizedBox(width: 4),
                _HeaderControl(
                  icon: hasUnread || notificationsSelected
                      ? Icons.notifications_rounded
                      : Icons.notifications_none_rounded,
                  label: hasUnread ? 'Unread notifications' : 'Notifications',
                  gradient: false,
                  selected: notificationsSelected,
                  hasDot: hasUnread,
                  onPressed: openNotifications,
                ),
              ],
              if (showProfile) ...[
                const SizedBox(width: 4),
                _HeaderControl(
                  icon: Icons.person_rounded,
                  label: 'Profile',
                  gradient: true,
                  selected: profileSelected,
                  onPressed: onProfile,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderControl extends StatelessWidget {
  const _HeaderControl({
    required this.icon,
    required this.label,
    required this.gradient,
    required this.onPressed,
    this.square = false,
    this.selected = false,
    this.hasDot = false,
    this.isBackButton = false,
  });

  final IconData icon;
  final String label;
  final bool gradient;
  final VoidCallback? onPressed;
  final bool square;
  final bool selected;
  final bool hasDot;
  final bool isBackButton;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(square ? 12 : 24);
    return Semantics(
      selected: selected,
      child: Tooltip(
        message: label,
        child: Material(
          color: Colors.transparent,
          elevation: isBackButton ? 2 : 0,
          shadowColor: isBackButton ? const Color(0x442BB3AC) : null,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(
              color: gradient ? null : Colors.white.withValues(alpha: .85),
              gradient: gradient ? AppColors.headerGradient : null,
              borderRadius: radius,
              border: Border.all(
                color: isBackButton
                    ? const Color(0xFFDED6EA)
                    : Colors.white.withValues(alpha: .8),
              ),
            ),
            child: InkWell(
              onTap: onPressed,
              borderRadius: radius,
              child: SizedBox.square(
                dimension: 42,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      icon,
                      size: isBackButton ? 26 : (square ? 22 : 21),
                      color: gradient ? Colors.white : AppColors.primaryDark,
                      shadows: isBackButton
                          ? const [
                        Shadow(
                          color: AppColors.primaryDark,
                          offset: Offset(-0.8, 0),
                        ),
                        Shadow(
                          color: AppColors.primaryDark,
                          offset: Offset(0.8, 0),
                        ),
                        Shadow(
                          color: AppColors.primaryDark,
                          offset: Offset(0, 0.5),
                        ),
                      ]
                          : null,
                    ),
                    if (hasDot)
                      const PositionedDirectional(
                        end: 8,
                        top: 7,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.danger,
                          ),
                          child: SizedBox.square(dimension: 6),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
