import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../models/care_requests/care_request_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../utils/json.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/simple/simple_design.dart' show SimpleCard;
import '../../widgets/text_fields/form_field_spec.dart';
import 'context_ext.dart';
import 'options.dart';

/// Customer: the caretaker(s) the admin assigned, with Accept / Reject.
class AssignedCaretakersCard extends StatefulWidget {
  const AssignedCaretakersCard({super.key, required this.request});

  final CareRequestModel request;

  @override
  State<AssignedCaretakersCard> createState() => _AssignedCaretakersCardState();
}

class _AssignedCaretakersCardState extends State<AssignedCaretakersCard> {
  /// Answers given on this screen, by caretaker id.
  final _answered = <int, String>{};
  int? _busy;

  void _snack(String text) => ScaffoldMessenger.maybeOf(context)
      ?.showSnackBar(SnackBar(content: Text(text)));

  Future<void> _accept(int caretakerId) async {
    setState(() => _busy = caretakerId);
    try {
      final msg = await context.services.careRequests.customerResponse(
          requestId: widget.request.id,
          caretakerId: caretakerId,
          decision: 'ACCEPT');
      if (!mounted) return;
      setState(() => _answered[caretakerId] = 'ACCEPTED');
      _snack(msg);
    } on ApiException catch (e) {
      if (mounted) _snack(e.message);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _reject(int caretakerId) async {
    final api = context.services.careRequests;
    final ok = await showAppForm(
      context,
      title: 'Reject caretaker',
      submitLabel: 'Reject',
      fields: const [
        FormFieldSpec('reason', 'Why? (the admin will send another)',
            type: FieldType.multiline),
      ],
      onSubmit: (v, _) => api.customerResponse(
          requestId: widget.request.id,
          caretakerId: caretakerId,
          decision: 'REJECT',
          reason: v['reason']?.toString()),
    );
    if (ok && mounted) setState(() => _answered[caretakerId] = 'REJECTED');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final list = [
      for (final c in widget.request.caretakers)
        if (!const {'REJECTED', 'CANCELLED', 'CUSTOMER_REJECTED'}
            .contains(c['status'])) c
    ];
    if (list.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SimpleCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Your caretaker', style: t.titleSmall),
            const SizedBox(height: 4),
            Text('Accept the caretaker to confirm, or reject to ask for '
                'another one.', style: t.bodySmall),
            for (final c in list) ...[
              const Divider(height: 20),
              _row(context, c),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, Json c) {
    final t = Theme.of(context).textTheme;
    final id = asInt(c['caretaker_id']);
    final decision =
        _answered[id] ?? asStringOrNull(c['customer_decision']) ?? 'PENDING';
    final details = [
      if (asStringOrNull(c['gender']) != null)
        genderLabel(asStringOrNull(c['gender'])),
      if (asIntOrNull(c['age']) != null) '${asIntOrNull(c['age'])} yrs',
      if (asIntOrNull(c['experience_years']) != null)
        '${asIntOrNull(c['experience_years'])} yrs experience',
      if (c['is_addicted'] == false) 'Non addict',
      if (c['has_police_certificate'] == true) 'Police verified',
    ].join(' - ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          const CircleAvatar(
              radius: 18, child: Icon(Icons.person_rounded, size: 20)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(asString(c['caretaker_name'], 'Caretaker'),
                    style: t.titleSmall),
                if (details.isNotEmpty) Text(details, style: t.bodySmall),
                if (asStringOrNull(c['phone']) != null)
                  Text(asString(c['phone']), style: t.bodySmall),
              ],
            ),
          ),
          StatusChip(decision == 'PENDING'
              ? Fmt.label('${c['status']}')
              : decision),
        ]),
        if (decision == 'PENDING') ...[
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger),
                onPressed: _busy == null ? () => _reject(id) : null,
                child: const Text('Reject'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                onPressed: _busy == null ? () => _accept(id) : null,
                child: Text(_busy == id ? 'Saving…' : 'Accept'),
              ),
            ),
          ]),
        ],
      ],
    );
  }
}
