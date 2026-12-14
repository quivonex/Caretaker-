import 'package:flutter/material.dart';

import '../../models/notifications/notification_model.dart';
import '../../models/request/notification_requests.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import 'context_ext.dart';
import 'options.dart';
import 'prompts.dart';
import 'rating_resources.dart';

/// Administrators send a notification to one user.
Future<bool> sendNotificationForm(BuildContext context, {int? recipientId}) {
  final services = context.services;
  return showAppForm(
    context,
    title: 'Send notification',
    submitLabel: 'Send',
    fields: [
      FormFieldSpec('recipient_id', 'Recipient user ID',
          type: FieldType.integer, required: true, initial: recipientId),
      const FormFieldSpec('title', 'Title', required: true),
      const FormFieldSpec('message', 'Message',
          type: FieldType.multiline, required: true),
      FormFieldSpec('notification_type', 'Type',
          type: FieldType.dropdown,
          initial: 'GENERAL',
          options: choiceOptions(Choices.notificationType)),
      const FormFieldSpec('reference_id', 'Reference ID',
          type: FieldType.integer),
    ],
    onSubmit: (values, _) => services.notifications
        .sendTo(NotificationSendRequest.fromForm(values)),
  );
}

ResourceConfig<NotificationModel> notificationConfig(BuildContext context) {
  final api = context.services.notifications;
  final isAdmin = context.isAdmin;
  final isCustomer = context.isCustomer;
  return ResourceConfig<NotificationModel>(
    title: 'Notifications',
    icon: Icons.notifications_outlined,
    load: api.mine,
    emptyMessage: 'You have no notifications.',
    titleOf: (n) => n.title,
    subtitleOf: (n) => n.message,
    statusOf: (n) => n.isRead ? 'READ' : 'UNREAD',
    onOpen: (n) async {
      if (n.isRead) return false;
      await api.markRead(n.id);
      return true;
    },
    fields: [
      InfoField('Message', (n) => n.message, column: true),
      InfoField('Type', (n) => Fmt.label(n.notificationType), column: true),
      InfoField('From', (n) => n.sentByEmail),
      InfoField('Received', (n) => Fmt.dateTime(n.createdAt), column: true),
    ],
    actions: [
      if (isCustomer)
        ItemAction(
          label: 'Rate this service',
          icon: Icons.star_outline,
          visible: (n) =>
              n.notificationType == 'RATING' && n.referenceId != null,
          run: (context, n) =>
              createRatingForm(context, assignmentId: n.referenceId),
        ),
      ItemAction(
        label: 'Delete',
        icon: Icons.delete_outline,
        danger: true,
        run: (context, n) => confirmAndRun(context,
            title: 'Delete',
            message: 'Delete this notification?',
            danger: true,
            action: () => api.delete(n.id)),
      ),
    ],
    listActions: [
      if (isAdmin)
        ListAction('Send', Icons.send_outlined, sendNotificationForm),
      ListAction('Mark all read', Icons.done_all,
          (context) => runAction(context, api.markAllRead)),
      ListAction(
        'Delete all',
        Icons.delete_sweep_outlined,
        (context) => confirmAndRun(context,
            title: 'Delete all',
            message: 'Delete all of your notifications?',
            danger: true,
            action: api.deleteAll),
      ),
    ],
    filters: [
      ListFilter.fixed('Unread', api.unread),
      choiceFilter('Type', Choices.notificationType, api.byType),
    ],
  );
}
