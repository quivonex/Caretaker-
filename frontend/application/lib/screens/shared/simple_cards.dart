import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../models/availability/availability_model.dart';
import '../../models/equipment/equipment_request_model.dart';
import '../../models/performance/performance_model.dart';
import '../../models/ratings/rating_model.dart';
import '../../models/service_tracking/service_tracking_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/simple/motion.dart';
import '../../widgets/simple/simple_design.dart' show IconTile, SimpleCard;
import '../../widgets/simple/simple_list.dart';

final _miniIcons = <String, IconData>{
  'Jobs done': Icons.task_alt_rounded,
  'Rating': Icons.star_rounded,
  'Days': Icons.calendar_month_rounded,
  'Hours': Icons.timer_outlined,
  'Type': Icons.category_outlined,
  'From': Icons.event_rounded,
  'Amount': Icons.currency_rupee_rounded,
};
const _miniColors = <String, Color>{
  'Jobs done': Accents.green,
  'Rating': Accents.amber,
  'Days': Accents.blue,
  'Hours': Accents.violet,
  'Type': Accents.pink,
  'From': Accents.cyan,
  'Amount': Accents.orange,
};

/// Card builders used by the simple list screens.
class SimpleCards {
  SimpleCards._();

  static Widget performance(
      BuildContext context, PerformanceModel p, VoidCallback open) {
    final t = Theme.of(context).textTheme;
    final score = double.tryParse(p.performanceScore) ?? 0;
    final color = AppColors.status(p.performanceStatus.toUpperCase());
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SimpleCard(
        onTap: open,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 54,
                  height: 54,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: (score / 100).clamp(0, 1),
                        strokeWidth: 5,
                        backgroundColor: AppColors.border,
                        color: color,
                      ),
                      Text(score.toStringAsFixed(0),
                          style: t.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.caretakerEmail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w600)),
                      Text(
                          '${Fmt.date(p.periodStart)} - ${Fmt.date(p.periodEnd)}',
                          style: t.bodySmall),
                    ],
                  ),
                ),
                StatusChip(p.performanceStatus),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _mini(t, 'Jobs done',
                    '${p.completedAssignments}/${p.totalAssignments}'),
                _mini(t, 'Rating',
                    p.totalRatings == 0 ? '-' : '★ ${p.averageRating}'),
                _mini(t, 'Days', '${p.totalAttendanceDays}'),
                _mini(t, 'Hours', p.totalWorkingHours),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static Widget _mini(TextTheme t, String label, String value) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(_miniIcons[label] ?? iconForLabel(label),
                  size: 13, color: _miniColors[label] ?? Accents.teal),
              const SizedBox(width: 3),
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.labelSmall?.copyWith(color: AppColors.textSubtle)),
              ),
            ]),
            const SizedBox(height: 2),
            Text(value,
                style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
          ],
        ),
      );

  static Widget stars(int rating, {double size = 18}) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(i <= rating ? Icons.star_rounded : Icons.star_border_rounded,
                size: size,
                color: i <= rating ? AppColors.orangeAccent : AppColors.border),
        ],
      );

  static Widget rating(BuildContext context, RatingModel r, VoidCallback open,
      {bool showCustomer = true, bool showCaretaker = true}) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SimpleCard(
        onTap: open,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                stars(r.rating),
                const SizedBox(width: 8),
                Text('${r.rating}.0',
                    style:
                        t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const Spacer(),
                StatusChip(r.isApproved ? 'APPROVED' : 'PENDING'),
              ],
            ),
            if ((r.review ?? '').isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('"${r.review}"',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodyMedium?.copyWith(fontStyle: FontStyle.italic)),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              runSpacing: 4,
              children: [
                if (showCaretaker)
                  _meta(t, Icons.badge_outlined, r.caretakerEmail),
                if (showCustomer)
                  _meta(t, Icons.person_outline, r.customerEmail),
                _meta(t, Icons.event_outlined, Fmt.date(r.createdAt) ?? ''),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static Widget _meta(TextTheme t, IconData icon, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Accents.of(icon)),
          const SizedBox(width: 4),
          Text(text, style: t.bodySmall),
        ],
      );

  static Widget availability(
      BuildContext context, AvailabilityModel a, VoidCallback open,
      {bool showCaretaker = true}) {
    final t = Theme.of(context).textTheme;
    final day = Fmt.label(a.day);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SimpleCard(
        onTap: open,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: a.isAvailable ? AppColors.tonal : AppColors.dangerBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(day.length >= 3 ? day.substring(0, 3) : day,
                  style: t.titleSmall?.copyWith(
                      color: a.isAvailable
                          ? AppColors.primaryDark
                          : AppColors.danger,
                      fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.dayLabel,
                      style: t.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  Row(children: [
                    const Icon(Icons.schedule_rounded,
                        size: 14, color: Accents.blue),
                    const SizedBox(width: 4),
                    Text(
                        '${Fmt.time(a.startTime) ?? a.startTime} - ${Fmt.time(a.endTime) ?? a.endTime}',
                        style: t.bodySmall),
                  ]),
                  if (showCaretaker)
                    Text(a.caretakerEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall),
                ],
              ),
            ),
            StatusChip(a.isAvailable ? 'AVAILABLE' : 'UNAVAILABLE'),
          ],
        ),
      ),
    );
  }

  static String _clock(String? iso) {
    final d = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
    if (d == null) return '-';
    return '${Fmt.two(d.hour)}:${Fmt.two(d.minute)}';
  }

  static Widget tracking(
      BuildContext context, ServiceTrackingModel s, VoidCallback open,
      {bool showCaretaker = true}) {
    final mins = s.durationMinutes;
    final duration = mins <= 0
        ? '-'
        : (mins >= 60 ? '${mins ~/ 60}h ${mins % 60}m' : '${mins}m');
    return SimpleRecordCard(
      title: Fmt.date(s.serviceDate) ?? 'Service visit',
      subtitle: showCaretaker ? s.caretakerEmail : (s.notes ?? ''),
      status: s.status,
      icon: Icons.route_outlined,
      facts: [
        MapEntry('Started', _clock(s.startedAt)),
        MapEntry('Ended', _clock(s.endedAt)),
        MapEntry('Duration', duration),
      ],
      onTap: open,
    );
  }

  /// Instrument request: name, type, quantity, dates, amount.
  static Widget equipment(
      BuildContext context, EquipmentRequestModel e, VoidCallback open,
      {bool showCustomer = true}) {
    final t = Theme.of(context).textTheme;
    final icon = switch (e.equipmentName.toLowerCase()) {
      final n when n.contains('wheel') => Icons.accessible_rounded,
      final n when n.contains('oxygen') => Icons.air_rounded,
      final n when n.contains('bed') => Icons.bed_rounded,
      final n when n.contains('walker') || n.contains('stick') =>
        Icons.elderly_rounded,
      _ => Icons.medical_services_outlined,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SimpleCard(
        onTap: open,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconTile(icon, size: 46, color: AppColors.status(e.status)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${e.equipmentName}  x${e.quantity}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w600)),
                      Text(
                          [
                            e.requestNumber,
                            if (showCustomer)
                              e.customerName ?? e.customerEmail,
                            if ((e.patientName ?? '').isNotEmpty)
                              trArgs('for {0}', [e.patientName]),
                          ].join(' - '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall),
                    ],
                  ),
                ),
                StatusChip(e.status),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _mini(t, 'Type', Fmt.label(e.requestType)),
                _mini(t, 'From', Fmt.date(e.requiredFrom) ?? '-'),
                _mini(t, 'Days', '${e.durationDays}'),
                _mini(t, 'Amount', Fmt.money(e.quotedAmount) ?? 'Quote due'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
