import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/locations/location_models.dart';
import '../../models/request/location_requests.dart';
import '../../utils/validators.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_page.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import '../shared/context_ext.dart';
import '../shared/prompts.dart';

/// Villages / post offices. There are about 1.65 lakh, so the server sends
/// them in pages of 500: use the filters (pincode, search, district) to
/// find one.
class VillageScreen extends StatelessWidget {
  const VillageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.services.locations;
    final lookup = context.lookup;

    List<FormFieldSpec> formFields(VillageModel? item) => [
          FormFieldSpec('pincode', 'Pincode',
              type: FieldType.phone,
              initial: item?.pincode,
              maxLength: 6,
              formatters: [FilteringTextInputFormatter.digitsOnly],
              helper: 'Type the pincode to fill state, district and taluka',
              validator: (v) => v.isEmpty ? null : Validators.pincode(v),
              autofill: (text, values) async {
                final fill = await lookup.pincodeFill(text, values);
                if (fill == null) return null;
                // Keep the place fields; this form makes a new village.
                return AutoFill(
                  values: {
                    for (final e in fill.values.entries)
                      if (e.key != 'village') e.key: e.value,
                  },
                  options: {
                    for (final e in fill.options.entries)
                      if (e.key != 'village') e.key: e.value,
                  },
                  message: fill.message,
                );
              }),
          FormFieldSpec('state', 'State',
              type: FieldType.dropdown,
              required: true,
              initial: item?.stateId,
              loadOptions: lookup.states),
          FormFieldSpec('district', 'District',
              type: FieldType.dropdown,
              required: true,
              initial: item?.district,
              dependsOn: 'state',
              loadOptions: lookup.districts),
          FormFieldSpec('taluka', 'Taluka',
              type: FieldType.dropdown,
              initial: item?.taluka,
              dependsOn: 'district',
              loadOptions: lookup.talukas,
              helper: 'Leave empty if the village has no taluka'),
          FormFieldSpec('name', 'Village / post office name',
              required: true, initial: item?.name),
          FormFieldSpec('is_active', 'Active',
              type: FieldType.toggle, initial: item?.isActive ?? true),
        ];

    return ResourcePage<VillageModel>(
      config: ResourceConfig<VillageModel>(
        title: 'Villages',
        icon: Icons.cottage,
        load: () => api.villages(),
        notice: 'Showing the first 500 villages. Use Pincode, Search or '
            'District to find others.',
        emptyMessage: 'No villages found.',
        titleOf: (x) => x.display,
        subtitleOf: (x) => [
          if (x.talukaName.isNotEmpty) x.talukaName,
          x.districtName,
          x.stateName,
        ].where((p) => p.isNotEmpty).join(', '),
        statusOf: (x) => x.isActive ? 'ACTIVE' : 'INACTIVE',
        fields: [
          InfoField('Taluka',
              (x) => x.talukaName.isEmpty ? 'No taluka' : x.talukaName,
              column: true),
          InfoField('District', (x) => x.districtName, column: true),
          InfoField('State', (x) => x.stateName),
          InfoField('Pincode', (x) => x.pincode, column: true),
          InfoField('Post office',
              (x) => [
                    x.officeName,
                    x.officeTypeLabel,
                  ].whereType<String>().where((p) => p.isNotEmpty).join(' - ')),
        ],
        actions: [
          ItemAction(
            label: 'Edit',
            icon: Icons.edit_outlined,
            run: (context, x) => showAppForm(
              context,
              title: 'Edit village',
              fields: formFields(x),
              onSubmit: (values, _) => api.updateVillage(
                  VillageUpdateRequest.fromForm(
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
                    'Deactivate ${x.display}? The server will no longer list it.',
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
            'Pincode',
            FormFieldSpec('pincode', 'Pincode',
                type: FieldType.phone,
                required: true,
                maxLength: 6,
                formatters: [FilteringTextInputFormatter.digitsOnly],
                validator: Validators.pincode),
            (value) => api.villages(pincode: '$value'),
          ),
          valueFilter(
            'Search',
            const FormFieldSpec('search', 'Village or post office name',
                required: true),
            (value) => api.villages(search: '$value'),
          ),
          ListFilter<VillageModel>('District', (context) async {
            final values = await promptValues(context, 'District', [
              FormFieldSpec('state', 'State',
                  type: FieldType.dropdown,
                  required: true,
                  loadOptions: lookup.states),
              FormFieldSpec('district', 'District',
                  type: FieldType.dropdown,
                  required: true,
                  dependsOn: 'state',
                  loadOptions: lookup.districts),
              FormFieldSpec('taluka', 'Taluka (optional)',
                  type: FieldType.dropdown,
                  dependsOn: 'district',
                  loadOptions: lookup.talukas),
            ]);
            final district = values?['district'];
            if (district == null) return null;
            final taluka = values?['taluka'];
            return () => taluka == null
                ? api.villages(districtId: district as int, limit: 2000)
                : api.villages(talukaId: taluka as int, limit: 2000);
          }),
        ],
      ),
    );
  }
}
