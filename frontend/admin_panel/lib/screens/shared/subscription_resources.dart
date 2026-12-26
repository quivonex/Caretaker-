import 'package:flutter/material.dart';

import '../../models/request/subscription_requests.dart';
import '../../models/subscriptions/subscription_models.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/cards/list_block.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import 'context_ext.dart';
import 'options.dart';
import 'payment_resources.dart';
import 'prompts.dart';

/// `features` is free JSON in the backend.
String? featuresText(dynamic features) {
  if (features is List) {
    return features.isEmpty ? null : features.join(', ');
  }
  return features?.toString();
}

List<FormFieldSpec> _planFields(PlanModel? p) {
  final features = p?.features;
  return [
    FormFieldSpec('name', 'Name', required: true, initial: p?.name),
    FormFieldSpec('price', 'Price',
        type: FieldType.decimal, required: true, initial: p?.price),
    FormFieldSpec('description', 'Description',
        type: FieldType.multiline, initial: p?.description),
    FormFieldSpec('duration_type', 'Duration type',
        type: FieldType.dropdown,
        initial: p?.durationType ?? 'MONTHLY',
        options: choiceOptions(Choices.durationType)),
    FormFieldSpec('duration_days', 'Duration (days)',
        type: FieldType.integer, initial: p?.durationDays),
    FormFieldSpec('features', 'Features (one per line)',
        type: FieldType.tags,
        initial: features is List ? features : null),
    FormFieldSpec('is_active', 'Active',
        type: FieldType.toggle, initial: p?.isActive ?? true),
  ];
}

ResourceConfig<PlanModel> planConfig(BuildContext context) {
  final api = context.services.subscriptions;
  final isAdmin = context.isAdmin;
  final isCustomer = context.isCustomer;

  // Who bought each plan, filled when the list loads (admins only).
  final buyers = <int, List<SubscriptionModel>>{};
  Future<List<PlanModel>> loadPlans() async {
    final plans = await api.plans();
    if (!isAdmin) return plans;
    var all = const <SubscriptionModel>[];
    try {
      all = await api.all();
    } catch (_) {
      // Plans still show without the subscriber list.
    }
    buyers.clear();
    for (final s in all) {
      buyers.putIfAbsent(s.plan, () => []).add(s);
    }
    for (final list in buyers.values) {
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    return plans;
  }

  List<SubscriptionModel> buyersOf(PlanModel p) => buyers[p.id] ?? const [];

  return ResourceConfig<PlanModel>(
    title: 'Subscription Plans',
    icon: Icons.workspace_premium_outlined,
    load: loadPlans,
    emptyMessage: 'No subscription plans.',
    titleOf: (p) => p.name,
    subtitleOf: (p) =>
        '${Fmt.money(p.price)} - ${Fmt.label(p.durationType)}',
    fields: [
      InfoField('Price', (p) => Fmt.money(p.price), column: true),
      InfoField('Duration', (p) => Fmt.label(p.durationType), column: true),
      if (isAdmin) ...[
        InfoField('Subscribers', (p) {
          final list = buyersOf(p);
          final active = list.where((s) => s.status == 'ACTIVE').length;
          return '${list.length} ($active active)';
        }, column: true),
        InfoField('Created', (p) => Fmt.date(p.createdAt)),
      ],
      InfoField('Days', (p) => p.durationDays?.toString(), column: true),
      InfoField('Description', (p) => p.description),
      InfoField('Features', (p) => featuresText(p.features)),
    ],
    extra: !isAdmin
        ? null
        : (context, p) => ListBlock(
              title: 'Who took this plan',
              icon: Icons.people_outline,
              empty: 'No customer has taken this plan yet.',
              rows: [
                for (final sub in buyersOf(p))
                  ListBlockRow(
                    sub.customerEmail,
                    subtitle: 'Taken on ${Fmt.dateTime(sub.createdAt) ?? '-'}'
                        ' - ${Fmt.date(sub.startDate) ?? '-'} to '
                        '${Fmt.date(sub.endDate) ?? '-'}',
                    status: sub.status,
                    icon: Icons.person_outline,
                  ),
              ],
            ),
    actions: [
      if (isCustomer)
        ItemAction(
          label: 'Subscribe',
          icon: Icons.add_card,
          run: (context, p) => showAppForm(
            context,
            title: 'Subscribe to ${p.name}',
            submitLabel: 'Subscribe',
            fields: const [
              FormFieldSpec('auto_renew', 'Auto renew', type: FieldType.toggle),
              FormFieldSpec('notes', 'Notes',
                  type: FieldType.multiline,
                  helper:
                      'The subscription becomes active after your payment is verified.'),
            ],
            onSubmit: (values, _) => api.subscribe(SubscribeRequest.fromForm(
                <String, dynamic>{...values, 'plan': p.id})),
          ),
        ),
      if (isAdmin) ...[
        ItemAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          run: (context, p) => showAppForm(
            context,
            title: 'Edit plan',
            isEdit: true,
            lastUpdatedAt: p.updatedAt,
            fields: _planFields(p),
            onReload: () async {
              final plans = await api.plans();
              return plans.firstWhere((item) => item.id == p.id).toJson();
            },
            onSubmit: (values, _) => api.updatePlan(PlanUpdateRequest.fromForm(
                <String, dynamic>{...values, 'plan_id': p.id})),
          ),
        ),
        ItemAction(
          label: 'Deactivate',
          icon: Icons.delete_outline,
          danger: true,
          run: (context, p) => confirmAndRun(context,
              title: 'Deactivate',
              message: 'Deactivate ${p.name}? It will leave this list.',
              danger: true,
              action: () => api.deletePlan(p.id)),
        ),
      ],
    ],
    listActions: [
      if (isAdmin)
        ListAction(
          'Add plan',
          Icons.add,
          (context) => showAppForm(
            context,
            title: 'New plan',
            fields: _planFields(null),
            onSubmit: (values, _) =>
                api.createPlan(PlanCreateRequest.fromForm(values)),
          ),
        ),
    ],
  );
}

