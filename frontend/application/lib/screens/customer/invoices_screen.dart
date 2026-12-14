import 'package:flutter/material.dart';

import '../../models/invoices/invoice_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/invoice_resources.dart';

class CustomerInvoicesScreen extends StatelessWidget {
  const CustomerInvoicesScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ResourcePage<InvoiceModel>(config: invoiceConfig(context));
}
