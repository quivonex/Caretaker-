import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import '../../widgets/common/brand_mark.dart';

/// Sign in pages: a navy brand panel with the logo beside the form on wide screens.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.showBack = false,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;
  final bool showBack;

  Widget _point(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
              ),
              child: Icon(icon, color: const Color(0xFF587CE0), size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(text,
                  style: const TextStyle(
                      color: AppColors.sidebarText, fontSize: 14, height: 1.4)),
            ),
          ],
        ),
      );

  Widget _brandPanel() => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.sidebar, AppColors.navy, Color(0xFF1E40AF)],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(48),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(26, 22, 26, 18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x40000000),
                            blurRadius: 30,
                            offset: Offset(0, 12)),
                      ],
                    ),
                    child: const BrandBadge(width: 170),
                  ),
                  const SizedBox(height: 36),
                  const Text(
                    'Super Admin\nControl Panel',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        height: 1.2,
                        fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: 64,
                    height: 4,
                    decoration: BoxDecoration(
                      gradient: AppColors.accentGradient,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _point(Icons.groups_outlined,
                      'Caretaker admins, caretakers and customers'),
                  _point(Icons.assignment_outlined,
                      'Care requests, assignments and attendance'),
                  _point(Icons.payments_outlined,
                      'Subscriptions, payments and invoices'),
                  _point(Icons.bar_chart_rounded,
                      'Performance, complaints and reports'),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _form(BuildContext context, bool wide) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!wide) ...[
                  const Center(child: BrandBadge(width: 160)),
                  const SizedBox(height: 20),
                ],
                Text(
                  title,
                  textAlign: wide ? TextAlign.start : TextAlign.center,
                  style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  textAlign: wide ? TextAlign.start : TextAlign.center,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
                const SizedBox(height: 28),
                ...children,
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final form = Stack(
      children: [
        Positioned.fill(child: _form(context, wide)),
        if (showBack)
          const Positioned(top: 12, left: 12, child: BackButton()),
      ],
    );
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _brandPanel()),
                  Expanded(child: form),
                ],
              )
            : form,
      ),
    );
  }
}
