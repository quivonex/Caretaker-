import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../models/request/subscription_requests.dart';
import '../../models/subscriptions/subscription_models.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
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

bool _buyingPlan = false;

/// Customer taps "Buy now" on a plan: a pending subscription is created
/// (or reused) and Razorpay Checkout opens (UPI QR / app, card, net
/// banking). The plan becomes ACTIVE once Razorpay confirms the payment,
/// and the payment shows up in the admin panel with its invoice.
Future<bool> buyPlan(BuildContext context, PlanModel plan) async {
  if (_buyingPlan) return false;
  _buyingPlan = true;
  try {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(trArgs('Buy {0}?', [plan.name])),
        content: Text('${Fmt.money(plan.price) ?? ''} for '
            '${plan.durationDays ?? '-'} days. You will pay securely with Razorpay.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Pay now')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return false;

    final api = context.services.subscriptions;
    int? subscriptionId;
    final created = await runAction(context, () async {
      subscriptionId = (await api.buy(plan.id)).id;
      return 'Opening payment...';
    });
    if (!created || subscriptionId == null || !context.mounted) return false;
    return await payOnline(context, subscriptionId: subscriptionId);
  } finally {
    _buyingPlan = false;
  }
}

ResourceConfig<PlanModel> planConfig(BuildContext context) {
  final api = context.services.subscriptions;
  final isAdmin = context.isAdmin;
  final isCustomer = context.isCustomer;
  return ResourceConfig<PlanModel>(
    title: 'Subscription Plans',
    icon: Icons.workspace_premium_outlined,
    load: api.plans,
    emptyMessage: 'No subscription plans.',
    titleOf: (p) => p.name,
    subtitleOf: (p) =>
        '${Fmt.money(p.price)} - ${Fmt.label(p.durationType)}',
    fields: [
      InfoField('Price', (p) => Fmt.money(p.price), column: true),
      InfoField('Duration', (p) => Fmt.label(p.durationType), column: true),
      InfoField('Days', (p) => p.durationDays?.toString(), column: true),
      InfoField('Description', (p) => p.description),
      InfoField('Features', (p) => featuresText(p.features)),
    ],
    actions: [
      if (isCustomer)
        ItemAction(
          label: 'Buy now',
          icon: Icons.play_circle_outline,
          run: (context, p) => buyPlan(context, p),
        ),
      if (isAdmin) ...[
        ItemAction(
          label: 'Edit',
          icon: Icons.edit_outlined,
          run: (context, p) => showAppForm(
            context,
            title: 'Edit plan',
            fields: _planFields(p),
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
