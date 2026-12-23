import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';

/// Rounded panel above the notifications: unread count, filters and actions.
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

  /// Selected type, or "ALL".
  final String type;
  final bool unreadOnly;
  final ValueChanged<String> onType;
  final ValueChanged<bool> onUnreadOnly;
  final VoidCallback onRefresh;
  final VoidCallback? onMarkAllRead;

  static const TextStyle _label = TextStyle(
      color: AppColors.text, fontSize: 15, fontWeight: FontWeight.w700);

  @override
  Widget build(BuildContext context) {
    final corners =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(17));
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F1F8),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFDFDAEB), width: 1.2),
        boxShadow: const [
          BoxShadow(
              color: Color(0x182BAE9F), blurRadius: 18, offset: Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Unread in your inbox: ${unreadCount ?? '...'}',
            style: const TextStyle(
                color: AppColors.text,
                fontSize: 17,
                fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 22),
          const Text(
            'NOTIFICATION TYPE',
            style: TextStyle(
                color: Color(0xFF635979),
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: const Color(0xFFDBD5E8), width: 1.2),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: type,
                isExpanded: true,
                borderRadius: BorderRadius.circular(20),
                dropdownColor: Colors.white,
                icon: const Icon(Icons.keyboard_arrow_down_rounded,
                    color: AppColors.primaryDark, size: 25),
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
                items: [
                  const DropdownMenuItem(
                      value: 'ALL', child: Text('All types')),
                  for (final entry in types.entries)
                    DropdownMenuItem(
                        value: entry.key, child: Text(entry.value)),
                ],
                onChanged: (value) {
                  if (value != null) onType(value);
                },
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(child: Text('Unread only', style: _label)),
              Switch(
                value: unreadOnly,
                onChanged: onUnreadOnly,
                activeThumbColor: Colors.white,
                activeTrackColor: AppColors.primary,
                inactiveThumbColor: Colors.white,
                inactiveTrackColor: const Color(0xFFD3CEDC),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryDark,
                    side:
                        const BorderSide(color: AppColors.primary, width: 1.3),
                    minimumSize: const Size(0, 52),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: corners,
                  ),
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh_rounded, size: 21),
                  label: const Text('Refresh', maxLines: 1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [
                      AppColors.primaryDark,
                      AppColors.primary,
                      Color(0xFFA996CA),
                    ]),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.transparent,
                      disabledForegroundColor: Colors.white70,
                      minimumSize: const Size(0, 52),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      shape: corners,
                    ),
                    onPressed: onMarkAllRead,
                    icon: const Icon(Icons.check_rounded, size: 21),
                    label: const Text('Mark all read',
                        textAlign: TextAlign.center, maxLines: 2),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One notification: type icon, title, date and quick actions.
class InboxCard extends StatelessWidget {
  const InboxCard({
    super.key,
    required this.title,
    required this.type,
    required this.date,
    required this.read,
    required this.onView,
    required this.onMarkRead,
  });

  final String title;
  final String type;
  final String date;
  final bool read;
  final VoidCallback onView;
  final VoidCallback onMarkRead;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onView,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor:
                        read ? const Color(0xFFEEEDF0) : AppColors.tonal,
                    child: Icon(Icons.notifications_rounded,
                        color: read ? AppColors.textMuted : AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: textTheme.titleMedium?.copyWith(
                                fontWeight:
                                    read ? FontWeight.w500 : FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(type, style: textTheme.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(read ? 'Read' : 'Unread',
                      style: textTheme.labelSmall?.copyWith(
                          color:
                              read ? AppColors.textMuted : AppColors.primary)),
                ],
              ),
              const SizedBox(height: 12),
              Text(date, style: textTheme.bodySmall),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: onView,
                    icon: const Icon(Icons.visibility_outlined),
                    label: const Text('View'),
                  ),
                  if (!read)
                    TextButton.icon(
                      onPressed: onMarkRead,
                      icon: const Icon(Icons.done_rounded),
                      label: const Text('Mark read'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
