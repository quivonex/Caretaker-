import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import '../../widgets/common/brand_mark.dart';
import '../../widgets/common/teal_wave.dart';

/// Sign in layout: teal wave, logo and tagline, heading, then the form.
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
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          const TealWave(height: 150),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Image.asset(kAppLogo, width: 96, height: 96),
                      ),
                      const SizedBox(height: 6),
                      const Text('CareTaker',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: AppColors.primaryDeep,
                              fontSize: 28,
                              fontWeight: FontWeight.w700)),
                      const Text('Care Today... Better Tomorrow',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: AppColors.textMuted, fontSize: 13)),
                      const SizedBox(height: 26),
                      Text(title,
                          textAlign: TextAlign.center,
                          style: t.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(subtitle,
                          textAlign: TextAlign.center,
                          style: t.bodyMedium
                              ?.copyWith(color: AppColors.textMuted)),
                      const SizedBox(height: 24),
                      Material(
                        type: MaterialType.transparency,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: children,
                        ),
                      ),
                      ...footer,
                    ],
                  ),
                ),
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
