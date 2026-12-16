import 'package:flutter/material.dart';
import '../../widgets/common/filter_pill.dart';

import '../../api/api_exception.dart';
import '../../models/notifications/notification_model.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_detail.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/context_ext.dart';
import '../shared/notification_resources.dart';

const _navy = Color(0xFF0B4F4B);
const _blue = Color(0xFF00807A);
const _ice = Color(0xFFEFF4F5);
const _edge = Color(0xFFB1C4C8);
const _gold = Color(0xFFB7AA8E);

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final config = notificationConfig(context);
    if (!context.isAdmin || config.inbox == null) {
      return ResourcePage<NotificationModel>(config: config);
    }
    return _AdminInbox(config: config);
  }
}

class _AdminInbox extends StatefulWidget {
  const _AdminInbox({required this.config});

  final ResourceConfig<NotificationModel> config;

  @override
  State<_AdminInbox> createState() => _AdminInboxState();
}

class _AdminInboxState extends State<_AdminInbox> {
  static const _all = 'ALL';
  String _type = _all;
  bool _unreadOnly = false;
  bool _loading = true;
  bool _busy = false;
  int _request = 0;
  int? _unreadCount;
  String? _error;
  int _visible = 100;
  List<NotificationModel> _items = [];

  ResourceConfig<NotificationModel> get _config => widget.config;
  Inbox<NotificationModel> get _inbox => _config.inbox!;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final request = ++_request;
    final type = _type;
    final unreadOnly = _unreadOnly;
    setState(() {
      _loading = true;
      _error = null;
      _visible = 100;
    });
    try {
      final Loader<NotificationModel> loader = unreadOnly
          ? _inbox.unread
          : type == _all
          ? _config.load
          : _inbox.byType(type);
      final records = await loader();
      if (!mounted || request != _request) return;
      final items = records.where((n) {
        return (!unreadOnly || !_inbox.isRead(n)) &&
            (type == _all || n.notificationType == type);
      }).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      setState(() {
        _items = items;
        _loading = false;
        if (unreadOnly) _unreadCount = records.length;
      });
      if (!unreadOnly) {
        try {
          final unread = await _inbox.unread();
          if (mounted && request == _request) {
            setState(() => _unreadCount = unread.length);
          }
        } catch (_) {
          if (mounted && request == _request) {
            setState(() => _unreadCount = null);
          }
        }
      }
    } catch (e) {
      if (!mounted || request != _request) return;
      setState(() {
        _loading = false;
        _error = e is ApiException ? e.message : 'Unable to load notifications.';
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

  Future<void> _open(NotificationModel item) async {
    if (_busy) return;
    await _run(() async {
      var changed = false;
      try {
        changed = await _config.onOpen?.call(item) ?? false;
      } catch (_) {
        // Details remain accessible if marking as read fails.
      }
      if (!mounted) return changed;
      final acted = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => ResourceDetailScreen<NotificationModel>(
            config: _config,
            item: item,
          ),
        ),
      );
      return changed || acted == true;
    });
  }

  Future<void> _pickType() async {
    final types = {_all: 'All types', ..._inbox.types};
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420, maxHeight: 460),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                color: _navy,
                padding: const EdgeInsets.all(18),
                child: const Row(children: [
                  Icon(Icons.layers_outlined, color: Colors.white),
                  SizedBox(width: 12),
                  Expanded(child: Text('Notification type', style: TextStyle(
                    color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700,
                  ))),
                ]),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(10),
                  children: [
                    for (final entry in types.entries)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: ListTile(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          tileColor: entry.key == _type ? _ice : Colors.white,
                          title: Text(entry.value, style: const TextStyle(color: _navy)),
                          trailing: entry.key == _type ? const Icon(Icons.check_circle, color: _blue) : null,
                          onTap: () => Navigator.pop(context, entry.key),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || selected == null || selected == _type) return;
    setState(() => _type = selected);
    await _reload();
  }

  BoxDecoration _panel({Color color = Colors.white, double radius = 17}) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: _edge),
      boxShadow: const [BoxShadow(color: Color(0x180B4F4B), blurRadius: 10, offset: Offset(0, 4))],
    );
  }

  Widget _banner() {
    // Reserve enough space for the badge, title, subtitle and unread count.
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final bannerHeight = 172.0 + (textScale > 1 ? (textScale - 1) * 110 : 0.0);
    return Container(
      height: bannerHeight,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF2BB3AC), width: 2.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x400B4F4B),
            blurRadius: 14,
            offset: Offset(0, 7),
          ),
          BoxShadow(
            color: Color(0x2280A4AC),
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(3),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const CustomPaint(painter: _NotificationBannerPainter()),
            Row(
              children: [
                Expanded(
                  flex: 63,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 9, 0, 9),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: _panel(radius: 20),
                          child: const Text('CARE CONNECT', style: TextStyle(color: _navy, fontSize: 9, fontWeight: FontWeight.w800)),
                        ),
                        const SizedBox(height: 5),
                        const FittedBox(fit: BoxFit.scaleDown, child: Text('Notifications', style: TextStyle(color: _navy, fontSize: 25, fontWeight: FontWeight.w800))),
                        Container(width: 34, height: 3, color: _gold),
                        const SizedBox(height: 5),
                        const Text('Stay informed and connected\nwith your care team.', maxLines: 2, style: TextStyle(color: Color(0xFF556569), fontSize: 11, height: 1.25)),
                        const SizedBox(height: 7),
                        Container(
                          padding: const EdgeInsets.fromLTRB(7, 3, 3, 3),
                          decoration: _panel(radius: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Flexible(child: Text('Unread Notifications', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: _navy, fontSize: 10, fontWeight: FontWeight.w700))),
                              const SizedBox(width: 5),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(color: _gold, borderRadius: BorderRadius.circular(5)),
                                child: Text(_unreadCount?.toString() ?? '—', style: const TextStyle(color: _navy, fontWeight: FontWeight.w800)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Expanded(flex: 37, child: Center(child: _EnvelopeArt(banner: true))),
              ],
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white, width: 1.4),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionTile(String label, IconData icon, VoidCallback? onTap, {bool primary = false, bool danger = false}) {
    final enabled = onTap != null;
    final color = !enabled ? const Color(0xFF9DA8AB) : danger ? const Color(0xFF844955) : _navy;
    return Expanded(
      child: Semantics(
        button: true,
        enabled: enabled,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 38,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    gradient: enabled && primary ? const LinearGradient(colors: [Color(0xFF2BB3AC), _navy], begin: Alignment.topLeft, end: Alignment.bottomRight) : null,
                    color: enabled && primary ? null : danger ? const Color(0xFFF6EFF1) : _ice,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: danger ? const Color(0xFFD0BBBF) : _edge, width: 1.5),
                    boxShadow: enabled ? [BoxShadow(color: color.withOpacity(.17), blurRadius: 5, offset: const Offset(0, 3))] : null,
                  ),
                  child: Container(
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), border: Border.all(color: Colors.white)),
                    child: Icon(icon, size: 19, color: enabled && primary ? Colors.white : color),
                  ),
                ),
                const SizedBox(height: 3),
                Text(label, maxLines: 1, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _actions() {
    ListAction? send;
    ListAction? delete;
    for (final action in _config.listActions) {
      if (action.label == 'Send') send = action;
      if (action.label == 'Delete all') delete = action;
    }
    final sendAction = send;
    final deleteAction = delete;
    return Container(
      decoration: _panel(),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      child: Row(children: [
        _actionTile('Send', Icons.send_outlined, _busy || sendAction == null ? null : () => _run(() => sendAction.run(context)), primary: true),
        _actionTile('Mark all read', Icons.done_all_rounded, _busy || _loading || _unreadCount == 0 || _unreadCount == null ? null : () => _run(() => _inbox.markAllRead(context))),
        _actionTile('Delete all', Icons.delete_sweep_outlined, _busy || deleteAction == null ? null : () => _run(() => deleteAction.run(context)), danger: true),
      ]),
    );
  }

  Widget _filters() => SearchFilterBar(
    activeLabel: _unreadOnly ? 'Unread' : (_inbox.types[_type] ?? 'All types'),
    onRefresh: _busy || _loading ? null : _reload,
    options: [
      SearchFilterOption(label: 'Notification type', icon: Icons.category_outlined,
        activeLabel: _inbox.types[_type] ?? 'All types',
        selected: _type != _all, onTap: _busy ? null : _pickType,
        onClear: _busy ? null : () {
          setState(() => _type = _all);
          _reload();
        }),
      SearchFilterOption(label: 'Unread only', icon: Icons.notifications_none_rounded,
        selected: _unreadOnly,
        onClear: _busy ? null : () {
          setState(() => _unreadOnly = false);
          _reload();
        }, onTap: _busy ? null : () {
          setState(() => _unreadOnly = !_unreadOnly);
          _reload();
        }),
    ],
  );

  Widget _empty() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: _panel(),
      child: Column(children: [
        const SizedBox(width: 150, height: 112, child: _EnvelopeArt()),
        const SizedBox(height: 12),
        Text(_type == _all && !_unreadOnly ? "You're all caught up!" : 'No matching notifications', style: const TextStyle(color: _navy, fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 7),
        const Text('New updates and announcements will appear here.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF707E82), fontSize: 13)),
      ]),
    );
  }

  Widget _record(NotificationModel n) {
    final read = _inbox.isRead(n);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: _panel(color: read ? Colors.white : const Color(0xFFEEF4F6)),
      child: ListTile(
        onTap: _busy ? null : () => _open(n),
        leading: CircleAvatar(backgroundColor: read ? _ice : _blue, child: Icon(read ? Icons.mail_outline : Icons.mark_email_unread_outlined, color: read ? _blue : Colors.white)),
        title: Text(_config.titleOf(n), style: TextStyle(color: _navy, fontWeight: read ? FontWeight.w600 : FontWeight.w800)),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 5),
          Text(_config.subtitleOf?.call(n) ?? '', maxLines: 3, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 6),
          Text('${_inbox.typeLabel(n)} • ${_inbox.dateLabel(n)}', style: const TextStyle(color: Color(0xFF707E82), fontSize: 11)),
          if (!read) TextButton(onPressed: _busy ? null : () => _run(() => _inbox.markRead(context, n)), child: const Text('Mark as read')),
        ]),
        trailing: const Icon(Icons.chevron_right, color: _blue),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: _blue,
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _banner(),
          const SizedBox(height: 14),
          _actions(),
          const SizedBox(height: 14),
          _filters(),
          const SizedBox(height: 14),
          Container(
            decoration: _panel(color: const Color(0xFFE5EDEF), radius: 12),
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              const Icon(Icons.notifications_outlined, color: _blue, size: 20),
              const SizedBox(width: 8),
              const Expanded(child: Text('Notification Records', style: TextStyle(color: _navy, fontWeight: FontWeight.w800))),
              Text(_loading || _error != null ? '—' : '${_items.length} records', style: const TextStyle(color: _blue, fontSize: 12)),
            ]),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const Center(child: Padding(padding: EdgeInsets.all(25), child: CircularProgressIndicator(color: _blue)))
          else if (_error != null)
            Container(
              decoration: _panel(),
              padding: const EdgeInsets.all(16),
              child: Column(children: [Text(_error!), TextButton(onPressed: _reload, child: const Text('Retry'))]),
            )
          else if (_items.isEmpty)
              _empty()
            else ...[
                for (final n in _items.take(_visible)) _record(n),
                if (_items.length > _visible)
                  TextButton(onPressed: () => setState(() => _visible += 100), child: const Text('Load more')),
              ],
        ],
      ),
    );
  }
}

