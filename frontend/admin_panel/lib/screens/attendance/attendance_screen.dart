import 'package:flutter/material.dart';

import '../../models/attendance/attendance_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/attendance_resources.dart';

class AttendanceScreen extends StatelessWidget {
  const AttendanceScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ResourcePage<AttendanceModel>(config: attendanceConfig(context));
}
