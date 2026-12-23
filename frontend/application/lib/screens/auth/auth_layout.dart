import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';
import '../../widgets/common/brand_mark.dart';
import '../../widgets/common/language_button.dart';

/// Sign in layout: teal brand panel with the logo, then a white form card.
/// [cardTitle], [cardSubtitle] and [cardIcon] are kept for older callers.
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

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Teal brand panel behind the form card.
          Container(
            height: top + 250,
            width: double.infinity,
            color: AppColors.primary,
            padding: EdgeInsets.only(top: top + 28),
            child: Column(
              children: [
                Container(
                  width: 76,
                  height: 76,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Image.asset(kAppLogo),
                ),
                const SizedBox(height: 12),
                const Text('CareTaker',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                const Text('Care Today... Better Tomorrow',
                    style: TextStyle(color: Color(0xD9FFFFFF), fontSize: 13.5)),
              ],
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 200, 16, 28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Material(
                          type: MaterialType.transparency,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(title, style: t.headlineSmall),
                              const SizedBox(height: 4),
                              Text(subtitle,
                                  style: t.bodyMedium
                                      ?.copyWith(color: AppColors.textMuted)),
                              const SizedBox(height: 22),
                              ...children,
                            ],
                          ),
                        ),
                      ),
                      ...footer,
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: EdgeInsets.only(right: 6, top: 4),
                child: LanguageButton(color: Colors.white),
              ),
            ),
          ),
          if (showBack)
            const SafeArea(
              child: Padding(
                padding: EdgeInsets.only(left: 6, top: 4),
                child: BackButton(color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}
