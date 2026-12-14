import 'package:flutter/material.dart';

import '../../models/locations/location_models.dart';
import '../../models/request/location_requests.dart';
import '../../utils/json.dart';
import '../../utils/validators.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_page.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import '../shared/context_ext.dart';
import '../shared/prompts.dart';

class VillageScreen extends StatelessWidget {
  const VillageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.services.locations;
    Future<List<Option>> talukaOptions(Map<String, dynamic> _) async => [
          for (final p in await api.talukas())
            Option(p.id, '${p.name} (${p.districtName})'),
        ];

    List<FormFieldSpec> formFields(VillageModel? item) => [
          FormFieldSpec('taluka', 'Taluka',
              type: FieldType.dropdown,
              required: true,
              initial: item?.taluka,
              loadOptions: talukaOptions),
          FormFieldSpec('name', 'Name', required: true, initial: item?.name),
          FormFieldSpec('pincode', 'Pincode',
              initial: item?.pincode, validator: Validators.pincode),
          FormFieldSpec('is_active', 'Active',
              type: FieldType.toggle, initial: item?.isActive ?? true),
        ];

    return ResourcePage<VillageModel>(
      config: ResourceConfig<VillageModel>(
        title: 'Villages',
        icon: Icons.cottage,
        load: api.villages,
        emptyMessage: 'No villages yet.',
        titleOf: (x) => x.name,
        statusOf: (x) => x.isActive ? 'ACTIVE' : 'INACTIVE',
        fields: [
          InfoField('Taluka', (x) => x.talukaName, column: true),
          InfoField('District', (x) => x.districtName, column: true),
          InfoField('State', (x) => x.stateName),
          InfoField('Pincode', (x) => x.pincode, column: true),
        ],
        actions: [
          ItemAction(
            label: 'Edit',
            icon: Icons.edit_outlined,
            run: (context, x) => showAppForm(
              context,
              title: 'Edit village',
              fields: formFields(x),
              onSubmit: (values, _) => api.updateVillage(VillageUpdateRequest.fromForm(
                  <String, dynamic>{...values, 'village_id': x.id})),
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
                action: () => api.deleteVillage(x.id)),
          ),
        ],
        listActions: [
          ListAction(
            'Add village',
            Icons.add,
            (context) => showAppForm(
              context,
              title: 'New village',
              fields: formFields(null),
              onSubmit: (values, _) =>
                  api.createVillage(VillageCreateRequest.fromForm(values)),
            ),
          ),
        ],
        filters: [
          valueFilter(
            'Taluka',
            FormFieldSpec('taluka', 'Taluka',
                type: FieldType.dropdown,
                required: true,
                loadOptions: talukaOptions),
            (value) => api.villages(asInt(value)),
          ),
        ],
      ),
    );
  }
}
