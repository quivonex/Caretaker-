import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';

/// Sends the inbox count to the surrounding app shell.
class InboxUnreadChanged extends Notification {
  InboxUnreadChanged(this.count);

  final int count;
}

/// Notification bell count shared by the summary and the top bar.
class InboxCountBadge extends StatelessWidget {
  const InboxCountBadge(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFA45A6A),
        border: Border.all(color: Colors.white, width: 1.5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        textScaler: TextScaler.noScaling,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          height: 1,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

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
  Widget build(BuildContext context) {
    final count = unreadCount;
    final text = Theme.of(context).textTheme;
    final summary = Row(
      children: [
        SizedBox(
          width: 62,
          height: 56,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 3,
                bottom: 0,
                child: Transform.rotate(
                  angle: 0.22,
                  child: const Icon(
                    Icons.notifications_rounded,
                    color: Color(0xFFD4E3E1),
                    size: 51,
                    shadows: [Shadow(color: Color(0x80162D2A), blurRadius: 9)],
                  ),
                ),
              ),
              if (count != null)
                Positioned(
                  right: 0,
                  top: 0,
                  child: ExcludeSemantics(child: InboxCountBadge(count)),
                ),
            ],
          ),
        ),
        Container(
          height: 44,
          width: 1,
          color: const Color(0x5EFFFFFF),
          margin: const EdgeInsets.only(left: 5, right: 12),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                count == null ? 'Unread: —' : 'Unread: $count',
                style: text.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'Your inbox',
                style: text.bodySmall?.copyWith(color: const Color(0xFFE0EAE9)),
              ),
            ],
          ),
        ),
      ],
    );
    final markAll = FilledButton.icon(
      onPressed: onMarkAllRead,
      style: FilledButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.primaryDark,
        disabledBackgroundColor: const Color(0x38FFFFFF),
        disabledForegroundColor: const Color(0xFFB3CECA),
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: const StadiumBorder(),
      ),
      icon: const Icon(Icons.done_all_rounded, size: 18),
      label: const Text(
        'Mark all read',
        textAlign: TextAlign.center,
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
    );
    final typePicker = Container(
      padding: const EdgeInsets.symmetric(horizontal: 13),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.tonalBorder),
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(color: Color(0x1423544E), blurRadius: 10, offset: Offset(0, 3)),
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: type,
          isExpanded: true,
          borderRadius: BorderRadius.circular(16),
          iconEnabledColor: AppColors.primaryDark,
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          items: [
            const DropdownMenuItem(value: 'ALL', child: Text('All types')),
            for (final entry in types.entries)
              DropdownMenuItem(
                value: entry.key,
                child: Text(entry.value, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (value) {
            if (value != null) onType(value);
          },
        ),
      ),
    );
    final unreadSwitch = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Flexible(child: Text('Unread only')),
        const SizedBox(width: 4),
        Semantics(
          label: tr('Unread only'),
          child: Switch(
            value: unreadOnly,
            onChanged: onUnreadOnly,
            activeThumbColor: Colors.white,
            activeTrackColor: AppColors.primary,
          ),
        ),
      ],
    );
    final refresh = IconButton.outlined(
      tooltip: tr('Refresh'),
      onPressed: onRefresh,
      style: IconButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.primaryDark,
        minimumSize: const Size.square(44),
        side: const BorderSide(color: AppColors.tonalBorder),
      ),
      icon: const Icon(Icons.refresh_rounded),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 320 ||
            MediaQuery.textScalerOf(context).scale(14) > 17;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(19),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x3023544E),
                    blurRadius: 16,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(19),
                child: Stack(
                  children: [
                    const Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF31756D),
                              Color(0xFF255852),
                              Color(0xFF1E3C39),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: -35,
                      bottom: -80,
                      child: Transform.rotate(
                        angle: -0.23,
                        child: Container(
                          width: 288,
                          height: 112,
                          decoration: BoxDecoration(
                            color: const Color(0x24B4CECB),
                            borderRadius: BorderRadius.circular(55),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      child: compact
                          ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          summary,
                          const SizedBox(height: 8),
                          markAll,
                        ],
                      )
                          : Row(
                        children: [
                          Expanded(child: summary),
                          const SizedBox(width: 10),
                          markAll,
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (compact) ...[
              typePicker,
              Row(
                children: [Expanded(child: unreadSwitch), refresh],
              ),
            ] else
              Row(
                children: [
                  Expanded(child: typePicker),
                  const SizedBox(width: 8),
                  unreadSwitch,
                  const SizedBox(width: 6),
                  refresh,
                ],
              ),
          ],
        );
      },
    );
  }
}

