import 'package:flutter/material.dart';

import '../../models/payments/payment_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/payment_resources.dart';

class CustomerPaymentsScreen extends StatelessWidget {
  const CustomerPaymentsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ResourcePage<PaymentModel>(config: paymentConfig(context));
}
