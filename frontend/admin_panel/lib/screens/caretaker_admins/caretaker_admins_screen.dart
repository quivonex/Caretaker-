import 'package:flutter/material.dart';

import '../../models/administrators/administrator_model.dart';
import '../../models/care_requests/care_request_model.dart';
import '../../models/caretakers/caretaker_model.dart';
import '../../models/request/administrator_requests.dart';
import '../../utils/helpers.dart';
import '../../utils/validators.dart';
import '../../widgets/cards/list_block.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_page.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import '../shared/context_ext.dart';
import '../shared/prompts.dart';
import 'region_screen.dart';

class CaretakerAdminsScreen extends StatelessWidget {
  const CaretakerAdminsScreen({super.key});

  List<FormFieldSpec> _profileFields(AdministratorModel? a) => [
        FormFieldSpec('first_name', 'First name',
            required: true, initial: a?.firstName),
        FormFieldSpec('last_name', 'Last name', initial: a?.lastName),
        FormFieldSpec('phone', 'Phone',
            type: FieldType.phone,
            initial: a?.phone,
            validator: Validators.phone),
        FormFieldSpec('employee_code', 'Employee code',
            required: true, initial: a?.employeeCode),
        FormFieldSpec('designation', 'Designation', initial: a?.designation),
        FormFieldSpec('joining_date', 'Joining date',
            type: FieldType.date, initial: a?.joiningDate),
      ];

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    final api = services.administrators;
    final lookup = context.lookup;

    // Team members (caretakers registered by the admin) and the customer
    // requests each admin accepted, keyed by the admin's email.
    final team = <String, List<CaretakerModel>>{};
    final accepted = <String, List<CareRequestModel>>{};
    String key(String? email) => (email ?? '').trim().toLowerCase();
    Loader<AdministratorModel> withWork(Loader<AdministratorModel> load) =>
        () async {
          final results = await Future.wait<dynamic>([
            load(),
            services.caretakers.caretakers().catchError(
                (Object _) => <CaretakerModel>[]),
            services.careRequests.all().catchError(
                (Object _) => <CareRequestModel>[]),
          ]);
          team.clear();
          accepted.clear();
          for (final c in results[1] as List<CaretakerModel>) {
            if (c.createdByEmail == null) continue;
            team.putIfAbsent(key(c.createdByEmail), () => []).add(c);
          }
          for (final r in results[2] as List<CareRequestModel>) {
            if (r.handledByEmail == null) continue;
            accepted.putIfAbsent(key(r.handledByEmail), () => []).add(r);
          }
          return results[0] as List<AdministratorModel>;
        };
    List<CaretakerModel> teamOf(AdministratorModel a) =>
        team[key(a.email)] ?? const [];
    List<CareRequestModel> acceptedBy(AdministratorModel a) =>
        accepted[key(a.email)] ?? const [];

