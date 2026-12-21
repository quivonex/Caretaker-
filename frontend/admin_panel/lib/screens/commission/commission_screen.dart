import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/payments/commission_models.dart';
import '../../utils/helpers.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_page.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import '../shared/context_ext.dart';

/// Super admin: commission % and the commission caretaker admins pay
/// (through Razorpay) on center care and instrument sale / rent.
class CommissionScreen extends StatelessWidget {
  const CommissionScreen({super.key});

  static String? _percent(String v) {
    final n = double.tryParse(v);
    return n == null || n < 0 || n > 100 ? 'Enter 0 to 100' : null;
  }

  /// The form where the super admin decides how much commission to take.
  static Future<bool> editSettings(BuildContext context) async {
    final api = context.services.commission;
    CommissionSettings current;
    try {
      current = await api.settings();
    } on ApiException {
      current = const CommissionSettings();
    }
    if (!context.mounted) return false;
    return showAppForm(
      context,
      title: 'Commission %',
      fields: [
        FormFieldSpec('care_commission_percent',
            'Caretaker center care (% of what the patient pays)',
            type: FieldType.decimal,
            required: true,
            initial: current.carePercent,
            validator: _percent),
        FormFieldSpec('equipment_sell_commission_percent',
            'Instrument sale (%)',
            type: FieldType.decimal,
            required: true,
            initial: current.sellPercent,
            validator: _percent),
        FormFieldSpec('equipment_rent_commission_percent',
            'Instrument rent (%)',
            type: FieldType.decimal,
            required: true,
            initial: current.rentPercent,
            validator: _percent,
            helper: 'New rates apply to payments confirmed from now on.'),
      ],
      onSubmit: (v, _) => api.updateSettings(v),
    );
  }

  @override
  Widget build(BuildContext context) {
    final api = context.services.commission;
    return ResourcePage<CommissionEntry>(
      config: ResourceConfig<CommissionEntry>(
        title: 'Commission',
        icon: Icons.percent_rounded,
        load: api.all,
        emptyMessage: 'No commission yet.',
        notice: 'Caretaker admins collect customer payments on their own UPI '
            'and pay this commission to you through Razorpay.',
        titleOf: (c) => '${c.adminName} - ${c.sourceLabel}',
        subtitleOf: (c) =>
            '${Fmt.money(c.amount) ?? '-'} (${c.percent ?? '-'}% of '
            '${Fmt.money(c.baseAmount) ?? '-'})',
        statusOf: (c) => c.status,
        fields: [
          InfoField('Caretaker admin', (c) => c.adminName, column: true),
          InfoField('For', (c) => c.sourceLabel, column: true),
          InfoField('Customer', (c) => c.customerName),
          InfoField('Reference', (c) => c.reference),
          InfoField('Paid by customer', (c) => Fmt.money(c.baseAmount)),
          InfoField('Percent', (c) => c.percent == null ? null : '${c.percent}%'),
          InfoField('Commission', (c) => Fmt.money(c.amount), column: true),
          InfoField('Paid on', (c) => Fmt.dateTime(c.paidAt), column: true),
          InfoField('Created', (c) => Fmt.dateTime(c.createdAt)),
        ],
        actions: [
          ItemAction(
            label: 'Mark paid (outside Razorpay)',
            icon: Icons.check_circle_outline,
            visible: (c) => c.status == 'DUE',
            run: (context, c) => showAppForm(
              context,
              title: 'Mark commission paid',
              fields: const [
                FormFieldSpec('reference', 'UTR / reference', required: true),
              ],
              onSubmit: (v, _) =>
                  api.mark(c.id, 'PAID', reference: v['reference']?.toString()),
            ),
          ),
          ItemAction(
            label: 'Waive',
            icon: Icons.money_off_outlined,
            visible: (c) => c.status == 'DUE',
            run: (context, c) => showAppForm(
              context,
              title: 'Waive commission',
              submitLabel: 'Waive',
              fields: const [
                FormFieldSpec('reference', 'Reason', type: FieldType.multiline),
              ],
              onSubmit: (v, _) => api.mark(c.id, 'WAIVED',
                  reference: v['reference']?.toString()),
            ),
          ),
        ],
        listActions: const [
          ListAction('Commission %', Icons.tune_rounded, editSettings),
        ],
        filters: [
          for (final s in const ['DUE', 'PAID', 'WAIVED'])
            ListFilter<CommissionEntry>.fixed(
                Fmt.label(s), () => api.all(status: s)),
        ],
      ),
    );
  }
}
