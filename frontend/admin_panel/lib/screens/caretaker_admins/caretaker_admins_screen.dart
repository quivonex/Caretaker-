import 'package:flutter/material.dart';

import '../../models/administrators/administrator_model.dart';
import '../../models/request/administrator_requests.dart';
import '../../utils/helpers.dart';
import '../../utils/validators.dart';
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
    final api = context.services.administrators;
    final lookup = context.lookup;
    return ResourcePage<AdministratorModel>(
      config: ResourceConfig<AdministratorModel>(
        title: 'Caretaker Admins',
        icon: Icons.admin_panel_settings_outlined,
        load: api.administrators,
        emptyMessage: 'No caretaker admins yet.',
        titleOf: (a) => '${a.firstName} ${a.lastName}'.trim(),
        subtitleOf: (a) => '${a.employeeCode} - ${a.email}',
        statusOf: (a) => a.isActive ? 'ACTIVE' : 'INACTIVE',
        fields: [
          InfoField('Email', (a) => a.email, column: true),
          InfoField('Employee code', (a) => a.employeeCode, column: true),
          InfoField('Phone', (a) => a.phone, column: true),
          InfoField('Designation', (a) => a.designation, column: true),
          InfoField('Joined', (a) => Fmt.date(a.joiningDate)),
        ],
        actions: [
          ItemAction(
            label: 'Edit',
            icon: Icons.edit_outlined,
            run: (context, a) => showAppForm(
              context,
              title: 'Edit caretaker admin',
              fields: _profileFields(a),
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
            return () => api.filterByLocation(values);
          }),
        ],
      ),
    );
  }
}
