import 'package:flutter/material.dart';

import '../../models/subscriptions/subscription_models.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/subscription_resources.dart';

/// All subscription plans (tap "Buy now" to pay with Razorpay) and the
/// plans the customer has taken.
class CustomerSubscriptionsScreen extends StatelessWidget {
  const CustomerSubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const Material(
            color: Colors.white,
            child: TabBar(
                tabs: [Tab(text: 'All plans'), Tab(text: 'My plans')]),
          ),
          Expanded(
            child: TabBarView(
              children: [
                ResourcePage<PlanModel>(config: planConfig(context)),
                ResourcePage<SubscriptionModel>(
                    config: subscriptionConfig(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
