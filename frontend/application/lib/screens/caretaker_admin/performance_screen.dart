import 'package:flutter/material.dart';

import '../../models/performance/performance_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/performance_resources.dart';
import '../shared/simple_cards.dart';

/// Caretaker admin: performance reports of the team. "Generate" calculates
/// a report for a caretaker and a period.
class AdminPerformanceScreen extends StatelessWidget {
  const AdminPerformanceScreen({super.key});

  @override
  Widget build(BuildContext context) => ResourcePage<PerformanceModel>(
        config: performanceConfig(context),
        recordBuilder: SimpleCards.performance,
      );
}
