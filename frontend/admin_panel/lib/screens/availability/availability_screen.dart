import 'package:flutter/material.dart';

import '../../models/availability/availability_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/availability_resources.dart';

class AvailabilityScreen extends StatelessWidget {
  const AvailabilityScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ResourcePage<AvailabilityModel>(config: availabilityConfig(context));
}