class _NotificationBannerPainter extends CustomPainter {
  const _NotificationBannerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bounds = Offset.zero & size;
    canvas.drawRect(bounds, Paint()..shader = const LinearGradient(colors: [Colors.white, Color(0xFFC4E8E5)]).createShader(bounds));
    final side = Path()..moveTo(w * .72, 0)..quadraticBezierTo(w * .54, h * .50, w * .64, h)..lineTo(w, h)..lineTo(w, 0)..close();
    canvas.drawPath(side, Paint()..shader = const LinearGradient(colors: [Color(0xFF497C86), _navy], begin: Alignment.topLeft, end: Alignment.bottomRight).createShader(bounds));
    final curve = Path()..moveTo(w * .72, 0)..quadraticBezierTo(w * .54, h * .50, w * .64, h);
    canvas.drawPath(curve, Paint()..color = _gold..style = PaintingStyle.stroke..strokeWidth = 3);
    canvas.drawCircle(Offset(w * .84, h * .50), h * .34, Paint()..color = Colors.white.withOpacity(.10));
    final wave = Path()..moveTo(w * .64, h)..quadraticBezierTo(w * .83, h * .69, w, h * .86)..lineTo(w, h)..close();
    canvas.drawPath(wave, Paint()..color = const Color(0xFF2BB3AC));

