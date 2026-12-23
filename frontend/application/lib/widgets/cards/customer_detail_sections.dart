import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../models/customer/customer_summary.dart';
import '../../utils/helpers.dart';
import '../../utils/json.dart';
import '../common/async_view.dart';

/// Full customer details for administrators: addresses, patients,
/// care requests, instrument requests, payments, complaints and plans.
class CustomerDetailSections extends StatelessWidget {
  const CustomerDetailSections({super.key, required this.load});

  final Future<CustomerDetail> Function() load;

  @override
  Widget build(BuildContext context) {
    return AsyncView<CustomerDetail>(
      load: load,
      builder: (context, d, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Section(
            title: 'Addresses',
            icon: Icons.home_outlined,
            rows: d.addresses,
            titleOf: (a) => [asString(a['full_name']), asString(a['phone'])]
                .where((e) => e.isNotEmpty)
                .join(' - '),
            subtitleOf: (a) => [
              a['address_line_1'], a['address_line_2'], a['landmark'],
              a['city'], a['state'], a['pincode'],
            ].map(asString).where((e) => e.isNotEmpty).join(', '),
            badgeOf: (a) => asBool(a['is_default']) ? 'Default' : Fmt.label(asString(a['address_type'])),
          ),
          _Section(
            title: 'Patients',
            icon: Icons.personal_injury_outlined,
            rows: d.patients,
            titleOf: (p) => asString(p['patient_name']),
            subtitleOf: (p) => [
              if (asIntOrNull(p['age']) != null) '${asInt(p['age'])} yrs',
              Fmt.label(asString(p['gender'])),
              Fmt.label(asString(p['relationship'])),
              if (asString(p['blood_group']).isNotEmpty) trArgs('Blood {0}', [asString(p['blood_group'])]),
              asString(p['medical_condition']),
              if (asString(p['phone']).isNotEmpty) 'Ph ${asString(p['phone'])}',
              if (asString(p['doctor_name']).isNotEmpty) 'Dr ${asString(p['doctor_name'])}',
              asString(p['address_details']),
            ].where((e) => e.isNotEmpty).join(' - '),
          ),
          _Section(
            title: 'Care requests',
            icon: Icons.assignment_outlined,
            rows: d.careRequests,
            titleOf: (r) => '${asString(r['service_name'])} - ${asString(r['patient_name'])}',
            subtitleOf: (r) => [
              'Start ${Fmt.date(asStringOrNull(r['preferred_date'])) ?? '-'}',
              '${asInt(r['duration_days'], 1)} days',
              asString(r['care_location_label']),
              if (r['estimated_amount'] != null) Fmt.money(asString(r['estimated_amount'])) ?? '',
              if (asString(r['payment_status']).isNotEmpty) 'Payment ${Fmt.label(asString(r['payment_status']))}',
            ].where((e) => e.isNotEmpty).join(' - '),
            badgeOf: (r) => asString(r['status_label'], Fmt.label(asString(r['status']))),
          ),
          _Section(
            title: 'Instrument requests',
            icon: Icons.medical_services_outlined,
            rows: d.equipmentRequests,
            titleOf: (e) => '${asString(e['equipment_name'], asString(e['item_name']))} x${asInt(e['quantity'], 1)}',
            subtitleOf: (e) => [
              asString(e['request_number']),
              asString(e['request_type_label']),
              if (e['amount'] != null) Fmt.money(asString(e['amount'])) ?? '',
              'From ${Fmt.date(asStringOrNull(e['required_from'])) ?? '-'}',
            ].where((x) => x.isNotEmpty).join(' - '),
            badgeOf: (e) => asString(e['status_label'], Fmt.label(asString(e['status']))),
          ),
          _Section(
            title: 'Payments',
            icon: Icons.payments_outlined,
            rows: d.payments,
            titleOf: (p) => '${Fmt.money(asString(p['amount'])) ?? '-'} - ${asString(p['purpose'])}',
            subtitleOf: (p) => [
              Fmt.label(asString(p['payment_method'])),
              Fmt.dateTime(asStringOrNull(p['created_at'])) ?? '',
              asString(p['transaction_id']),
            ].where((e) => e.isNotEmpty).join(' - '),
            badgeOf: (p) => asString(p['status_label'], Fmt.label(asString(p['status']))),
          ),
          _Section(
            title: 'Complaints',
            icon: Icons.report_problem_outlined,
            rows: d.complaints,
            titleOf: (c) => '${asString(c['complaint_number'])} ${asString(c['subject'])}'.trim(),
            subtitleOf: (c) => [
              Fmt.label(asString(c['category'])),
              Fmt.label(asString(c['priority'])),
              asString(c['description']),
            ].where((e) => e.isNotEmpty).join(' - '),
            badgeOf: (c) => Fmt.label(asString(c['status'])),
          ),
          _Section(
            title: 'Plans',
            icon: Icons.workspace_premium_outlined,
            rows: d.subscriptions,
            titleOf: (s) => asString(s['plan_name']),
            subtitleOf: (s) =>
                '${Fmt.date(asStringOrNull(s['start_date'])) ?? '-'} to ${Fmt.date(asStringOrNull(s['end_date'])) ?? '-'}',
            badgeOf: (s) => Fmt.label(asString(s['status'])),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.icon,
    required this.rows,
    required this.titleOf,
    required this.subtitleOf,
    this.badgeOf,
  });

  final String title;
  final IconData icon;
  final List<Json> rows;
  final String Function(Json) titleOf;
  final String Function(Json) subtitleOf;
  final String Function(Json)? badgeOf;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Icon(icon, size: 20, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(child: Text('$title (${rows.length})', style: text.titleSmall)),
            ]),
            const SizedBox(height: 6),
            if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text('None', style: text.bodySmall),
              )
            else
              for (final row in rows)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(titleOf(row)),
                  subtitle: Text(subtitleOf(row)),
                  trailing: badgeOf == null || badgeOf!(row).isEmpty
                      ? null
                      : Chip(
                          label: Text(badgeOf!(row)),
                          visualDensity: VisualDensity.compact,
                        ),
                ),
          ],
        ),
      ),
    );
  }
}
