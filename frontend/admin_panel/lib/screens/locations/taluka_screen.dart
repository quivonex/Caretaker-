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

class TalukaScreen extends StatelessWidget {
  const TalukaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.services.locations;
    Future<List<Option>> districtOptions(Map<String, dynamic> _) async => [
          for (final p in await api.districts())
            Option(p.id, '${p.name} (${p.stateName})'),
        ];

    List<FormFieldSpec> formFields(TalukaModel? item) => [
          FormFieldSpec('district', 'District',
              type: FieldType.dropdown,
              required: true,
              initial: item?.district,
              loadOptions: districtOptions),
          FormFieldSpec('name', 'Name', required: true, initial: item?.name),
          FormFieldSpec('is_active', 'Active',
              type: FieldType.toggle, initial: item?.isActive ?? true),
        ];

    return ResourcePage<TalukaModel>(
      config: ResourceConfig<TalukaModel>(
        title: 'Talukas',
        icon: Icons.holiday_village,
        load: api.talukas,
        emptyMessage: 'No talukas yet.',
        titleOf: (x) => x.name,
        statusOf: (x) => x.isActive ? 'ACTIVE' : 'INACTIVE',
        fields: [
          InfoField('District', (x) => x.districtName, column: true),
          InfoField('State', (x) => x.stateName, column: true),
        ],
        actions: [
          ItemAction(
            label: 'Edit',
            icon: Icons.edit_outlined,
            run: (context, x) => showAppForm(
              context,
              title: 'Edit taluka',
              fields: formFields(x),
              onSubmit: (values, _) => api.updateTaluka(TalukaUpdateRequest.fromForm(
                  <String, dynamic>{...values, 'taluka_id': x.id})),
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
                action: () => api.deleteTaluka(x.id)),
          ),
        ],
        listActions: [
          ListAction(
            'Add taluka',
            Icons.add,
            (context) => showAppForm(
              context,
              title: 'New taluka',
              fields: formFields(null),
              onSubmit: (values, _) =>
                  api.createTaluka(TalukaCreateRequest.fromForm(values)),
            ),
          ),
        ],
        filters: [
          valueFilter(
            'District',
            FormFieldSpec('district', 'District',
                type: FieldType.dropdown,
                required: true,
                loadOptions: districtOptions),
            (value) => api.talukas(asInt(value)),
          ),
        ],
      ),
    );
  }
}
