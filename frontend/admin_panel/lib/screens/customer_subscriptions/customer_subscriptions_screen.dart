import 'package:flutter/material.dart';

import '../../models/subscriptions/subscription_models.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/subscription_resources.dart';

class CustomerSubscriptionsScreen extends StatelessWidget {
  const CustomerSubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ResourcePage<SubscriptionModel>(config: subscriptionConfig(context));
}
