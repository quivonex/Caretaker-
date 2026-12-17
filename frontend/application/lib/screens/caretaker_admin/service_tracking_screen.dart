import 'package:flutter/material.dart';

import '../../models/service_tracking/service_tracking_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/simple_cards.dart';
import '../shared/tracking_resources.dart';

/// Caretaker admin: service visits of the team (start, end, duration).
class AdminServiceTrackingScreen extends StatelessWidget {
  const AdminServiceTrackingScreen({super.key});

  @override
  Widget build(BuildContext context) => ResourcePage<ServiceTrackingModel>(
        config: trackingConfig(context),
        recordBuilder: SimpleCards.tracking,
      );
}
