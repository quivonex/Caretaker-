import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../api/api_exception.dart';
import '../../models/patients/patient_model.dart';
import '../../models/request/patient_requests.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../utils/validators.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_page.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import '../shared/context_ext.dart';
import '../shared/options.dart';

class CustomerPatientsScreen extends StatelessWidget {
  const CustomerPatientsScreen({super.key});

  List<FormFieldSpec> _fields(PatientModel? p, [Lookup? lookup]) => [
    FormFieldSpec(
      'patient_name',
      'Patient name',
      required: true,
      initial: p?.patientName,
    ),
    FormFieldSpec(
      'date_of_birth',
      'Date of birth',
      type: FieldType.date,
      initial: p?.dateOfBirth,
      helper: 'Give the date of birth or the age.',
    ),
    FormFieldSpec(
      'gender',
      'Patient is (ladies / gents)',
      type: FieldType.dropdown,
      required: true,
      initial: p?.gender,
      options: const [
        Option('FEMALE', 'Ladies (female)'),
        Option('MALE', 'Gents (male)'),
        Option('OTHER', 'Other'),
      ],
    ),
    FormFieldSpec(
      'age',
      'Age (years)',
      type: FieldType.integer,
      initial: p?.ageYears,
      helper: 'Filled from the date of birth if left empty.',
    ),
    FormFieldSpec('doctor_name', "Patient's doctor", initial: p?.doctorName),
    FormFieldSpec(
      'doctor_phone',
      "Doctor's phone",
      type: FieldType.phone,
      initial: p?.doctorPhone,
      validator: Validators.phone,
    ),
    FormFieldSpec(
      'doctor_hospital',
      'Hospital / clinic',
      initial: p?.doctorHospital,
    ),
    FormFieldSpec(
      'relationship',
      'Relationship',
      type: FieldType.dropdown,
      initial: p?.relationship,
      options: choiceOptions(Choices.relationship),
    ),
    FormFieldSpec(
      'phone',
      'Phone',
      type: FieldType.phone,
      initial: p?.phone,
      validator: Validators.phone,
    ),
    FormFieldSpec(
      'blood_group',
      'Blood group',
      type: FieldType.dropdown,
      initial: p?.bloodGroup,
      options: [for (final g in Choices.bloodGroup) Option(g, g)],
    ),
    FormFieldSpec(
      'medical_condition',
      'Medical condition',
      type: FieldType.multiline,
      initial: p?.medicalCondition,
    ),
    FormFieldSpec(
      'allergies',
      'Allergies',
      type: FieldType.multiline,
      initial: p?.allergies,
    ),
    FormFieldSpec(
      'special_instructions',
      'Special instructions',
      type: FieldType.multiline,
      initial: p?.specialInstructions,
    ),
    FormFieldSpec(
      'address_line_1',
      'Address (house, building, street)',
      required: true,
      initial: p?.addressPart('address_line_1'),
    ),
    FormFieldSpec(
      'address_line_2',
      'Area / locality',
      initial: p?.addressPart('address_line_2'),
    ),
    FormFieldSpec('landmark', 'Landmark', initial: p?.addressPart('landmark')),
    FormFieldSpec(
      'pincode',
      'Pincode',
      type: FieldType.phone,
      required: true,
      maxLength: 6,
      formatters: [FilteringTextInputFormatter.digitsOnly],
      helper: 'Type the pincode to fill city and state',
      validator: Validators.pincode,
      initial: p?.addressPart('pincode'),
      autofill: lookup?.addressFill,
    ),
    FormFieldSpec(
      'city',
      'City / district',
      required: true,
      initial: p?.addressPart('city'),
    ),
    FormFieldSpec('state', 'State', initial: p?.addressPart('state')),
    if (p == null)
      const FormFieldSpec(
        'is_primary',
        'Primary patient',
        type: FieldType.toggle,
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final api = context.services.patients;
    return ResourcePage<PatientModel>(
      showCounts: false,
      config: ResourceConfig<PatientModel>(
        title: 'Patients',
        icon: Icons.personal_injury_outlined,
        load: api.patients,
        emptyMessage: 'Add a patient to request care.',
        titleOf: (p) => '${p.patientName}${p.isPrimary ? ' (primary)' : ''}',
        subtitleOf: (p) => '${genderLabel(p.gender)}'
            '${p.ageYears == null ? '' : ' - ${p.ageYears} yrs'}'
            '${(p.doctorName ?? '').trim().isEmpty ? '' : ' - ${Fmt.doctorName(p.doctorName)}'}',
        fields: [
          InfoField('Ladies / gents', (p) => genderLabel(p.gender),
              column: true),
          InfoField('Age', (p) => p.ageYears == null ? null : '${p.ageYears}',
              column: true),
          InfoField('Doctor', (p) => p.doctorName),
          InfoField('Doctor phone', (p) => p.doctorPhone),
          InfoField('Hospital / clinic', (p) => p.doctorHospital),
          InfoField(
            'Date of birth',
            (p) => Fmt.date(p.dateOfBirth),
            column: true,
          ),
          InfoField(
            'Relationship',
            (p) => Fmt.label(p.relationship),
            column: true,
          ),
          InfoField('Phone', (p) => p.phone),
          InfoField('Address', (p) => p.addressDetails),
          InfoField('Blood group', (p) => p.bloodGroup),
          InfoField('Medical condition', (p) => p.medicalCondition),
          InfoField('Allergies', (p) => p.allergies),
          InfoField('Instructions', (p) => p.specialInstructions),
        ],
        actions: [
          ItemAction(
            label: 'Edit',
            icon: Icons.edit_outlined,
            run: (context, p) => showAppForm(
              context,
              title: 'Edit patient',
              fields: _fields(p, context.lookup),
              onSubmit: (values, _) => api.update(
                PatientUpdateRequest.fromForm(<String, dynamic>{
                  ...values,
                  'patient_id': p.id,
                }),
              ),
            ),
          ),
          ItemAction(
            label: 'Set as primary',
            icon: Icons.star_outline,
            visible: (p) => !p.isPrimary,
            run: (context, p) => runAction(context, () => api.setPrimary(p.id)),
          ),
          ItemAction(
            label: 'Delete',
            icon: Icons.delete_outline,
            danger: true,
            run: (context, p) => confirmAndRun(
              context,
              title: 'Delete',
              message: 'Remove ${p.patientName}?',
              danger: true,
              action: () => api.delete(p.id),
            ),
          ),
        ],
        listActions: [
          ListAction(
            'Add patient',
            Icons.person_add_alt,
            (context) => showAppForm(
              context,
              title: 'New patient',
              fields: _fields(null, context.lookup),
              onSubmit: (values, _) async {
                if ('${values['date_of_birth'] ?? ''}'.isEmpty &&
                    '${values['age'] ?? ''}'.isEmpty) {
                  throw const ApiException(
                      'Give the date of birth or the age of the patient.');
                }
                return api.add(PatientCreateRequest.fromForm(values));
              },
            ),
          ),
        ],
      ),
    );
  }
}
