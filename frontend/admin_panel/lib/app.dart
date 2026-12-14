import 'package:flutter/material.dart';

import 'routes/app_routes.dart';
import 'widgets/common/role_app.dart';

/// Web admin panel for the super admin.
class SuperAdminApp extends StatelessWidget {
  const SuperAdminApp({super.key});

  @override
  Widget build(BuildContext context) => RoleApp(
        title: 'CareTaker - Super Admin',
        navigation: AppRoutes.byRole,
      );
}
