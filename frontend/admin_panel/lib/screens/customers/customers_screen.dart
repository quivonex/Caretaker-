import 'package:flutter/material.dart';

import '../../models/customer/customer_summary.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/customer_resources.dart';

class CustomersScreen extends StatelessWidget {
  const CustomersScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ResourcePage<CustomerSummary>(config: customerSummaryConfig(context));
}
