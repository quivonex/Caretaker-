import 'package:flutter/material.dart';

import '../../models/administrators/administrator_model.dart';
import '../../models/assignments/assignment_model.dart';
import '../../models/caretakers/caretaker_model.dart';
import '../../models/ratings/rating_model.dart';
import '../../models/request/caretaker_requests.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../utils/validators.dart';
import '../../widgets/cards/list_block.dart';
import '../../widgets/cards/profile_photo.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_page.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import 'availability_resources.dart';
import 'context_ext.dart';
import 'notification_resources.dart';
import 'options.dart';
import 'prompts.dart';
import 'rating_resources.dart';

/// Editable caretaker profile fields (shared by admin and caretaker forms).
List<FormFieldSpec> caretakerProfileFields(
    Lookup lookup, CaretakerModel? c) {
  return [
    const FormFieldSpec('profile_photo', 'Profile photo',
        type: FieldType.image),
    FormFieldSpec('date_of_birth', 'Date of birth',
        type: FieldType.date, initial: c?.dateOfBirth),
    FormFieldSpec('gender', 'Gender',
        type: FieldType.dropdown,
        initial: c?.gender == '' ? null : c?.gender,
        options: choiceOptions(Choices.gender)),
    FormFieldSpec('qualification', 'Qualification', initial: c?.qualification),
    FormFieldSpec('experience_years', 'Experience (years)',
        type: FieldType.integer, initial: c?.experienceYears),
    FormFieldSpec('skills', 'Skills',
        type: FieldType.multiline, initial: c?.skills),
    FormFieldSpec('languages', 'Languages', initial: c?.languages),
    FormFieldSpec('address', 'Address',
        type: FieldType.multiline, initial: c?.address),
    ...lookup.locationFields(
        state: c?.state,
        district: c?.district,
        taluka: c?.taluka,
        village: c?.village),
    FormFieldSpec('pincode', 'Pincode',
        initial: c?.pincode, validator: Validators.pincode),
    FormFieldSpec('emergency_contact_name', 'Emergency contact name',
        initial: c?.emergencyContactName),
    FormFieldSpec('emergency_contact_number', 'Emergency contact number',
        type: FieldType.phone, initial: c?.emergencyContactNumber),
    FormFieldSpec('joining_date', 'Joining date',
        type: FieldType.date, initial: c?.joiningDate),
  ];
}

String _jobTitle(AssignmentModel a) {
  final text = [a.serviceName, a.patientName]
      .whereType<String>()
      .where((v) => v.isNotEmpty)
      .join(' - ');
  return text.isEmpty ? 'Care request #${a.careRequestId}' : text;
}

String caretakerName(CaretakerModel c) =>
    c.userName.isEmpty ? c.userEmail : c.userName;

