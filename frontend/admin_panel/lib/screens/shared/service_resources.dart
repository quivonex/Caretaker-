import 'package:flutter/material.dart';

import '../../models/request/service_requests.dart';
import '../../models/services/service_model.dart';
import '../../utils/helpers.dart';
import '../../utils/json.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import 'care_request_resources.dart';
import 'context_ext.dart';
import 'options.dart';
import 'prompts.dart';

List<FormFieldSpec> _serviceFields(Lookup lookup, CareServiceModel? s) => [
      FormFieldSpec('category', 'Category',
          type: FieldType.dropdown,
          required: true,
          initial: s?.category,
          loadOptions: lookup.categories),
      FormFieldSpec('name', 'Name', required: true, initial: s?.name),
      FormFieldSpec('description', 'Description',
          type: FieldType.multiline, required: true, initial: s?.description),
      FormFieldSpec('price', 'Price',
          type: FieldType.decimal, required: true, initial: s?.price),
      FormFieldSpec('duration_minutes', 'Duration (minutes)',
          type: FieldType.integer,
          required: true,
          initial: s?.durationMinutes),
      FormFieldSpec('requirements', 'Requirements',
          type: FieldType.multiline, initial: s?.requirements),
    ];

ResourceConfig<CareServiceModel> careServiceConfig(BuildContext context) {
  final api = context.services.catalog;
  final lookup = context.lookup;
  final isSuper = context.isSuperAdmin;
  final isCustomer = context.isCustomer;
  return ResourceConfig<CareServiceModel>(
    title: 'Services',
    icon: Icons.volunteer_activism_outlined,
    load: api.services,
    emptyMessage: 'No services available.',
    titleOf: (s) => s.name,
    subtitleOf: (s) =>
        '${s.categoryName} - ${Fmt.money(s.price)} - ${s.durationMinutes} min',
    fields: [
      InfoField('Category', (s) => s.categoryName, column: true),
      InfoField('Price', (s) => Fmt.money(s.price), column: true),
      InfoField('Duration (min)', (s) => '${s.durationMinutes}', column: true),
      InfoField('Description', (s) => s.description),
      InfoField('Requirements', (s) => s.requirements),
    ],
    actions: [
      if (isCustomer)
        ItemAction(
          label: 'Request this service',
          icon: Icons.add_task,
          run: (context, s) => careRequestForm(context, serviceId: s.id),
        ),
      if (isSuper) ...[
        ItemAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          run: (context, s) => showAppForm(
            context,
            title: 'Edit service',
            isEdit: true,
            lastUpdatedAt: s.updatedAt,
            fields: _serviceFields(lookup, s),
            onReload: () async => (await api.detail(s.id)).toJson(),
            onSubmit: (values, _) => api.update(ServiceUpdateRequest.fromForm(
                <String, dynamic>{...values, 'service_id': s.id})),
          ),
        ),
        ItemAction(
          label: 'Deactivate',
          icon: Icons.delete_outline,
          danger: true,
          run: (context, s) => confirmAndRun(context,
              title: 'Deactivate',
              message:
                  'Deactivate ${s.name}? The server cannot list or reactivate it afterwards.',
              danger: true,
              action: () => api.delete(s.id)),
        ),
      ],
    ],
    listActions: [
      if (isSuper)
        ListAction(
          'Add service',
          Icons.add,
          (context) => showAppForm(
            context,
            title: 'New service',
            fields: _serviceFields(lookup, null),
            onSubmit: (values, _) =>
                api.create(ServiceCreateRequest.fromForm(values)),
          ),
        ),
    ],
    filters: [
      valueFilter(
        'Category',
        FormFieldSpec('category', 'Category',
            type: FieldType.dropdown,
            required: true,
            loadOptions: lookup.categories),
        (value) => api.byCategory(asInt(value)),
      ),
    ],
  );
}

ResourceConfig<ServiceCategoryModel> categoryConfig(BuildContext context) {
  final api = context.services.catalog;
  final isSuper = context.isSuperAdmin;
  return ResourceConfig<ServiceCategoryModel>(
    title: 'Service Categories',
    icon: Icons.category_outlined,
    load: api.categories,
    emptyMessage: 'No categories.',
    notice: 'The backend supports creating and listing categories only.',
    titleOf: (c) => c.name,
    subtitleOf: (c) => Fmt.text(c.description),
    fields: [
      InfoField('Description', (c) => c.description, column: true),
      InfoField('Created', (c) => Fmt.dateTime(c.createdAt), column: true),
    ],
    listActions: [
      if (isSuper)
        ListAction(
          'Add category',
          Icons.add,
          (context) => showAppForm(
            context,
            title: 'New category',
            fields: const [
              FormFieldSpec('name', 'Name', required: true),
              FormFieldSpec('description', 'Description',
                  type: FieldType.multiline),
            ],
            onSubmit: (values, _) =>
                api.createCategory(CategoryCreateRequest.fromForm(values)),
          ),
        ),
    ],
  );
}