ResourceConfig<SubscriptionModel> subscriptionConfig(BuildContext context) {
  final api = context.services.subscriptions;
  final isAdmin = context.isAdmin;
  return ResourceConfig<SubscriptionModel>(
    title: isAdmin ? 'Customer Subscriptions' : 'My Subscriptions',
    icon: Icons.card_membership_outlined,
    load: isAdmin ? api.all : api.mine,
    emptyMessage: 'No subscriptions yet.',
    titleOf: (s) => s.planName,
    subtitleOf: (s) => isAdmin
        ? s.customerEmail
        : '${Fmt.money(s.planPrice)} - until ${Fmt.date(s.endDate) ?? '-'}',
    statusOf: (s) => s.status,
    fields: [
      InfoField('Customer', (s) => s.customerEmail, column: isAdmin),
      InfoField('Taken on', (s) => Fmt.dateTime(s.createdAt), column: isAdmin),
      InfoField('Price', (s) => Fmt.money(s.planPrice), column: true),
      InfoField('Start', (s) => Fmt.date(s.startDate), column: true),
      InfoField('End', (s) => Fmt.date(s.endDate), column: true),
      InfoField('Auto renew', (s) => Fmt.yesNo(s.autoRenew)),
      InfoField('Payment reference', (s) => s.paymentReference),
      InfoField('Notes', (s) => s.notes),
    ],
    actions: [
      if (!isAdmin)
        ItemAction(
          label: 'Pay',
          icon: Icons.payments_outlined,
          visible: (s) => s.status == 'PENDING',
          run: (context, s) =>
              createPaymentForm(context, subscriptionId: s.id),
        ),
      ItemAction(
        label: 'Cancel subscription',
        icon: Icons.cancel_outlined,
        danger: true,
        visible: (s) => s.status == 'PENDING' || s.status == 'ACTIVE',
        run: (context, s) => confirmAndRun(context,
            title: 'Cancel subscription',
            message: 'Cancel ${s.planName}?',
            danger: true,
            action: () => api.cancel(s.id)),
      ),
    ],
    filters: [
      if (isAdmin)
        choiceFilter('Status', Choices.subscriptionStatus, api.byStatus),
    ],
  );
}
