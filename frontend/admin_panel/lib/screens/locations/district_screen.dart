import 'package:flutter/material.dart';

import '../../models/locations/location_models.dart';
import '../../models/request/location_requests.dart';
import '../../utils/json.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_page.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import '../shared/context_ext.dart';
import '../shared/prompts.dart';

class DistrictScreen extends StatelessWidget {
  const DistrictScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.services.locations;
    final lookup = context.lookup;

    List<FormFieldSpec> formFields(DistrictModel? item) => [
          FormFieldSpec('state', 'State',
              type: FieldType.dropdown,
              required: true,
              initial: item?.state,
              loadOptions: lookup.states),
          FormFieldSpec('name', 'Name', required: true, initial: item?.name),
          FormFieldSpec('is_active', 'Active',
              type: FieldType.toggle, initial: item?.isActive ?? true),
        ];

    return ResourcePage<DistrictModel>(
      config: ResourceConfig<DistrictModel>(
        title: 'Districts',
        icon: Icons.location_city,
        load: api.districts,
        emptyMessage: 'No districts yet.',
        titleOf: (x) => x.name,
        statusOf: (x) => x.isActive ? 'ACTIVE' : 'INACTIVE',
        fields: [
          InfoField('State', (x) => x.stateName, column: true),
        ],
        actions: [
          ItemAction(
            label: 'Edit',
            icon: Icons.edit_outlined,
            run: (context, x) => showAppForm(
              context,
              title: 'Edit district',
              fields: formFields(x),
              onSubmit: (values, _) => api.updateDistrict(DistrictUpdateRequest.fromForm(
                  <String, dynamic>{...values, 'district_id': x.id})),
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
                action: () => api.deleteDistrict(x.id)),
          ),
        ],
        listActions: [
          ListAction(
            'Add district',
            Icons.add,
            (context) => showAppForm(
              context,
              title: 'New district',
              fields: formFields(null),
              onSubmit: (values, _) =>
                  api.createDistrict(DistrictCreateRequest.fromForm(values)),
            ),
          ),
        ],
        filters: [
          valueFilter(
            'State',
            FormFieldSpec('state', 'State',
                type: FieldType.dropdown,
                required: true,
                loadOptions: lookup.states),
            (value) => api.districts(asInt(value)),
          ),
        ],
      ),
    );
  }
}
