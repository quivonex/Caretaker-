import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../models/availability/availability_model.dart';
import '../../models/request/availability_requests.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../utils/json.dart';
import '../../utils/schedule.dart';
import '../../widgets/app_bars/page_header.dart';
import '../../widgets/app_bars/section_header.dart';
import '../../widgets/cards/availability_card.dart';
import '../../widgets/cards/premium_card.dart';
import '../../widgets/common/icon_badge.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import 'context_ext.dart';
import 'options.dart';
import 'prompts.dart';

Future<bool> availabilityForm(BuildContext context,
    {AvailabilityModel? existing}) {
  final api = context.services.availability;
  // Old weekly slots (no date) keep their day; new slots pick a date
  // from today on and the day follows the date.
  final weekly = existing != null && existing.slotDate == null;
  final fields = [
    if (weekly)
      FormFieldSpec('day', 'Day',
          type: FieldType.dropdown,
          required: true,
          initial: existing.day,
          options: choiceOptions(Choices.days))
    else
      FormFieldSpec('slot_date', 'Date',
          type: FieldType.date,
          required: true,
          noPast: true,
          initial: existing?.slotDate,
          helper: 'Today or a later date.'),
    FormFieldSpec('start_time', 'Start time',
        type: FieldType.time, required: true, initial: existing?.startTime),
    FormFieldSpec('end_time', 'End time',
        type: FieldType.time, required: true, initial: existing?.endTime),
    FormFieldSpec('is_available', 'Available',
        type: FieldType.toggle, initial: existing?.isAvailable ?? true),
  ];
  final FormSubmit submit = (values, _) async {
    if (!weekly) {
      final past = pastDateTimeError(values['slot_date'], values['start_time']);
      if (past != null) throw ApiException(past);
      values = <String, dynamic>{
        ...values,
        'day': weekdayOf(values['slot_date']),
      };
    }
    // The server fails on an exact duplicate, so check first.
    final slots = await api.mine();
    final duplicate = slots.any((s) =>
    s.id != existing?.id &&
        s.day == values['day'] &&
        (s.slotDate ?? '') == (weekly ? '' : '${values['slot_date']}') &&
        Fmt.time(s.startTime) == Fmt.time('${values['start_time']}') &&
        Fmt.time(s.endTime) == Fmt.time('${values['end_time']}'));
    if (duplicate) {
      throw const ApiException('This time slot already exists.');
    }
    return existing == null
        ? api.create(AvailabilityCreateRequest.fromForm(values))
        : api.update(AvailabilityUpdateRequest.fromForm(
        <String, dynamic>{...values, 'availability_id': existing.id}));
  };
  // Same simple, compact form for every role.
  return showAppForm(
    context,
    title: existing == null ? 'Add time slot' : 'Edit time slot',
    submitLabel: existing == null ? 'Add slot' : 'Save changes',
    fields: fields,
    onSubmit: submit,
  );
}

ResourceConfig<AvailabilityModel> availabilityConfig(BuildContext context,
    {int? caretakerUserId, bool showAddAction = true}) {
  final api = context.services.availability;
  final lookup = context.lookup;
  final isAdmin = context.isAdmin;
  final isCaretaker = context.isCaretaker;
  return ResourceConfig<AvailabilityModel>(
    title: isAdmin ? 'Availability' : 'My Availability',
    icon: Icons.schedule,
    load: !isAdmin
        ? api.mine
        : (caretakerUserId == null
        ? api.all
        : () => api.byCaretaker(caretakerUserId)),
    emptyMessage: 'No time slots.',
    notice: isAdmin ? 'Only caretakers can change their availability.' : null,
    titleOf: (s) => s.dayLabel,
    subtitleOf: (s) =>
    '${Fmt.time(s.startTime)} - ${Fmt.time(s.endTime)}${isAdmin ? ' - ${s.caretakerEmail}' : ''}',
    statusOf: (s) => s.isAvailable ? 'AVAILABLE' : 'UNAVAILABLE',
    fields: [
      InfoField('Caretaker', (s) => s.caretakerEmail, column: isAdmin),
      InfoField('Start', (s) => Fmt.time(s.startTime), column: true),
      InfoField('End', (s) => Fmt.time(s.endTime), column: true),
    ],
    actions: isAdmin
        ? const []
        : [
      ItemAction(
        label: isCaretaker ? 'Edit Slot' : 'Edit',
        icon: Icons.edit_outlined,
        run: (context, s) => availabilityForm(context, existing: s),
      ),
      ItemAction(
        label: 'Switch available / unavailable',
        icon: Icons.swap_horiz,
        run: (context, s) => _availabilityAction(
          context,
              () => api.changeStatus(s.id, !s.isAvailable),
          fallback: 'Availability status updated successfully.',
        ),
      ),
      ItemAction(
        label: 'Delete',
        icon: Icons.delete_outline,
        danger: true,
        run: (context, s) => _deleteSlot(context, () => api.delete(s.id)),
      ),
    ],
    listActions: [
      if (!isAdmin && showAddAction)
        ListAction('Add slot', Icons.add, availabilityForm),
    ],
    filters: [
      if (isAdmin) ...[
        choiceFilter('Day', Choices.days, api.byDay),
        valueFilter(
          'Caretaker',
          FormFieldSpec('caretaker', 'Caretaker',
              type: FieldType.dropdown,
              required: true,
              loadOptions: lookup.caretakerUsers),
              (value) => api.byCaretaker(asInt(value)),
        ),
      ],
    ],
  );
}

