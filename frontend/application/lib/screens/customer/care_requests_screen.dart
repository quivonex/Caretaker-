import 'package:flutter/material.dart';

import '../../models/care_requests/care_request_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/care_request_resources.dart';

class CustomerCareRequestsScreen extends StatelessWidget {
  const CustomerCareRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ResourcePage<CareRequestModel>(config: careRequestConfig(context));
}
