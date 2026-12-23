import 'package:flutter/material.dart';

import '../../l10n/tr_text.dart';
import '../../models/subscriptions/subscription_models.dart';
import '../../utils/app_colors.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/subscription_resources.dart';

/// Caretaker admin: subscription plans and the customers who bought them.
class AdminSubscriptionsScreen extends StatelessWidget {
  const AdminSubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Material(
            color: AppColors.surface,
            child: TabBar(tabs: [
              Tab(text: tr('Customer subscriptions')),
              Tab(text: tr('Plans')),
            ]),
          ),
          Expanded(
            child: TabBarView(children: [
              ResourcePage<SubscriptionModel>(
                  config: subscriptionConfig(context)),
              ResourcePage<PlanModel>(config: planConfig(context)),
            ]),
          ),
        ],
      ),
    );
  }
}
