import 'package:flutter/material.dart';

import '../../models/performance/performance_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/performance_resources.dart';

class PerformanceScreen extends StatelessWidget {
  const PerformanceScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ResourcePage<PerformanceModel>(config: performanceConfig(context));
}