Future<bool> _availabilityAction(
    BuildContext context,
    Future<String> Function() action, {
      required String fallback,
    }) async {
  if (!context.isCaretaker) return runAction(context, action);
  final messenger = ScaffoldMessenger.of(context);
  try {
    final message = await action();
    if (messenger.mounted) {
      showAvailabilitySuccess(messenger, message.trim().isEmpty ? fallback : message);
    }
    return true;
  } on ApiException catch (error) {
    if (messenger.mounted) showSnack(messenger, error.message, error: true);
  } catch (_) {
    if (messenger.mounted) showSnack(messenger, 'Something went wrong.', error: true);
  }
  return false;
}

Future<bool> _deleteSlot(
    BuildContext context,
    Future<String> Function() action,
    ) async {
  if (!context.isCaretaker) {
    return confirmAndRun(
      context,
      title: 'Delete',
      message: 'Delete this time slot?',
      danger: true,
      action: action,
    );
  }
  final accepted = await confirm(
    context,
    title: 'Delete Time Slot',
    message: 'Delete this time slot?',
    confirmLabel: 'Delete',
    danger: true,
  );
  if (!accepted || !context.mounted) return false;
  return _availabilityAction(context, action, fallback: 'Time slot deleted.');
}

/// The caretaker list opens this route and reloads when an action succeeds.
Future<bool> openCaretakerAvailabilityDetails(
    BuildContext context,
    AvailabilityModel slot,
    ResourceConfig<AvailabilityModel> config,
    ) async {
  final changed = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => _AvailabilityDetails(slot: slot, actions: config.actions),
    ),
  );
  return changed ?? false;
}

class _AvailabilityDetails extends StatefulWidget {
  const _AvailabilityDetails({required this.slot, required this.actions});

  final AvailabilityModel slot;
  final List<ItemAction<AvailabilityModel>> actions;

  @override
  State<_AvailabilityDetails> createState() => _AvailabilityDetailsState();
}

class _AvailabilityDetailsState extends State<_AvailabilityDetails> {
  bool _busy = false;

  Future<void> _run(ItemAction<AvailabilityModel> action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final changed = await action.run(context, widget.slot);
      if (changed && mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showMore(List<ItemAction<AvailabilityModel>> actions) async {
    final selected = await showModalBottomSheet<ItemAction<AvailabilityModel>>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: false,
      clipBehavior: Clip.antiAlias,
      backgroundColor: const Color(0xFFF3EFF8),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheet) => _AvailabilityMoreSheet(slot: widget.slot, actions: actions),
    );
    if (mounted && selected != null) await _run(selected);
  }