class InboxEmptyCard extends StatelessWidget {
  const InboxEmptyCard({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final message = subtitle;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFF1F6F5)],
        ),
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: Colors.white),
        boxShadow: const [
          BoxShadow(color: Color(0x20214F4A), blurRadius: 18, offset: Offset(0, 8)),
        ],
      ),
      child: Column(
        children: [
          const ExcludeSemantics(
            child: SizedBox(
              width: 168,
              height: 108,
              child: Stack(
                children: [
                  Positioned.fill(child: CustomPaint(painter: _InboxArtwork())),
                  Positioned(
                    right: 29,
                    bottom: 6,
                    child: CircleAvatar(
                      radius: 17,
                      backgroundColor: Color(0xFFF7FAFA),
                      child: Icon(
                        Icons.notifications_rounded,
                        size: 19,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            textAlign: TextAlign.center,
            style: text.titleMedium?.copyWith(
              color: AppColors.text,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _InboxArtwork extends CustomPainter {
  const _InboxArtwork();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 168, size.height / 108);
    final paint = Paint();
    const backdrop = Rect.fromLTWH(17, 15, 134, 78);
    paint.shader = const LinearGradient(
      colors: [Color(0xFFE1EBEA), Color(0xFFC0D6D3)],
    ).createShader(backdrop);
    canvas.drawOval(backdrop, paint);
    paint.shader = null;
    paint.color = const Color(0x290B9586);
    canvas.drawOval(const Rect.fromLTWH(29, 89, 107, 11), paint);

    final flap = Path()
      ..moveTo(36, 56)
      ..lineTo(76, 25)
      ..quadraticBezierTo(84, 19, 92, 25)
      ..lineTo(132, 56)
      ..close();
    paint.color = const Color(0xFF22514C);
    canvas.drawPath(flap, paint);

    final note = RRect.fromRectAndRadius(
      const Rect.fromLTWH(52, 26, 64, 56),
      const Radius.circular(7),
    );
    paint.color = const Color(0xFFEDF6F5);
    canvas.drawRRect(note, paint);
    paint.color = const Color(0xFF578D86);
    paint.strokeWidth = 2.5;
    paint.strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(62, 39), const Offset(105, 39), paint);
    canvas.drawLine(const Offset(62, 48), const Offset(98, 48), paint);
    canvas.drawLine(const Offset(62, 57), const Offset(86, 57), paint);

    final envelope = Path()
      ..moveTo(36, 55)
      ..lineTo(84, 78)
      ..lineTo(132, 55)
      ..lineTo(132, 85)
      ..quadraticBezierTo(132, 93, 124, 93)
      ..lineTo(44, 93)
      ..quadraticBezierTo(36, 93, 36, 85)
      ..close();
    paint.shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFBFE2DD), Color(0xFF357971)],
    ).createShader(const Rect.fromLTWH(36, 55, 96, 38));
    canvas.drawPath(envelope, paint);
    paint.shader = null;

    paint.color = const Color(0xFF0D726A);
    paint.strokeWidth = 2.8;
    canvas.drawLine(const Offset(124, 23), const Offset(128, 14), paint);
    canvas.drawLine(const Offset(133, 29), const Offset(141, 23), paint);
    canvas.drawLine(const Offset(138, 37), const Offset(147, 34), paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _InboxArtwork oldDelegate) => false;
}

class InboxDateHeader extends StatelessWidget {
  const InboxDateHeader(this.title, {super.key, this.unread = 0});

  final String title;
  final int unread;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 14, bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.tonal, Color(0xFFC7DBD8)],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: Theme.of(context).textTheme.titleMedium),
            ),
          ),
          if (unread > 0)
            Text(
              '$unread new',
              style: const TextStyle(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }
}

enum _InboxAction { view, markRead }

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
  final String? message;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final preview = message;
    final icon = switch (type.toLowerCase()) {
      'care request' => Icons.person_add_alt_1_outlined,
      'assignment' => Icons.people_outline_rounded,
      'attendance' => Icons.event_available_outlined,
      'payment' || 'subscription' => Icons.payments_outlined,
      'system' => Icons.settings_outlined,
      'complaint' => Icons.report_problem_outlined,
      'rating' => Icons.star_outline_rounded,
      _ => Icons.notifications_none_rounded,
    };
    final titleRow = Row(
      children: [
        Flexible(
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.titleSmall?.copyWith(
              color: AppColors.text,
              fontWeight: read ? FontWeight.w600 : FontWeight.w800,
            ),
          ),
        ),
        if (!read) ...[
          const SizedBox(width: 6),
           Semantics(
            label: tr('Unread'),
            child: Icon(Icons.circle, size: 7, color: AppColors.primary),
          ),
        ],
      ],
    );
    final timestamp = Text(
      date,
      style: text.labelSmall?.copyWith(color: AppColors.textMuted),
    );

    return Card(
      color: read ? Colors.white : const Color(0xFFDCEFEC),
      surfaceTintColor: Colors.transparent,
      shadowColor: const Color(0x38265A54),
      elevation: 2,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(
          color: read ? const Color(0xFFD9E6E4) : AppColors.tonalBorder,
        ),
      ),
      child: InkWell(
        onTap: onView,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(11, 9, 2, 9),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 41,
                height: 41,
                decoration: BoxDecoration(
                  color: AppColors.tonal,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: AppColors.primaryDark, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final inlineDate = constraints.maxWidth >= 205 &&
                        date.length <= 11 &&
                        MediaQuery.textScalerOf(context).scale(14) <= 16;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (inlineDate)
                          Row(
                            children: [
                              Expanded(child: titleRow),
                              const SizedBox(width: 6),
                              timestamp,
                            ],
                          )
                        else
                          titleRow,
                        if (preview != null && preview.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              preview,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall,
                            ),
                          ),
                        if (!inlineDate)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: timestamp,
                          ),
                      ],
                    );
                  },
                ),
              ),
              PopupMenuButton<_InboxAction>(
                tooltip: tr('Notification actions'),
                icon: const Icon(Icons.more_horiz_rounded),
                onSelected: (action) {
                  switch (action) {
                    case _InboxAction.view:
                      onView();
                    case _InboxAction.markRead:
                      onMarkRead();
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: _InboxAction.view,
                    child: Text('View'),
                  ),
                  if (!read)
                    const PopupMenuItem(
                      value: _InboxAction.markRead,
                      child: Text('Mark read'),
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
