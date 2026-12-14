import 'package:flutter/material.dart';

import '../../models/care_requests/care_request_model.dart';
import '../../models/customer/customer_summary.dart';
import '../../models/invoices/invoice_model.dart';
import '../../models/payments/payment_model.dart';
import '../../models/subscriptions/subscription_models.dart';
import '../../services/app_services.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_page.dart';
import 'care_request_resources.dart';
import 'context_ext.dart';
import 'invoice_resources.dart';
import 'notification_resources.dart';

Future<List<CustomerSummary>> _loadCustomers(AppServices services) async {
  final results = await Future.wait<dynamic>([
    services.careRequests.all(),
    services.subscriptions.all(),
    services.payments.all(),
  ]);
  final map = <int, CustomerSummary>{};
  CustomerSummary entry(int id, String email) =>
      map.putIfAbsent(id, () => CustomerSummary(userId: id, email: email));
  for (final r in results[0] as List<CareRequestModel>) {
    entry(r.customer, r.customerEmail).careRequests++;
  }
  for (final s in results[1] as List<SubscriptionModel>) {
    entry(s.customer, s.customerEmail).subscriptions++;
  }
  for (final p in results[2] as List<PaymentModel>) {
    entry(p.customer, p.customerEmail).payments++;
  }
  return map.values.toList()..sort((a, b) => a.email.compareTo(b.email));
}

/// Read only view of customers for administrators.
ResourceConfig<CustomerSummary> customerSummaryConfig(BuildContext context) {
  final services = context.services;
  Future<bool> open(BuildContext context, WidgetBuilder builder) async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: builder));
    return false;
  }

  return ResourceConfig<CustomerSummary>(
    title: 'Customers',
    icon: Icons.people_outline,
    load: () => _loadCustomers(services),
    emptyMessage: 'No customer activity yet.',
    notice:
        'View only. The backend has no customer list, so this shows customers who have care requests, subscriptions or payments.',
    titleOf: (c) => c.email,
    subtitleOf: (c) =>
        '${c.careRequests} requests - ${c.subscriptions} subscriptions',
    fields: [
      InfoField('Care requests', (c) => '${c.careRequests}', column: true),
      InfoField('Subscriptions', (c) => '${c.subscriptions}', column: true),
      InfoField('Payments', (c) => '${c.payments}', column: true),
    ],
    actions: [
      ItemAction(
        label: 'Care requests',
        icon: Icons.assignment_outlined,
        run: (context, c) => open(context, (inner) {
          final base = careRequestConfig(inner);
          return ResourceScreen<CareRequestModel>(
            config: ResourceConfig<CareRequestModel>(
              title: 'Requests of ${c.email}',
              icon: base.icon,
              load: () async => (await services.careRequests.all())
                  .where((r) => r.customer == c.id)
                  .toList(),
              titleOf: base.titleOf,
              subtitleOf: base.subtitleOf,
              statusOf: base.statusOf,
              fields: base.fields,
              actions: base.actions,
              extra: base.extra,
            ),
          );
        }),
      ),
      ItemAction(
        label: 'Invoices',
        icon: Icons.receipt_long_outlined,
        run: (context, c) => open(context, (inner) {
          final base = invoiceConfig(inner);
          return ResourceScreen<InvoiceModel>(
            config: ResourceConfig<InvoiceModel>(
              title: 'Invoices of ${c.email}',
              icon: base.icon,
              load: () => services.invoices.byCustomer(c.id),
              titleOf: base.titleOf,
              subtitleOf: base.subtitleOf,
              statusOf: base.statusOf,
              fields: base.fields,
              actions: base.actions,
            ),
          );
        }),
      ),
      ItemAction(
        label: 'Send notification',
        icon: Icons.send_outlined,
        run: (context, c) => sendNotificationForm(context, recipientId: c.id),
      ),
    ],
  );
}
