import 'package:flutter/material.dart';

import '../../models/complaints/complaint_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/complaint_resources.dart';

class CustomerComplaintsScreen extends StatelessWidget {
  const CustomerComplaintsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ResourcePage<ComplaintModel>(config: complaintConfig(context));
}
