import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import '../../widgets/common/brand_mark.dart';

/// Sign in layout: brand badge, heading and a form card with a gradient strip.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.cardTitle = 'Your details',
    this.cardSubtitle = 'Fill in the fields below',
    this.cardIcon = Icons.lock_open_rounded,
    this.showBack = false,
    this.footer = const <Widget>[],
  });

  final String title;
  final String subtitle;
  final List<Widget> children;
  final String cardTitle;
  final String cardSubtitle;
  final IconData cardIcon;
  final bool showBack;

  /// Widgets below the form card.
  final List<Widget> footer;

  Widget _cardHeader() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17),
        decoration: const BoxDecoration(
          gradient: AppColors.authGradient,
          borderRadius: BorderRadius.vertical(top: Radius.circular(21)),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(cardIcon, color: Colors.white, size: 23),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(cardTitle,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text(cardSubtitle,
                      style: const TextStyle(
                          color: Color(0xFFDDE6E9), fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFC4E8E5), Color(0xFFF0F4F6), Colors.white],
            stops: [0, 0.55, 1],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 26),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: BrandBadge()),
                      const SizedBox(height: 18),
                      Text(title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.7)),
                      const SizedBox(height: 6),
                      Text(subtitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 14,
                              height: 1.4)),
                      const SizedBox(height: 20),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0xFFCADADE)),
                          boxShadow: [
                            BoxShadow(
                                color: AppColors.primaryDark
                                    .withValues(alpha: 0.045),
                                blurRadius: 20,
                                offset: const Offset(0, 6)),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _cardHeader(),
                            Material(
                              type: MaterialType.transparency,
                              child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(20, 20, 20, 22),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: children,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      ...footer,
                    ],
                  ),
                  ),
                ),
              ),
              if (showBack)
                const Positioned(
                  top: 4,
                  left: 6,
                  child: BackButton(color: AppColors.primaryDark),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
