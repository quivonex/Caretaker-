import 'package:flutter/material.dart';

import '../../models/care_requests/care_request_model.dart';
import '../../models/customer/customer_summary.dart';
import '../../models/invoices/invoice_model.dart';
import '../../utils/helpers.dart';
import '../../widgets/cards/customer_detail_sections.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_page.dart';
import 'care_request_resources.dart';
import 'context_ext.dart';
import 'invoice_resources.dart';
import 'notification_resources.dart';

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
    load: () => services.customers.adminList(),
    emptyMessage: 'No customers registered yet.',
    notice: 'Every registered customer. Open one to see contact details, '
        'addresses, patients, requests, payments and complaints.',
    titleOf: (c) => c.displayName,
    subtitleOf: (c) => [c.email, if (c.phone.isNotEmpty) c.phone, if (c.city != null) c.city!]
        .join(' - '),
    statusOf: (c) => c.isActive ? 'ACTIVE' : 'INACTIVE',
    fields: [
      InfoField('Name', (c) => c.fullName.isEmpty ? null : c.fullName),
      InfoField('Email', (c) => c.email, column: true),
      InfoField('Phone', (c) => c.phone.isEmpty ? null : c.phone, column: true),
      InfoField('City', (c) => c.city, column: true),
      InfoField('Address', (c) => c.address),
      InfoField('Email verified', (c) => Fmt.yesNo(c.isVerified)),
      InfoField('Joined', (c) => Fmt.date(c.dateJoined), column: true),
      InfoField('Last login', (c) => Fmt.dateTime(c.lastLogin)),
      InfoField('Patients', (c) => '${c.patients}'),
      InfoField('Care requests', (c) => '${c.careRequests}', column: true),
      InfoField('Instrument requests', (c) => '${c.equipmentRequests}'),
      InfoField('Payments', (c) => '${c.payments}'),
      InfoField('Total paid', (c) => Fmt.money(c.totalPaid), column: true),
      InfoField('Complaints', (c) => '${c.complaints}'),
      InfoField('Plans', (c) => '${c.subscriptions}'),
    ],
    extra: (context, c) => CustomerDetailSections(
        load: () => services.customers.adminDetail(c.id)),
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
