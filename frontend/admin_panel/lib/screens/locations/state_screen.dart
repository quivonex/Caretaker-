import 'package:flutter/material.dart';

import '../../models/locations/location_models.dart';
import '../../models/request/location_requests.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_page.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import '../shared/context_ext.dart';

class StateScreen extends StatelessWidget {
  const StateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.services.locations;

    List<FormFieldSpec> formFields(StateModel? item) => [
          FormFieldSpec('name', 'Name', required: true, initial: item?.name),
          FormFieldSpec('code', 'Code', required: true, initial: item?.code),
          FormFieldSpec('country', 'Country', initial: item?.country),
          FormFieldSpec('is_active', 'Active',
              type: FieldType.toggle, initial: item?.isActive ?? true),
        ];

    return ResourcePage<StateModel>(
      config: ResourceConfig<StateModel>(
        title: 'States',
        icon: Icons.public,
        load: api.states,
        emptyMessage: 'No states yet.',
        titleOf: (x) => x.name,
        statusOf: (x) => x.isActive ? 'ACTIVE' : 'INACTIVE',
        fields: [
          InfoField('Code', (x) => x.code, column: true),
          InfoField('Country', (x) => x.country, column: true),
        ],
        actions: [
          ItemAction(
            label: 'Edit',
            icon: Icons.edit_outlined,
            run: (context, x) => showAppForm(
              context,
              title: 'Edit state',
              fields: formFields(x),
              onSubmit: (values, _) => api.updateState(StateUpdateRequest.fromForm(
                  <String, dynamic>{...values, 'state_id': x.id})),
            ),
          ),
          ItemAction(
            label: 'Deactivate',
            icon: Icons.delete_outline,
            danger: true,
            run: (context, x) => confirmAndRun(context,
                title: 'Deactivate',
                message:
                    'Deactivate ${x.name}? The server will no longer list it.',
                danger: true,
                action: () => api.deleteState(x.id)),
          ),
        ],
        listActions: [
          ListAction(
            'Add state',
            Icons.add,
            (context) => showAppForm(
              context,
              title: 'New state',
              fields: formFields(null),
              onSubmit: (values, _) =>
                  api.createState(StateCreateRequest.fromForm(values)),
            ),
          ),
        ],
      ),
    );
  }
}
