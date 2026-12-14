import 'package:flutter/material.dart';

import '../../models/service_tracking/service_tracking_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/tracking_resources.dart';

class ServiceTrackingScreen extends StatelessWidget {
  const ServiceTrackingScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ResourcePage<ServiceTrackingModel>(config: trackingConfig(context));
}
