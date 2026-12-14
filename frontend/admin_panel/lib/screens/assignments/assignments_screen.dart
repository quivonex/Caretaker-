import 'package:flutter/material.dart';

import '../../models/assignments/assignment_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/assignment_resources.dart';

class AssignmentsScreen extends StatelessWidget {
  const AssignmentsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ResourcePage<AssignmentModel>(config: assignmentConfig(context));
}
