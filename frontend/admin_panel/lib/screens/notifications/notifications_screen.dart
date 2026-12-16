import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/notifications/notification_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/app_bars/page_header.dart';
import '../../widgets/cards/admin_card.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_detail.dart';
import '../shared/notification_resources.dart';

/// Notifications for every role: an unread summary with the main actions,
/// filter pills (All, Unread, each type) and a list grouped by day.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const _all = 'ALL';
  static const _unread = 'UNREAD';

  late final ResourceConfig<NotificationModel> _config =
      notificationConfig(context);

  String _filter = _all;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  List<NotificationModel> _items = const [];
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  bool _isRead(NotificationModel n) => n.isRead;

  ListAction? _action(String label) {
    for (final a in _config.listActions) {
      if (a.label == label) return a;
    }
    return null;
  }

  int get _unreadCount => _items.where((n) => !_isRead(n)).length;

  Future<void> _reload() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _config.load();
      if (!mounted || request != _request) return;
      setState(() {
        _items = [...items]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        _loading = false;
      });
    } catch (e) {
      if (!mounted || request != _request) return;
      setState(() {
        _loading = false;
        _error =
            e is ApiException ? e.message : 'Unable to load notifications.';
      });
    }
  }

  Future<void> _run(Future<bool> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (await action() && mounted) await _reload();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e is ApiException ? e.message : 'Action failed.'),
        ));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open(NotificationModel item) => _run(() async {
        var changed = false;
        try {
          changed = await _config.onOpen?.call(item) ?? false;
        } catch (_) {
          // The details still open if marking as read fails.
        }
        if (!mounted) return changed;
        final acted =
            await showResourceDetail<NotificationModel>(context, _config, item);
        return changed || acted;
      });

  List<NotificationModel> get _visible => _items.where((n) {
        if (_filter == _all) return true;
        if (_filter == _unread) return !_isRead(n);
        return n.notificationType == _filter;
      }).toList();

  static IconData _iconFor(String? type) => switch (type) {
        'CARE_REQUEST' => Icons.assignment_outlined,
        'ASSIGNMENT' => Icons.badge_outlined,
        'ATTENDANCE' => Icons.event_available_outlined,
        'PAYMENT' => Icons.payments_outlined,
        'SUBSCRIPTION' => Icons.workspace_premium_outlined,
        'COMPLAINT' => Icons.report_problem_outlined,
        'RATING' => Icons.star_outline_rounded,
        'SYSTEM' => Icons.settings_outlined,
        _ => Icons.notifications_none_rounded,
      };

  static String _dayLabel(DateTime? d) {
    if (d == null) return 'Earlier';
    final today = DateUtils.dateOnly(DateTime.now());
    final day = DateUtils.dateOnly(d);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return Fmt.date(Fmt.apiDate(day)) ?? 'Earlier';
  }

  static String _timeLabel(DateTime? d) {
    if (d == null) return '';
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} h ago';
    return '${Fmt.two(d.hour)}:${Fmt.two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final visible = _visible;
    final groups = <String, List<NotificationModel>>{};
    for (final n in visible) {
      final d = DateTime.tryParse(n.createdAt)?.toLocal();
      groups.putIfAbsent(_dayLabel(d), () => []).add(n);
    }
    final types = <String>{
      for (final n in _items)
        if (n.notificationType != null) n.notificationType!,
    }.toList()
      ..sort();

    final markAll = _action('Mark all read');
    final page = pagePadding(context);
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(
          vertical: page.top,
          horizontal: MediaQuery.sizeOf(context).width > 980
              ? (MediaQuery.sizeOf(context).width - 980) / 2 + page.left
              : page.left,
        ),
        children: [
          _Summary(
            unread: _loading ? null : _unreadCount,
            total: _items.length,
            busy: _busy,
            onMarkAll: markAll == null || _unreadCount == 0
                ? null
                : () => _run(() => markAll.run(context)),
            actions: [
              for (final a in _config.listActions)
                if (a != markAll) a,
            ],
            onAction: (a) => _run(() => a.run(context)),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _Pill('All', _filter == _all, () => setState(() => _filter = _all),
                    count: _items.length),
                _Pill('Unread', _filter == _unread,
                    () => setState(() => _filter = _unread),
                    count: _unreadCount),
                for (final type in types)
                  _Pill(Fmt.label(type), _filter == type,
                      () => setState(() => _filter = type)),
              ],
            ),
          ),
          const SizedBox(height: 6),
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(top: 60),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            _Empty(
              icon: Icons.wifi_off_rounded,
              title: 'Could not load notifications',
              message: _error!,
              action: TextButton(onPressed: _reload, child: const Text('Try again')),
            )
          else if (visible.isEmpty)
            _Empty(
              icon: Icons.notifications_off_outlined,
              title: _filter == _unread
                  ? "You're all caught up"
                  : 'No notifications yet',
              message: 'New updates about care requests, payments and teams\n'
                  'will show up here.',
            )
          else
            for (final entry in groups.entries) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
                child: Text(entry.key, style: t.titleSmall),
              ),
              AdminCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < entry.value.length; i++) ...[
                      if (i > 0) const Divider(height: 1, indent: 70),
                      _Row(
                        n: entry.value[i],
                        read: _isRead(entry.value[i]),
                        icon: _iconFor(entry.value[i].notificationType),
                        time: _timeLabel(DateTime.tryParse(
                                entry.value[i].createdAt)
                            ?.toLocal()),
                        onTap: () => _open(entry.value[i]),
                      ),
                    ],
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }
}

