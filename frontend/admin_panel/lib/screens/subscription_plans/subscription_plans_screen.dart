import 'package:flutter/material.dart';

import '../../models/subscriptions/subscription_models.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/subscription_resources.dart';

class SubscriptionPlansScreen extends StatelessWidget {
  const SubscriptionPlansScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ResourcePage<PlanModel>(config: planConfig(context));
}