    // Soft diagonal glass highlight, behind the text and illustration.
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0x55FFFFFF),
            Color(0x12FFFFFF),
            Color(0x00FFFFFF),
            Color(0x26FFFFFF),
            Color(0x00FFFFFF),
          ],
          stops: [0.0, 0.28, 0.48, 0.62, 0.82],
        ).createShader(bounds),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        bounds.deflate(1),
        const Radius.circular(15),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xD9FFFFFF), Color(0x33FFFFFF)],
        ).createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(covariant _NotificationBannerPainter oldDelegate) => false;
}

class _EnvelopeArt extends StatelessWidget {
  const _EnvelopeArt({this.banner = false});
  final bool banner;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: 110,
        height: 100,
        child: Stack(children: [
          if (!banner) Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(color: _ice, borderRadius: BorderRadius.circular(55)))),
          Positioned(
            left: 18, top: 12, width: 65, height: 63,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: _edge), boxShadow: const [BoxShadow(color: Color(0x300B4F4B), blurRadius: 5, offset: Offset(0, 3))]),
              child: Column(children: [for (var i = 0; i < 3; i++) ...[Container(height: 4, color: _edge), const SizedBox(height: 5)]]),
            ),
          ),
          Positioned(left: 8, right: 8, bottom: 12, height: 50, child: CustomPaint(painter: _EnvelopePainter())),
          Positioned(
            right: 0, top: banner ? 0 : 62,
            child: Container(
              width: 35, height: 35,
              decoration: BoxDecoration(color: _navy, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2), boxShadow: const [BoxShadow(color: Color(0x400B4F4B), blurRadius: 5, offset: Offset(0, 3))]),
              child: Icon(banner ? Icons.notifications_rounded : Icons.check_rounded, color: banner ? _gold : Colors.white, size: 21),
            ),
          ),
        ]),
      ),
    );
  }
}

class _EnvelopePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(7));
    canvas.drawRRect(rect, Paint()..color = const Color(0xFF9BB6BC));
    canvas.save();
    canvas.clipRRect(rect);
    canvas.drawPath(Path()..moveTo(0, 0)..lineTo(w / 2, h * .55)..lineTo(w, 0)..close(), Paint()..color = const Color(0xFF2BB3AC));
    canvas.drawPath(Path()..moveTo(0, h)..lineTo(w / 2, h * .43)..lineTo(w, h)..close(), Paint()..color = const Color(0xFFC4E8E5));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _EnvelopePainter oldDelegate) => false;
}
