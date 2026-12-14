import 'package:flutter/material.dart';

import '../../models/notifications/notification_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/notification_resources.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ResourcePage<NotificationModel>(config: notificationConfig(context));
}