/// Unread count with "Mark all read" and the list actions (Send, Delete all).
class _Summary extends StatelessWidget {
  const _Summary({
    required this.unread,
    required this.total,
    required this.busy,
    required this.onMarkAll,
    required this.actions,
    required this.onAction,
  });

  final int? unread;
  final int total;
  final bool busy;
  final VoidCallback? onMarkAll;
  final List<ListAction> actions;
  final ValueChanged<ListAction> onAction;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final n = unread;
    return AdminCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  const AdminIconTile(Icons.notifications_none_rounded, size: 48),
                  if ((n ?? 0) > 0)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: Text('$n',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700)),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        n == null
                            ? 'Loading...'
                            : n == 0
                                ? 'All caught up'
                                : '$n unread',
                        style: t.titleLarge),
                    Text('$total notification${total == 1 ? '' : 's'} in total',
                        style: t.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                onPressed: busy ? null : onMarkAll,
                icon: const Icon(Icons.done_all_rounded, size: 18),
                label: const Text('Mark all read'),
              ),
              for (final a in actions)
                a.label == 'Delete all'
                    ? TextButton.icon(
                        style: TextButton.styleFrom(
                            foregroundColor: AppColors.danger,
                            minimumSize: const Size(0, 40)),
                        onPressed: busy || total == 0 ? null : () => onAction(a),
                        icon: Icon(a.icon, size: 18),
                        label: Text(a.label),
                      )
                    : FilledButton.icon(
                        style:
                            FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                        onPressed: busy ? null : () => onAction(a),
                        icon: Icon(a.icon, size: 18),
                        label: Text(a.label),
                      ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.label, this.selected, this.onTap, {this.count});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected ? AppColors.primary : AppColors.surface,
        shape: StadiumBorder(
          side: BorderSide(
              color: selected ? AppColors.primary : AppColors.border),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              count == null ? label : '$label  $count',
              style: t.labelMedium?.copyWith(
                  color: selected ? Colors.white : AppColors.text,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.n,
    required this.read,
    required this.icon,
    required this.time,
    required this.onTap,
  });

  final NotificationModel n;
  final bool read;
  final IconData icon;
  final String time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Container(
        color: read ? null : AppColors.tonal.withValues(alpha: 0.45),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AdminIconTile(icon, size: 42),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(n.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.titleSmall?.copyWith(
                                fontWeight:
                                    read ? FontWeight.w500 : FontWeight.w700)),
                      ),
                      const SizedBox(width: 8),
                      Text(time, style: t.bodySmall?.copyWith(fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(n.message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySmall),
                  if (n.notificationType != null) ...[
                    const SizedBox(height: 6),
                    Text(Fmt.label(n.notificationType),
                        style: t.labelSmall
                            ?.copyWith(color: AppColors.primaryDark)),
                  ],
                ],
              ),
            ),
            if (!read)
              Container(
                width: 9,
                height: 9,
                margin: const EdgeInsets.only(left: 8, top: 6),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 56),
      child: Column(
        children: [
          AdminIconTile(icon, size: 64),
          const SizedBox(height: 14),
          Text(title, style: t.titleMedium),
          const SizedBox(height: 4),
          Text(message, textAlign: TextAlign.center, style: t.bodySmall),
          if (action != null) ...[const SizedBox(height: 8), action!],
        ],
      ),
    );
  }
}
