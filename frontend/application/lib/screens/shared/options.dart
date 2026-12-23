import 'package:flutter/services.dart';

import '../../models/locations/location_models.dart';
import '../../services/app_services.dart';
import '../../utils/helpers.dart';
import '../../utils/json.dart';
import '../../utils/validators.dart';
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
          Option(
              p.id,
              [
                p.patientName,
                genderLabel(p.gender),
                if (p.ageYears != null) '${p.ageYears} yrs',
                if ((p.doctorName ?? '').isNotEmpty) 'Dr. ${p.doctorName}',
              ].join(' - ')),
      ];

  /// Centers for a care request; empty unless the patient stays at one.
  Future<List<Option>> careCenters(Json values) async {
    if (values['care_location'] != 'CENTER') return const [];
    return [
      for (final c in await services.centers.list())
        if (c.id != null)
          Option(
              c.id!,
              [
                c.name.isEmpty ? c.adminName : c.name,
                if (c.dailyRate != null) '${Fmt.money(c.dailyRate)}/day',
                if (c.monthlyRate != null) '${Fmt.money(c.monthlyRate)}/month',
              ].join(' - ')),
    ];
  }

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

  /// Villages of the chosen taluka (all of them, whatever pincode is
  /// typed). With a district but no taluka: the pincode's villages in that
  /// district, else the district's villages that have no taluka. With
  /// nothing chosen: the typed pincode's villages.
  Future<List<Option>> villages(Json values) async {
    final taluka = asIntOrNull(values['taluka']);
    final district = asIntOrNull(values['district']);
    final pin = '${values['pincode'] ?? ''}'.trim();
    final hasPin = RegExp(r'^\d{6}$').hasMatch(pin);
    final api = services.locations;
    List<Option> options(List<VillageModel> list) =>
        [for (final v in list) Option(v.id, v.display)];

    if (taluka != null) {
      return options(await api.villages(talukaId: taluka, limit: 2000));
    }
    if (district != null) {
      if (hasPin) {
        final list = await api.villages(districtId: district, pincode: pin);
        if (list.isNotEmpty) return options(list);
      }
      return options(await api.villages(
          districtId: district, noTaluka: true, limit: 2000));
    }
    if (hasPin) return options(await api.villages(pincode: pin));
    return const [];
  }

  /// Pincode -> state, district, taluka and village of a location form.
  /// When the pincode is in more than one district the district is left
  /// for the user to pick from just those districts.
  Future<AutoFill?> pincodeFill(String text, Json values) async {
    if (!RegExp(r'^\d{6}$').hasMatch(text)) return null;
    return fillFromPincode(await services.locations.pincodeLookup(text));
  }

  /// The form values for one pincode lookup (kept apart for tests).
  static AutoFill fillFromPincode(PincodeLookup l) {
    final many = l.manyDistricts;
    final villages = [for (final v in l.villages) Option(v.id, v.display)];
    return AutoFill(
      values: {
        'state': l.state?.id,
        'district': many ? null : l.district?.id,
        'taluka': many ? null : l.taluka?.id,
        'village': l.villages.length == 1 ? l.villages.first.id : null,
      },
      options: {
        if (many)
          'district': [for (final d in l.districts) Option(d.id, d.name)],
        if (!many) 'village': villages,
      },
      message: many
          ? 'This pincode is in ${l.districts.length} districts. Pick the district.'
          : [
              l.district?.name,
              l.state?.name,
              '${l.villages.length} area${l.villages.length == 1 ? '' : 's'}',
            ].whereType<String>().join(', '),
    );
  }

  /// Pincode -> city and state of a plain-text address (patients).
  Future<AutoFill?> addressFill(String text, Json values) async {
    if (!RegExp(r'^\d{6}$').hasMatch(text)) return null;
    final l = await services.locations.pincodeLookup(text);
    final area = l.villages.length == 1 ? l.villages.first.name : null;
    return AutoFill(
      values: {
        'city': l.district?.name ?? '',
        'state': l.state?.name ?? '',
        if (area != null && '${values['address_line_2'] ?? ''}'.isEmpty)
          'address_line_2': area,
      },
      message: [l.district?.name, l.state?.name].whereType<String>().join(', '),
    );
  }

  /// Optional pincode box, then state -> district -> taluka -> village.
  /// Typing the pincode fills the rest.
  List<FormFieldSpec> locationFields({
    int? state,
    int? district,
    int? taluka,
    int? village,
    bool stateRequired = false,
    bool withPincode = false,
    String? pincode,
    bool pincodeRequired = false,
  }) =>
      [
        if (withPincode)
          FormFieldSpec('pincode', 'Pincode',
              type: FieldType.phone,
              initial: pincode,
              required: pincodeRequired,
              maxLength: 6,
              formatters: [FilteringTextInputFormatter.digitsOnly],
              helper: 'Type the pincode to fill state, district and village',
              validator: (v) => v.isEmpty ? null : Validators.pincode(v),
              autofill: pincodeFill),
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
            loadOptions: talukas,
            helper: 'Leave empty if the village has no taluka'),
        FormFieldSpec('village', 'Village / area',
            type: FieldType.dropdown,
            initial: village,
            dependsOn: 'taluka',
            loadWithoutParent: true,
            loadOptions: villages),
      ];
}

