import 'package:flutter/material.dart';

import 'routes/app_routes.dart';
import 'widgets/common/role_app.dart';

/// Mobile app for customers, caretakers and caretaker admins.
class CaretakerApp extends StatelessWidget {
  const CaretakerApp({super.key});

  @override
  Widget build(BuildContext context) => RoleApp(
        title: 'Caretaker ERP',
        navigation: AppRoutes.byRole,
        allowRegistration: true,
      );
}
