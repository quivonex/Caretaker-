import 'package:flutter/material.dart';

import '../../models/customer/address_model.dart';
import '../../models/request/customer_requests.dart';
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

class CustomerAddressesScreen extends StatelessWidget {
  const CustomerAddressesScreen({super.key});

  List<FormFieldSpec> _fields(AddressModel? a) => [
        FormFieldSpec('full_name', 'Full name',
            required: true, initial: a?.fullName),
        FormFieldSpec('phone', 'Phone',
            type: FieldType.phone,
            required: true,
            initial: a?.phone,
            validator: Validators.phone),
        FormFieldSpec('address_line_1', 'Address line 1',
            required: true, initial: a?.addressLine1),
        FormFieldSpec('address_line_2', 'Address line 2',
            initial: a?.addressLine2),
        FormFieldSpec('landmark', 'Landmark', initial: a?.landmark),
        FormFieldSpec('city', 'City', required: true, initial: a?.city),
        FormFieldSpec('state', 'State', required: true, initial: a?.state),
        FormFieldSpec('pincode', 'Pincode',
            required: true,
            initial: a?.pincode,
            validator: Validators.pincode),
        FormFieldSpec('address_type', 'Type',
            type: FieldType.dropdown,
            initial: a?.addressType ?? 'HOME',
            options: choiceOptions(Choices.addressType)),
        if (a == null)
          const FormFieldSpec('is_default', 'Default address',
              type: FieldType.toggle),
      ];

  @override
  Widget build(BuildContext context) {
    final api = context.services.customers;
    return ResourcePage<AddressModel>(
      config: ResourceConfig<AddressModel>(
        title: 'Addresses',
        icon: Icons.location_on_outlined,
        load: api.addresses,
        emptyMessage: 'Add your first address.',
        titleOf: (a) => '${a.fullName}${a.isDefault ? ' (default)' : ''}',
        subtitleOf: (a) => '${a.addressLine1}, ${a.city} ${a.pincode}',
        fields: [
          InfoField('Type', (a) => Fmt.label(a.addressType), column: true),
          InfoField('Phone', (a) => a.phone, column: true),
          InfoField('Address line 1', (a) => a.addressLine1),
          InfoField('Address line 2', (a) => a.addressLine2),
          InfoField('Landmark', (a) => a.landmark),
          InfoField('City', (a) => a.city, column: true),
          InfoField('State', (a) => a.state),
          InfoField('Pincode', (a) => a.pincode),
        ],
        actions: [
          ItemAction(
            label: 'Edit',
            icon: Icons.edit_outlined,
            run: (context, a) => showAppForm(
              context,
              title: 'Edit address',
              fields: _fields(a),
              onSubmit: (values, _) => api.updateAddress(
                  AddressUpdateRequest.fromForm(
                      <String, dynamic>{...values, 'address_id': a.id})),
            ),
          ),
          ItemAction(
            label: 'Set as default',
            icon: Icons.star_outline,
            visible: (a) => !a.isDefault,
            run: (context, a) =>
                runAction(context, () => api.setDefaultAddress(a.id)),
          ),
          ItemAction(
            label: 'Delete',
            icon: Icons.delete_outline,
            danger: true,
            run: (context, a) => confirmAndRun(context,
                title: 'Delete',
                message:
                    'Delete this address? An address used by a care request cannot be deleted.',
                danger: true,
                action: () => api.deleteAddress(a.id)),
          ),
        ],
        listActions: [
          ListAction(
            'Add address',
            Icons.add,
            (context) => showAppForm(
              context,
              title: 'New address',
              fields: _fields(null),
              onSubmit: (values, _) =>
                  api.addAddress(AddressCreateRequest.fromForm(values)),
            ),
          ),
        ],
      ),
    );
  }
}
