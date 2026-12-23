import 'package:flutter/material.dart' hide Text;
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/tr_text.dart';
import '../../config/app_config.dart';

import '../../models/attendance/attendance_model.dart';
import '../../models/request/attendance_requests.dart';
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

/// Caretaker check-in. An accepted assignment is always sent.
Future<bool> checkInForm(BuildContext context, {int? assignmentId}) {
  final services = context.services;
  return showAppForm(
    context,
    title: 'Check in',
    submitLabel: 'Check in',
    checkInStyle: true,
    fields: [
      FormFieldSpec('assignment', 'Accepted assignment',
          type: FieldType.dropdown,
          required: true,
          initial: assignmentId,
          loadOptions: context.lookup.acceptedAssignments),
      const FormFieldSpec('check_in_location', 'Location'),
      const FormFieldSpec('remarks', 'Remarks', type: FieldType.multiline),
    ],
    onSubmit: (values, _) =>
        services.attendance.checkIn(CheckInRequest.fromForm(values)),
  );
}

ResourceConfig<AttendanceModel> attendanceConfig(BuildContext context) {
  final api = context.services.attendance;
  final lookup = context.lookup;
  final isAdmin = context.isAdmin;
  return ResourceConfig<AttendanceModel>(
    title: isAdmin ? 'Attendance' : 'Attendance History',
    icon: Icons.event_available_outlined,
    load: isAdmin ? api.all : api.mine,
    emptyMessage: 'No attendance records.',
    titleOf: (a) => Fmt.date(a.attendanceDate) ?? '-',
    subtitleOf: (a) => isAdmin
        ? '${a.caretakerEmail} - ${a.workingHours} h'
        : '${a.workingHours} working hours',
    statusOf: (a) => a.status,
    extra: (context, a) => _AttendanceProof(record: a),
    fields: [
      InfoField('Caretaker', (a) => a.caretakerEmail, column: isAdmin),
      if (!context.isCaretaker)
        InfoField('Assignment', (a) => a.assignmentId?.toString()),
      InfoField('Check in', (a) => Fmt.dateTime(a.checkIn), column: true),
      InfoField('Check out', (a) => Fmt.dateTime(a.checkOut), column: true),
      InfoField('Hours', (a) => a.workingHours, column: true),
      InfoField('Check-in location', (a) => a.checkInLocation),
      InfoField('Check-out location', (a) => a.checkOutLocation),
      InfoField('Check-in map', (a) => a.checkInMapUrl),
      InfoField('Check-out map', (a) => a.checkOutMapUrl),
      InfoField('Remarks', (a) => a.remarks),
    ],
    actions: [
      if (!isAdmin)
        ItemAction(
          label: 'Check out',
          icon: Icons.logout,
          visible: (a) => a.checkIn != null && a.checkOut == null,
          run: (context, a) => showAppForm(
            context,
            title: 'Check out',
            submitLabel: 'Check out',
            fields: const [
              FormFieldSpec('check_out_location', 'Location'),
            ],
            onSubmit: (values, _) => api.checkOut(CheckOutRequest.fromForm(
                <String, dynamic>{...values, 'attendance_id': a.id})),
          ),
        ),
      if (isAdmin) ...[
        ItemAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          run: (context, a) => showAppForm(
            context,
            title: 'Edit attendance',
            fields: [
              FormFieldSpec('attendance_date', 'Date',
                  type: FieldType.date,
                  required: true,
                  initial: a.attendanceDate),
              FormFieldSpec('status', 'Status',
                  type: FieldType.dropdown,
                  initial: a.status,
                  options: choiceOptions(Choices.attendanceStatus)),
              FormFieldSpec('check_in', 'Check in',
                  type: FieldType.dateTime, initial: a.checkIn),
              FormFieldSpec('check_out', 'Check out',
                  type: FieldType.dateTime,
                  initial: a.checkOut,
                  helper: 'Working hours are not recalculated by the server.'),
              FormFieldSpec('check_in_location', 'Check-in location',
                  initial: a.checkInLocation),
              FormFieldSpec('check_out_location', 'Check-out location',
                  initial: a.checkOutLocation),
              FormFieldSpec('remarks', 'Remarks',
                  type: FieldType.multiline, initial: a.remarks),
            ],
            onSubmit: (values, _) => api.update(
                AttendanceUpdateRequest.fromForm(
                    <String, dynamic>{...values, 'attendance_id': a.id})),
          ),
        ),
        ItemAction(
          label: 'Delete',
          icon: Icons.delete_outline,
          danger: true,
          run: (context, a) => confirmAndRun(context,
              title: 'Delete',
              message: 'Permanently delete this attendance record?',
              danger: true,
              action: () => api.delete(a.id)),
        ),
      ],
    ],
    listActions: [
      if (!isAdmin) ListAction('Check in', Icons.login, checkInForm),
    ],
    filters: [
      if (!isAdmin) dateFilter('Date', api.mine),
      if (isAdmin) ...[
        dateFilter('Date', api.byDate),
        ListFilter<AttendanceModel>('Month', (context) async {
          final now = DateTime.now();
          final values = await promptValues(context, 'Month', [
            FormFieldSpec('year', 'Year',
                type: FieldType.integer, required: true, initial: now.year),
            FormFieldSpec('month', 'Month',
                type: FieldType.dropdown,
                required: true,
                initial: now.month,
                options: [for (var m = 1; m <= 12; m++) Option(m, '$m')]),
          ]);
          if (values == null) return null;
          return () =>
              api.monthly(asInt(values['year']), asInt(values['month']));
        }),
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


/// Live photo + map links saved with the attendance.
class _AttendanceProof extends StatelessWidget {
  const _AttendanceProof({required this.record});

  final AttendanceModel record;

  @override
  Widget build(BuildContext context) {
    final photo = record.checkInPhoto;
    if (photo == null && record.checkInMapUrl == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (photo != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                AppConfig.mediaUrl(photo),
                width: 140,
                height: 140,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    const SizedBox(width: 140, height: 140,
                        child: Icon(Icons.image_not_supported_outlined)),
              ),
            ),
          if (record.checkInMapUrl != null)
            OutlinedButton.icon(
              onPressed: () => launchUrl(Uri.parse(record.checkInMapUrl!),
                  mode: LaunchMode.externalApplication),
              icon: const Icon(Icons.location_on_outlined),
              label: const Text('Check-in on map'),
            ),
          if (record.checkOutMapUrl != null)
            OutlinedButton.icon(
              onPressed: () => launchUrl(Uri.parse(record.checkOutMapUrl!),
                  mode: LaunchMode.externalApplication),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Check-out on map'),
            ),
        ],
      ),
    );
  }
}