// ---- New request, center and payment choices ----

/// `FEMALE` -> `Ladies`, `MALE` -> `Gents`.
String genderLabel(String? g) => switch (g) {
      'FEMALE' => 'Ladies',
      'MALE' => 'Gents',
      null || '' => '-',
      _ => Fmt.label(g),
    };

/// Daily, weekly or monthly care.
const careBasisOptions = <Option>[
  Option('DAILY', 'Daily basis'),
  Option('WEEKLY', 'Weekly basis'),
  Option('MONTHLY', 'Monthly basis'),
];

/// Where the patient stays while cared for.
const careLocationOptions = <Option>[
  Option('HOME', 'At home (caretaker comes home)'),
  Option('CENTER', 'At a caretaker center'),
];

<<<<<<< HEAD
/// Who gives the caretaker food / a place to stay.
const providedByOptions = <Option>[
  Option('CUSTOMER', 'Customer (patient family)'),
  Option('CARETAKER_ADMIN', 'Caretaker admin / center'),
  Option('CARETAKER', 'Caretaker arranges own'),
];

String providedByLabel(String? v) => switch (v) {
      'CUSTOMER' => 'Customer',
      'CARETAKER_ADMIN' => 'Caretaker admin / center',
      'CARETAKER' => 'Caretaker (own)',
      _ => Fmt.label(v),
    };

=======
>>>>>>> 1497d10 (updated code 231226)
String careBasisLabel(String? v) => switch (v) {
      'DAILY' => 'Daily',
      'WEEKLY' => 'Weekly',
      'MONTHLY' => 'Monthly',
      _ => Fmt.label(v),
    };

String careLocationLabel(String? v) => switch (v) {
      'HOME' => 'At home',
      'CENTER' => 'Caretaker center',
      _ => Fmt.label(v),
    };

/// Sell or rent an instrument.
const instrumentModeOptions = <Option>[
  Option('SELL', 'Sell only'),
  Option('RENT', 'Rent only'),
  Option('BOTH', 'Sell and rent'),
];

const rentBasisOptions = <Option>[
  Option('DAILY', 'Per day'),
  Option('MONTHLY', 'Per month'),
];

/// Payment state in plain words, the same on every screen.
String paymentStatusLabel(String? v) => switch (v) {
      null || '' || 'NOT_PAID' || 'UNPAID' => 'Not paid',
      'PENDING' || 'PENDING_VERIFICATION' => 'Paid - waiting for check',
      'PARTIALLY_PAID' => 'Part paid',
      'NOT_DUE' => 'Not due yet',
      'WAIVED' => 'Waived',
      'SUCCESS' || 'PAID' => 'Paid',
      'FAILED' => 'Failed',
      'REFUND_PENDING' => 'Refund pending',
      'REFUNDED' => 'Refunded',
      'DUE' => 'Due',
      _ => Fmt.label(v),
    };

/// Addict / non addict (caretaker profile).
const addictionOptions = <Option>[
  Option(false, 'Non addict'),
  Option(true, 'Addict (alcohol / tobacco / drugs)'),
];

String? addictionLabel(bool? v) =>
    v == null ? null : (v ? 'Addict' : 'Non addict');
