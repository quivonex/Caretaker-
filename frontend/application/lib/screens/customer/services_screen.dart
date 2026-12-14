import 'package:flutter/material.dart';

import '../../models/services/service_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/service_resources.dart';

class CustomerServicesScreen extends StatelessWidget {
  const CustomerServicesScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ResourcePage<CareServiceModel>(config: careServiceConfig(context));
}
