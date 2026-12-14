import 'package:flutter/material.dart';

import '../common/design_variant.dart';
import 'inbox_widgets_admin.dart' as admin;
import 'inbox_widgets_caretaker.dart' as caretaker;

// Pieces that only the admin design has.
export 'inbox_widgets_admin.dart'
    show InboxUnreadChanged, InboxCountBadge, InboxEmptyCard, InboxDateHeader;

/// Notification inbox header; see [useCaretakerDesign] for which design is shown.
class InboxHero extends StatelessWidget {
  const InboxHero({
    super.key,
    required this.unreadCount,
    required this.types,
    required this.type,
    required this.unreadOnly,
    required this.onType,
    required this.onUnreadOnly,
    required this.onRefresh,
    required this.onMarkAllRead,
  });

  final int? unreadCount;
  final Map<String, String> types;
  final String type;
  final bool unreadOnly;
  final ValueChanged<String> onType;
  final ValueChanged<bool> onUnreadOnly;
  final VoidCallback onRefresh;
  final VoidCallback? onMarkAllRead;

  @override
  Widget build(BuildContext context) => useCaretakerDesign(context)
      ? caretaker.InboxHero(
          unreadCount: unreadCount,
          types: types,
          type: type,
          unreadOnly: unreadOnly,
          onType: onType,
          onUnreadOnly: onUnreadOnly,
          onRefresh: onRefresh,
          onMarkAllRead: onMarkAllRead,
        )
      : admin.InboxHero(
          unreadCount: unreadCount,
          types: types,
          type: type,
          unreadOnly: unreadOnly,
          onType: onType,
          onUnreadOnly: onUnreadOnly,
          onRefresh: onRefresh,
          onMarkAllRead: onMarkAllRead,
        );
}

/// One notification; see [useCaretakerDesign] for which design is shown.
class InboxCard extends StatelessWidget {
  const InboxCard({
    super.key,
    required this.title,
    required this.type,
    required this.date,
    required this.read,
    required this.onView,
    required this.onMarkRead,
    this.message,
  });

  final String title;
  final String type;
  final String date;
  final bool read;
  final VoidCallback onView;
  final VoidCallback onMarkRead;

  /// Admin design only.
  final String? message;

  @override
  Widget build(BuildContext context) => useCaretakerDesign(context)
      ? caretaker.InboxCard(
          title: title,
          type: type,
          date: date,
          read: read,
          onView: onView,
          onMarkRead: onMarkRead,
        )
      : admin.InboxCard(
          title: title,
          type: type,
          date: date,
          read: read,
          onView: onView,
          onMarkRead: onMarkRead,
          message: message,
        );
}
