import 'package:flutter/material.dart';

import '../../models/payouts/payout_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/payout_resources.dart';

class AdminPayoutsScreen extends StatelessWidget {
  const AdminPayoutsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ResourcePage<PayoutModel>(config: payoutConfig(context));
}
