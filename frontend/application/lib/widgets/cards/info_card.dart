import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';
import '../common/icon_badge.dart';
import '../simple/motion.dart';
import 'premium_card.dart';

/// Detail rows with an icon tile, a label and a value.
class InfoCard extends StatelessWidget {
  const InfoCard({super.key, required this.rows, this.title});

  final String? title;
  final List<MapEntry<String, String>> rows;

  static const Map<String, IconData> _icons = {
    'email': Icons.mail_outline_rounded,
    'phone': Icons.call_outlined,
    'number': Icons.call_outlined,
    'date': Icons.calendar_today_outlined,
    'created': Icons.calendar_today_outlined,
    'time': Icons.schedule_rounded,
    'day': Icons.calendar_today_outlined,
    'amount': Icons.payments_outlined,
    'price': Icons.payments_outlined,
    'status': Icons.flag_outlined,
    'address': Icons.location_on_outlined,
    'pincode': Icons.location_on_outlined,
    'name': Icons.person_outline_rounded,
    'patient': Icons.personal_injury_outlined,
    'caretaker': Icons.medical_services_outlined,
    'customer': Icons.person_outline_rounded,
    'service': Icons.volunteer_activism_outlined,
    'rating': Icons.star_outline_rounded,
    'role': Icons.badge_outlined,
    'id': Icons.tag_rounded,
  };

  /// Chooses an icon from the words of a label.
  static IconData _iconFor(String label) {
    final words = label.toLowerCase().split(RegExp(r'[^a-z]+'));
    for (final entry in _icons.entries) {
      if (words.contains(entry.key)) return entry.value;
    }
    return Icons.info_outline_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Text(title!,
                  style: Theme.of(context).textTheme.titleMedium),
            ),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              const Padding(
                padding: EdgeInsets.only(left: 54, right: 12),
                child: Divider(),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                children: [
                  IconBadge(_iconFor(rows[i].key),
                      color: Accents.all[i % Accents.all.length], size: 32),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(rows[i].key,
                            style: Theme.of(context).textTheme.labelMedium),
                        const SizedBox(height: 2),
                        SelectableText(tr(rows[i].value),
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                    color: AppColors.text,
                                    fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
