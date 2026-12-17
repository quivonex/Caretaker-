import '../../services/app_services.dart';
import '../../utils/helpers.dart';
import '../../utils/json.dart';
import '../../widgets/text_fields/form_field_spec.dart';

/// Dropdown options for backend enum values.
List<Option> choiceOptions(List<String> values) =>
    [for (final v in values) Option(v, Fmt.label(v))];

/// "Ravi - Elder Care for Mrs Patil" (no ids).
String _job(String? caretaker, String? service, String? patient) {
  final work = [
    if ((service ?? '').isNotEmpty) service,
    if ((patient ?? '').isNotEmpty) 'for $patient',
  ].join(' ');
  return [
    if ((caretaker ?? '').isNotEmpty) caretaker,
    if (work.isNotEmpty) work,
  ].join(' - ').ifEmpty('Care visit');
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}

/// Dropdown options loaded from backend lists.
class Lookup {
  const Lookup(this.services, {this.isCaretaker = false});

  final AppServices services;
  final bool isCaretaker;

  /// Value is the caretaker's USER id (assignments, attendance, ...).
  Future<List<Option>> caretakerUsers(Json _) async => [
        for (final c in await services.caretakers.caretakers())
          if (c.isActive)
            Option(c.user,
                '${c.userName.isEmpty ? c.userEmail : c.userName} (${c.employeeCode})'),
      ];

  Future<List<Option>> patients(Json _) async => [
        for (final p in await services.patients.patients())
          Option(p.id, p.patientName),
      ];

  Future<List<Option>> addresses(Json _) async => [
        for (final a in await services.customers.addresses())
          Option(a.id, '${a.addressLine1}, ${a.city}'),
      ];

  Future<List<Option>> careServices(Json _) async => [
        for (final s in await services.catalog.services())
          Option(s.id, '${s.name} - ${Fmt.money(s.price)}'),
      ];

  Future<List<Option>> categories(Json _) async => [
        for (final c in await services.catalog.categories())
          Option(c.id, c.name),
      ];

  Future<List<Option>> approvedRequests(Json _) async => [
        // ASSIGNED too: the same request can go to several caretakers;
        // the first one who accepts gets it.
        for (final r in [
          ...await services.careRequests.byStatus('APPROVED'),
          ...await services.careRequests.byStatus('ASSIGNED'),
        ])
          Option(r.id, '${r.serviceName} - ${r.patientName}'),
      ];

  /// Customer: caretaker visits on my care requests.
  Future<List<Option>> myAssignments(Json _) async => [
        for (final a in await services.assignments.forCustomer())
          Option(a.id,
              '${_job(a.caretakerName ?? a.caretakerEmail, a.serviceName, a.patientName)} (${Fmt.label(a.status)})'),
      ];

  /// Customer: completed visits that can be rated.
  Future<List<Option>> ratableAssignments(Json _) async => [
        for (final a in await services.assignments.forCustomer())
          if (a.status == 'COMPLETED' || a.status == 'ACCEPTED')
            Option(a.id,
                _job(a.caretakerName ?? a.caretakerEmail, a.serviceName, a.patientName)),
      ];

  /// Caretaker: own jobs (for a complaint about one of them).
  Future<List<Option>> caretakerJobs(Json _) async => [
        for (final a in await services.assignments.mine())
          if (a.status != 'TAKEN')
            Option(a.id, _job(null, a.serviceName, a.patientName)),
      ];

  /// Customer: my instrument requests.
  Future<List<Option>> myEquipmentRequests(Json _) async => [
        for (final e in await services.equipment.mine())
          Option(e.id, '${e.equipmentName} (${e.requestNumber})'),
      ];

  Future<List<Option>> acceptedAssignments(Json _) async => [
        for (final a in await services.assignments.mine())
          if (a.status == 'ACCEPTED')
            Option(
              a.id,
              isCaretaker
                  ? _job(null, a.serviceName, a.patientName)
                  : _job(a.caretakerName ?? a.caretakerEmail, a.serviceName,
                      a.patientName),
            ),
      ];

  Future<List<Option>> successfulPayments(Json _) async => [
        for (final p in await services.payments.byStatus('SUCCESS'))
          Option(p.id, '${Fmt.money(p.amount)} - ${p.customerEmail}'),
      ];

  /// Value is the administrator's PROFILE id.
  Future<List<Option>> administrators(Json _) async => [
        for (final a in await services.administrators.administrators())
          Option(a.id, '${a.firstName} ${a.lastName} (${a.employeeCode})'),
      ];

  /// Value is the administrator's USER id.
  Future<List<Option>> administratorUsers(Json _) async => [
        for (final a in await services.administrators.administrators())
          if (a.isActive) Option(a.user, '${a.firstName} ${a.lastName} (${a.email})'),
      ];

  Future<List<Option>> states(Json _) async => [
        for (final s in await services.locations.states()) Option(s.id, s.name),
      ];

  Future<List<Option>> districts(Json values) async => [
        for (final d in await services.locations.districts(asIntOrNull(values['state'])))
          Option(d.id, d.name),
      ];

  Future<List<Option>> talukas(Json values) async => [
        for (final t in await services.locations.talukas(asIntOrNull(values['district'])))
          Option(t.id, t.name),
      ];

  Future<List<Option>> villages(Json values) async => [
        for (final v in await services.locations.villages(asIntOrNull(values['taluka'])))
          Option(v.id, v.name),
      ];

  /// State -> district -> taluka -> village dropdowns.
  List<FormFieldSpec> locationFields({
    int? state,
    int? district,
    int? taluka,
    int? village,
    bool stateRequired = false,
  }) =>
      [
        FormFieldSpec('state', 'State',
            type: FieldType.dropdown,
            required: stateRequired,
            initial: state,
            loadOptions: states),
        FormFieldSpec('district', 'District',
            type: FieldType.dropdown,
            initial: district,
            dependsOn: 'state',
            loadOptions: districts),
        FormFieldSpec('taluka', 'Taluka',
            type: FieldType.dropdown,
            initial: taluka,
            dependsOn: 'district',
            loadOptions: talukas),
        FormFieldSpec('village', 'Village',
            type: FieldType.dropdown,
            initial: village,
            dependsOn: 'taluka',
            loadOptions: villages),
      ];
}
