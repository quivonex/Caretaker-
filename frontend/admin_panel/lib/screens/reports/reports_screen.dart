import 'package:flutter/material.dart';

import '../../models/reports/report_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/report_resources.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ResourcePage<ReportModel>(config: reportConfig(context));
}