  @override
  Widget build(BuildContext context) {
    final slot = widget.slot;
    final title = Fmt.label(slot.day);
    final start = Fmt.text(Fmt.time(slot.startTime));
    final end = Fmt.text(Fmt.time(slot.endTime));
    final duration = availabilityDuration(slot.startTime, slot.endTime) ?? '—';
    final actions = widget.actions
        .where((action) => action.visible?.call(slot) ?? true)
        .toList();

    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: CompactPageHeader(
          'Availability Details',
          icon: Icons.calendar_month_outlined,
          busy: _busy,
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 18),
            children: [
              AvailabilityBanner(
                title: title,
                subtitle: availabilityTimeRange(slot.startTime, slot.endTime),
                slotAvailable: slot.isAvailable,
              ),
              const SizedBox(height: 10),
              const SectionHeader('Slot Information', icon: Icons.layers_outlined),
              const SizedBox(height: 3),
              PremiumCard(
                radius: 17,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Colors.white, Color(0xFFF4F1F7)],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                child: Column(
                  children: [
                    _SlotInfoRow(
                      icon: Icons.person_outline_rounded,
                      label: 'Caretaker',
                      value: Fmt.text(slot.caretakerEmail),
                    ),
                    _SlotInfoRow(icon: Icons.calendar_today_outlined, label: 'Day', value: title),
                    _SlotInfoRow(
                      icon: Icons.schedule_rounded,
                      label: 'Start Time',
                      value: start,
                      secondary: ('End Time', end),
                    ),
                    _SlotInfoRow(
                      icon: Icons.hourglass_bottom_rounded,
                      label: 'Duration',
                      value: duration,
                      divider: false,
                    ),
                  ],
                ),
              ),
              if (actions.isNotEmpty) ...[
                const SizedBox(height: 12),
                PremiumCard(
                  radius: 17,
                  padding: const EdgeInsets.all(7),
                  child: Row(
                    children: [
                      Expanded(
                        child: AvailabilityButton(
                          label: _busy ? 'Please wait…' : actions.first.label,
                          icon: actions.first.icon,
                          onPressed: _busy ? null : () => _run(actions.first),
                        ),
                      ),
                      if (actions.length > 1) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: _availabilityOutline,
                            onPressed: _busy ? null : () => _showMore(actions.skip(1).toList()),
                            icon: const Icon(Icons.more_horiz_rounded),
                            label: const Text('More'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

final _availabilityOutline = OutlinedButton.styleFrom(
  foregroundColor: AppColors.primaryDark,
  minimumSize: const Size(0, 48),
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
  side: const BorderSide(color: Color(0xFFBFB2D2)),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
);

class _SlotInfoRow extends StatelessWidget {
  const _SlotInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.secondary,
    this.divider = true,
  });

  final IconData icon;
  final String label;
  final String value;
  final (String, String)? secondary;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    Widget entry(String label, String data) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.labelMedium?.copyWith(color: AppColors.textMuted)),
        SelectableText(
          tr(data),
          style: theme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.text,
          ),
        ),
      ],
    );
    final second = secondary;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBadge(icon, size: 36, color: AppColors.primaryDark),
              const SizedBox(width: 10),
              Expanded(
                child: second == null
                    ? entry(label, value)
                    : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: entry(label, value)),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 9),
                      child: SizedBox(
                        width: 1,
                        height: 31,
                        child: ColoredBox(color: AppColors.tonalBorder),
                      ),
                    ),
                    Expanded(child: entry(second.$1, second.$2)),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (divider)
          const Divider(height: 1, indent: 46, color: AppColors.tonalBorder),
      ],
    );
  }
}

class _AvailabilityMoreSheet extends StatelessWidget {
  const _AvailabilityMoreSheet({required this.slot, required this.actions});

  final AvailabilityModel slot;
  final List<ItemAction<AvailabilityModel>> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final available = slot.isAvailable;

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF85649D), Color(0xFF4F3B68)],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 11, 18, 21),
              child: Column(
                children: [
                  const SizedBox(
                    width: 34,
                    height: 4,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Color(0xBFFFFFFF),
                        borderRadius: BorderRadius.all(Radius.circular(4)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 13),
                  Text(
                    'Manage Time Slot',
                    textAlign: TextAlign.center,
                    style: theme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${Fmt.label(slot.day)} · ${availabilityTimeRange(slot.startTime, slot.endTime)}',
                    textAlign: TextAlign.center,
                    style: theme.bodyMedium?.copyWith(color: const Color(0xFFF5F2F9)),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(15, 13, 15, 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final action in actions)
                    if (action.danger)
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 13),
                        leading: Icon(action.icon, color: AppColors.danger),
                        title: Text(
                          'Delete Time Slot',
                          style: theme.titleSmall?.copyWith(
                            color: AppColors.danger,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onTap: () => Navigator.of(context).pop(action),
                      )
                    else
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xFFE7E1EF),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: SwitchListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 13),
                          secondary: Icon(
                            available ? Icons.event_available_rounded : Icons.event_busy_rounded,
                            color: AppColors.primaryDark,
                          ),
                          title: Text(
                            available ? 'Available' : 'Unavailable',
                            style: theme.titleSmall?.copyWith(
                              color: AppColors.text,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          activeThumbColor: Colors.white,
                          activeTrackColor: AppColors.primaryDark,
                          value: available,
                          onChanged: (_) => Navigator.of(context).pop(action),
                        ),
                      ),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primaryDark,
                      minimumSize: const Size(0, 48),
                    ),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
