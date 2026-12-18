import 'package:flutter/material.dart';

import '../../models/administrators/administrator_model.dart';
import '../../models/request/administrator_requests.dart';
import '../../services/app_services.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_page.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import '../shared/context_ext.dart';

/// Regions assigned to one caretaker admin.
class RegionScreen extends StatefulWidget {
  const RegionScreen({super.key, required this.admin});

  final AdministratorModel admin;

  @override
  State<RegionScreen> createState() => _RegionScreenState();
}

class _RegionScreenState extends State<RegionScreen> {
  // Names come with each region. Older servers send ids only, so states
  // and districts are looked up as a fallback (villages are too many).
  final Map<int, String> _states = {};
  final Map<int, String> _districts = {};

  Future<List<RegionModel>> _load(AppServices s) async {
    final regions = await s.administrators.regions(widget.admin.id);
    if (regions.any((r) => r.stateName == null)) {
      for (final x in await s.locations.states()) {
        _states[x.id] = x.name;
      }
      for (final x in await s.locations.districts()) {
        _districts[x.id] = x.name;
      }
    }
    return regions;
  }

  String? _name(String? name, Map<int, String> names, int? id) {
    if (id == null) return null;
    if ((name ?? '').isNotEmpty) return name;
    return names[id] ?? '-';
  }

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    final api = services.administrators;
    final lookup = context.lookup;
    return ResourceScreen<RegionModel>(
      config: ResourceConfig<RegionModel>(
        title: 'Regions - ${widget.admin.email}',
        icon: Icons.map_outlined,
        load: () => _load(services),
        emptyMessage: 'No region assigned.',
        titleOf: (r) => _name(r.stateName, _states, r.state) ?? '-',
        statusOf: (r) => r.isActive ? 'ACTIVE' : 'INACTIVE',
        fields: [
          InfoField('District', (r) => _name(r.districtName, _districts, r.district),
              column: true),
          InfoField('Taluka', (r) => _name(r.talukaName, const {}, r.taluka),
              column: true),
          InfoField('Village', (r) => _name(r.villageName, const {}, r.village),
              column: true),
        ],
        actions: [
          ItemAction(
            label: 'Edit',
            icon: Icons.edit_outlined,
            run: (context, r) => showAppForm(
              context,
              title: 'Edit region',
              fields: [
                ...lookup.locationFields(
                    withPincode: true,
                    state: r.state,
                    district: r.district,
                    taluka: r.taluka,
                    village: r.village,
                    stateRequired: true),
                FormFieldSpec('is_active', 'Active',
                    type: FieldType.toggle, initial: r.isActive),
              ],
              onSubmit: (values, _) => api.updateRegion(
                  RegionUpdateRequest.fromForm(
                      <String, dynamic>{...values, 'assignment_id': r.id})),
            ),
          ),
        ],
        listActions: [
          ListAction(
            'Assign region',
            Icons.add_location_alt_outlined,
            (context) => showAppForm(
              context,
              title: 'Assign region',
              submitLabel: 'Assign',
              fields: [
                ...lookup.locationFields(withPincode: true, stateRequired: true),
                const FormFieldSpec('is_active', 'Active',
                    type: FieldType.toggle, initial: true),
              ],
              onSubmit: (values, _) => api.assignRegion(
                  RegionAssignRequest.fromForm(<String, dynamic>{
                ...values,
                'admin_id': widget.admin.id,
              })),
            ),
          ),
        ],
      ),
    );
  }
}