ResourceConfig<CaretakerModel> caretakerConfig(BuildContext context) {
  final services = context.services;
  final api = services.caretakers;
  final lookup = context.lookup;

  // Ratings, jobs and the owning caretaker admin, keyed by email.
  final ratings = <String, List<int>>{};
  final jobs = <String, List<AssignmentModel>>{};
  final admins = <String, String>{};
  String key(String? email) => (email ?? '').trim().toLowerCase();
  Loader<CaretakerModel> withDetails(Loader<CaretakerModel> load) => () async {
        final results = await Future.wait<dynamic>([
          load(),
          services.ratings.all().catchError((Object _) => <RatingModel>[]),
          services.assignments.all()
              .catchError((Object _) => <AssignmentModel>[]),
          services.administrators.administrators()
              .catchError((Object _) => <AdministratorModel>[]),
        ]);
        ratings.clear();
        jobs.clear();
        admins.clear();
        for (final r in results[1] as List<RatingModel>) {
          ratings.putIfAbsent(key(r.caretakerEmail), () => []).add(r.rating);
        }
        for (final a in results[2] as List<AssignmentModel>) {
          jobs.putIfAbsent(key(a.caretakerEmail), () => []).add(a);
        }
        for (final a in results[3] as List<AdministratorModel>) {
          final name = '${a.firstName} ${a.lastName}'.trim();
          admins[key(a.email)] = name.isEmpty ? a.email : name;
        }
        return results[0] as List<CaretakerModel>;
      };
  String ratingOf(CaretakerModel c) {
    final list = ratings[key(c.userEmail)] ?? const <int>[];
    if (list.isEmpty) return 'No ratings yet';
    final avg = list.reduce((a, b) => a + b) / list.length;
    return '★ ${avg.toStringAsFixed(1)} (${list.length})';
  }

  String? adminOf(CaretakerModel c) => c.createdByEmail == null
      ? null
      : admins[key(c.createdByEmail)] ?? c.createdByEmail;
  List<AssignmentModel> jobsOf(CaretakerModel c) =>
      jobs[key(c.userEmail)] ?? const [];

  return ResourceConfig<CaretakerModel>(
    title: 'Caretakers',
    icon: Icons.medical_services_outlined,
    load: withDetails(api.caretakers),
    emptyMessage: 'No caretaker profiles.',
    titleOf: caretakerName,
    subtitleOf: (c) =>
        '${c.employeeCode} - ${c.userEmail}${c.isActive ? '' : ' (inactive)'}',
    statusOf: (c) => c.verificationStatus,
    fields: [
      InfoField('Employee code', (c) => c.employeeCode, column: true),
      InfoField('Email', (c) => c.userEmail, column: true),
      InfoField('Caretaker admin', (c) => adminOf(c) ?? 'Not set',
          column: true),
      InfoField('Rating', ratingOf, column: true),
      InfoField('Jobs', (c) {
        final list = jobsOf(c);
        final done = list.where((a) => a.status == 'COMPLETED').length;
        return '${list.length} ($done completed)';
      }, column: true),
      InfoField('Active', (c) => Fmt.yesNo(c.isActive)),
      InfoField('Gender', (c) => c.gender),
      InfoField('Date of birth', (c) => Fmt.date(c.dateOfBirth)),
      InfoField('Qualification', (c) => c.qualification),
      InfoField('Mobile', (c) => c.phone),
      InfoField('Bank', (c) => [c.bankName, c.bankAccountHolder]
          .whereType<String>().where((x) => x.isNotEmpty).join(' - ')),
      InfoField('Account no.', (c) => c.bankAccountNumber),
      InfoField('IFSC', (c) => c.bankIfsc),
      InfoField('UPI ID', (c) => c.upiId),
      InfoField('Registered by', (c) => c.createdByEmail),
      InfoField('Experience (years)', (c) => c.experienceYears?.toString(),
          column: true),
      InfoField('Skills', (c) => c.skills),
      InfoField('Languages', (c) => c.languages),
      InfoField('Address', (c) => c.address),
      InfoField('Pincode', (c) => c.pincode),
      InfoField('Emergency contact', (c) => c.emergencyContactName),
      InfoField('Emergency number', (c) => c.emergencyContactNumber),
      InfoField('Joined', (c) => Fmt.date(c.joiningDate)),
    ],
    extra: (context, c) => ListBlocks([
      ProfilePhoto(path: c.profilePhoto),
      ListBlock(
        title: 'Requests handled',
        icon: Icons.assignment_ind_outlined,
        empty: 'No request has been sent to this caretaker yet.',
        rows: [
          for (final a in jobsOf(c))
            ListBlockRow(
              _jobTitle(a),
              subtitle: 'Customer: ${a.customerName ?? '-'}'
                  ' - Sent ${Fmt.date(a.assignedAt) ?? '-'}'
                  '${a.workStatus == null ? '' : ' - Work: ${Fmt.label(a.workStatus)}'}',
              status: a.status,
              icon: Icons.assignment_outlined,
            ),
        ],
      ),
    ]),
    actions: [
      ItemAction(
        label: 'Edit',
        icon: Icons.edit_outlined,
        run: (context, c) => showAppForm(
          context,
          title: 'Edit caretaker',
          fields: [
            FormFieldSpec('employee_code', 'Employee code',
                required: true, initial: c.employeeCode),
            ...caretakerProfileFields(lookup, c),
          ],
          onSubmit: (values, photo) => api.update(
              CaretakerUpdateRequest.fromForm(
                  <String, dynamic>{...values, 'caretaker_id': c.id}),
              photo),
        ),
      ),
      ItemAction(
        label: 'Verify',
        icon: Icons.verified_outlined,
        visible: (c) => c.verificationStatus != 'VERIFIED',
        run: (context, c) =>
            runAction(context, () => api.verify(c.id, 'VERIFIED')),
      ),
      ItemAction(
        label: 'Reject verification',
        icon: Icons.gpp_bad_outlined,
        visible: (c) => c.verificationStatus != 'REJECTED',
        run: (context, c) => confirmAndRun(context,
            title: 'Reject',
            message: 'Reject verification of ${caretakerName(c)}?',
            danger: true,
            action: () => api.verify(c.id, 'REJECTED')),
      ),
      ItemAction(
        label: 'Availability',
        icon: Icons.schedule,
        run: (context, c) async {
          await Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (inner) => ResourceScreen(
                  config: availabilityConfig(inner, caretakerUserId: c.user)),
            ),
          );
          return false;
        },
      ),
      ItemAction(
        label: 'Rating summary',
        icon: Icons.star_outline,
        run: (context, c) async {
          await showRatingSummary(context, c.user);
          return false;
        },
      ),
      ItemAction(
        label: 'Send notification',
        icon: Icons.send_outlined,
        run: (context, c) =>
            sendNotificationForm(context, recipientId: c.user),
      ),
      ItemAction(
        label: 'Deactivate',
        icon: Icons.person_off_outlined,
        danger: true,
        visible: (c) => c.isActive,
        run: (context, c) => confirmAndRun(context,
            title: 'Deactivate',
            message:
                'Deactivate this profile? The caretaker can still sign in.',
            danger: true,
            action: () => api.delete(c.id)),
      ),
    ],
    listActions: [
      ListAction(
        'Add caretaker',
        Icons.person_add_alt,
            (context) => showAppForm(
          context,
          title: 'New caretaker',
          submitLabel: 'Create',
          fields: [
            const FormFieldSpec('first_name', 'First name', required: true),
            const FormFieldSpec('last_name', 'Last name'),
            const FormFieldSpec('email', 'Email',
                type: FieldType.email, required: true),
            const FormFieldSpec('phone', 'Mobile number'),
            const FormFieldSpec('password', 'Password',
                type: FieldType.password,
                required: true,
                validator: Validators.password),
            const FormFieldSpec('employee_code', 'Employee code',
                required: true),
            ...caretakerProfileFields(lookup, null),
          ],
          onSubmit: (values, photo) => api.createAccount(
              CaretakerAccountCreateRequest.fromForm(values), photo),
        ),
      ),
    ],
    filters: [
      valueFilter(
        'Server search',
        const FormFieldSpec('search', 'Search text', required: true),
        (value) => withDetails(() => api.search('$value'))(),
      ),
      ListFilter<CaretakerModel>('Location', (context) async {
        final values =
            await promptValues(context, 'Location', lookup.locationFields());
        if (values == null || values.isEmpty) return null;
        return withDetails(() => api.filterByLocation({
              for (final entry in values.entries) '${entry.key}_id': entry.value,
            }));
      }),
    ],
  );
}
