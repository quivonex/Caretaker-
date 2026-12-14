import 'package:flutter/material.dart';

import '../../models/services/service_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/service_resources.dart';

class ServiceCategoriesScreen extends StatelessWidget {
  const ServiceCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ResourcePage<ServiceCategoryModel>(config: categoryConfig(context));
}
