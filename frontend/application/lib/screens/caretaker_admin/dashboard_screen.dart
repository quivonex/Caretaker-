import 'package:flutter/material.dart';

import '../../widgets/cards/dashboard_view.dart';
import '../shared/admin_dashboard.dart';
import '../shared/context_ext.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final services = context.services;

    return DashboardView(
      chip: 'Admin panel',
      title: 'Manage care with ease',
      banner: 'Manage Care\nWith Ease',
      load: () => loadAdminStatistics(services),
    );
  }
}