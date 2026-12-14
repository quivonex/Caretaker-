import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/availability/availability_model.dart';
import '../../models/request/availability_requests.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../utils/json.dart';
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
  return showAppForm(
    context,
    title: existing == null ? 'Add time slot' : 'Edit time slot',
    fields: [
      FormFieldSpec('day', 'Day',
          type: FieldType.dropdown,
          required: true,
          initial: existing?.day,
          options: choiceOptions(Choices.days)),
      FormFieldSpec('start_time', 'Start time',
          type: FieldType.time, required: true, initial: existing?.startTime),
      FormFieldSpec('end_time', 'End time',
          type: FieldType.time, required: true, initial: existing?.endTime),
      FormFieldSpec('is_available', 'Available',
          type: FieldType.toggle, initial: existing?.isAvailable ?? true),
    ],
    onSubmit: (values, _) async {
      // The server fails on an exact duplicate, so check first.
      final slots = await api.mine();
      final duplicate = slots.any((s) =>
          s.id != existing?.id &&
          s.day == values['day'] &&
          Fmt.time(s.startTime) == Fmt.time('${values['start_time']}') &&
          Fmt.time(s.endTime) == Fmt.time('${values['end_time']}'));
      if (duplicate) {
        throw const ApiException('This time slot already exists.');
      }
      return existing == null
          ? api.create(AvailabilityCreateRequest.fromForm(values))
          : api.update(AvailabilityUpdateRequest.fromForm(
              <String, dynamic>{...values, 'availability_id': existing.id}));
    },
  );
}

ResourceConfig<AvailabilityModel> availabilityConfig(BuildContext context,
    {int? caretakerUserId}) {
  final api = context.services.availability;
  final lookup = context.lookup;
  final isAdmin = context.isAdmin;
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
    titleOf: (s) => Fmt.label(s.day),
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
              label: 'Edit',
              icon: Icons.edit_outlined,
              run: (context, s) => availabilityForm(context, existing: s),
            ),
            ItemAction(
              label: 'Switch available / unavailable',
              icon: Icons.swap_horiz,
              run: (context, s) => runAction(
                  context, () => api.changeStatus(s.id, !s.isAvailable)),
            ),
            ItemAction(
              label: 'Delete',
              icon: Icons.delete_outline,
              danger: true,
              run: (context, s) => confirmAndRun(context,
                  title: 'Delete',
                  message: 'Delete this time slot?',
                  danger: true,
                  action: () => api.delete(s.id)),
            ),
          ],
    listActions: [
      if (!isAdmin) ListAction('Add slot', Icons.add, availabilityForm),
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