    return ResourcePage<AdministratorModel>(
      config: ResourceConfig<AdministratorModel>(
        title: 'Caretaker Admins',
        icon: Icons.admin_panel_settings_outlined,
        load: withWork(api.administrators),
        emptyMessage: 'No caretaker admins yet.',
        titleOf: (a) => '${a.firstName} ${a.lastName}'.trim(),
        subtitleOf: (a) => '${a.employeeCode} - ${a.email}',
        statusOf: (a) => a.isActive ? 'ACTIVE' : 'INACTIVE',
        fields: [
          InfoField('Email', (a) => a.email, column: true),
          InfoField('Employee code', (a) => a.employeeCode, column: true),
          InfoField('Phone', (a) => a.phone, column: true),
          InfoField('Team', (a) {
            final n = teamOf(a).length;
            return '$n caretaker${n == 1 ? '' : 's'}';
          }, column: true),
          InfoField('Requests accepted', (a) {
            final list = acceptedBy(a);
            final open = list
                .where((r) => !const ['COMPLETED', 'CANCELLED', 'REJECTED']
                    .contains(r.status))
                .length;
            return '${list.length} ($open open)';
          }, column: true),
          InfoField('Designation', (a) => a.designation),
          InfoField('Joined', (a) => Fmt.date(a.joiningDate)),
        ],
        extra: (context, a) => ListBlocks([
          ListBlock(
            title: 'Team members',
            icon: Icons.groups_outlined,
            empty: 'No caretakers registered under this admin yet.',
            rows: [
              for (final c in teamOf(a))
                ListBlockRow(
                  c.userName.trim().isEmpty ? c.userEmail : c.userName,
                  subtitle: [c.employeeCode, c.phone ?? c.userEmail]
                      .where((v) => v.isNotEmpty)
                      .join(' - '),
                  status: c.verificationStatus,
                  icon: Icons.person_outline,
                ),
            ],
          ),
          ListBlock(
            title: 'Customer requests accepted',
            icon: Icons.assignment_turned_in_outlined,
            empty: 'This admin has not accepted any request yet.',
            rows: [
              for (final r in acceptedBy(a))
                ListBlockRow(
                  '${r.serviceName} - ${r.patientName}',
                  subtitle: 'Customer: ${r.customerName ?? r.customerEmail}\n'
                      'Caretaker: ${r.caretakers.isEmpty ? 'not assigned yet' : r.caretakers.map((c) => '${c.name} (${Fmt.label(c.status)})').join(', ')}',
                  status: r.status,
                  icon: Icons.assignment_outlined,
                ),
            ],
          ),
        ]),
        actions: [
          ItemAction(
            label: 'Edit',
            icon: Icons.edit_outlined,
            run: (context, a) => showAppForm(
              context,
              title: 'Edit caretaker admin',
              isEdit: true,
              lastUpdatedAt: a.updatedAt,
              fields: _profileFields(a),
              onReload: () async {
                final list = await api.administrators();
                return list.firstWhere((item) => item.id == a.id).toJson();
              },
              onSubmit: (values, _) => api.update(
                  AdministratorUpdateRequest.fromForm(
                      <String, dynamic>{...values, 'admin_id': a.id})),
            ),
          ),
          ItemAction(
            label: 'Regions',
            icon: Icons.map_outlined,
            run: (context, a) async {
              await Navigator.push(
                context,
                MaterialPageRoute<void>(
                    builder: (_) => RegionScreen(admin: a)),
              );
              return false;
            },
          ),
          ItemAction(
            label: 'Activate',
            icon: Icons.person_add_alt,
            visible: (a) => !a.isActive,
            run: (context, a) =>
                runAction(context, () => api.changeStatus(a.id, true)),
          ),
          ItemAction(
            label: 'Deactivate',
            icon: Icons.person_off_outlined,
            danger: true,
            visible: (a) => a.isActive,
            run: (context, a) => confirmAndRun(context,
                title: 'Deactivate',
                message: 'Deactivate ${a.email}? The login is disabled too.',
                danger: true,
                action: () => api.delete(a.id)),
          ),
        ],
        listActions: [
          ListAction(
            'Add caretaker admin',
            Icons.person_add_alt,
            (context) => showAppForm(
              context,
              title: 'New caretaker admin',
              submitLabel: 'Create',
              fields: [
                const FormFieldSpec('email', 'Email',
                    type: FieldType.email, required: true),
                const FormFieldSpec('password', 'Password',
                    type: FieldType.password,
                    required: true,
                    validator: Validators.password),
                ..._profileFields(null),
              ],
              onSubmit: (values, _) =>
                  api.create(AdministratorCreateRequest.fromForm(values)),
            ),
          ),
        ],
        filters: [
          ListFilter<AdministratorModel>('Region', (context) async {
            final values = await promptValues(
                context, 'Filter by region', lookup.locationFields());
            if (values == null || values.isEmpty) return null;
            return withWork(() => api.filterByLocation(values));
          }),
        ],
      ),
    );
  }
}
