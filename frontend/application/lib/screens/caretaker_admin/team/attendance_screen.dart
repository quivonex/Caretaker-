import 'package:flutter/material.dart' hide Text;

import '../../../l10n/tr_text.dart';
import '../../../config/app_config.dart';
import '../../../models/attendance/attendance_model.dart';
import '../../../models/team/team_models.dart';
import '../../../services/team_admin_service.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/helpers.dart';
import '../../../widgets/common/async_view.dart';
import '../../../widgets/common/status_chip.dart';
import '../../../widgets/simple/simple_design.dart' show SimpleCard;
import '../../shared/context_ext.dart';
import '../../../widgets/simple/motion.dart';
import '../../../widgets/simple/simple_list.dart';
import 'common.dart';

/// Caretaker admin: attendance of the team with location and live photo.
/// Filters: caretaker, date range, status, only with location.
class TeamAttendanceScreen extends StatefulWidget {
  const TeamAttendanceScreen({super.key, this.caretakerUserId});

  /// Opened from a caretaker's details: start filtered on them.
  final int? caretakerUserId;

  @override
  State<TeamAttendanceScreen> createState() => _TeamAttendanceScreenState();
}

class _TeamAttendanceScreenState extends State<TeamAttendanceScreen> {
  int? _caretaker;
  DateTimeRange? _range;
  String? _status;
  bool _withLocation = false;
  List<TeamMember> _team = const [];
  int _version = 0;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _caretaker = widget.caretakerUserId;
    final now = DateTime.now();
    _range = DateTimeRange(start: now.subtract(const Duration(days: 30)), end: now);
  }

  Future<TeamAttendance> _load() async {
    final api = context.services.team;
    if (_team.isEmpty) _team = await api.team();
    return api.attendance(
      caretakerId: _caretaker,
      dateFrom: _range == null ? null : apiDate(_range!.start),
      dateTo: _range == null ? null : apiDate(_range!.end),
      status: _status,
      withLocation: _withLocation,
    );
  }

  List<AttendanceModel> _shown(List<AttendanceModel> items) {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return items;
    return items
        .where((a) => '${a.caretakerName ?? ''} ${a.caretakerEmail} ${a.patientName ?? ''}'
            .toLowerCase()
            .contains(q))
        .toList();
  }

  void _apply(void Function() change) => setState(() {
        change();
        _version++;
      });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    // One dropdown with every filter; a search field above it.
    const statuses = ['PRESENT', 'ABSENT', 'HALF_DAY', 'LEAVE'];
    final caretakers = widget.caretakerUserId == null ? _team : const <TeamMember>[];
    final choices = <FilterChoice>[
      FilterChoice(
          _range == null
              ? 'Pick dates...'
              : '${Fmt.date(apiDate(_range!.start))} - ${Fmt.date(apiDate(_range!.end))}',
          group: 'Date',
          icon: Icons.date_range_rounded,
          selected: _range != null),
      for (final st in statuses)
        FilterChoice(Fmt.label(st),
            group: 'Status', icon: Icons.circle, selected: _status == st),
      FilterChoice('Only with location',
          group: 'Location',
          icon: Icons.location_on_outlined,
          selected: _withLocation),
      for (final m in caretakers)
        FilterChoice(m.name,
            group: 'Caretaker',
            icon: Icons.person_outline,
            selected: _caretaker == m.profile.user),
    ];
    final active = <String>[
      if (_caretaker != null && widget.caretakerUserId == null)
        _team
            .where((m) => m.profile.user == _caretaker)
            .map((m) => m.name)
            .firstOrNull ??
            'Caretaker',
      if (_status != null) Fmt.label(_status),
      if (_withLocation) 'With location',
      if (_range != null)
        '${Fmt.date(apiDate(_range!.start))} - ${Fmt.date(apiDate(_range!.end))}',
    ];
    Future<void> pick(int i) async {
      if (i < 0) {
        _apply(() {
          _status = null;
          _withLocation = false;
          _range = null;
          if (widget.caretakerUserId == null) _caretaker = null;
        });
        return;
      }
      if (i == 0) {
        final picked = await showDateRangePicker(
          context: context,
          firstDate: DateTime(2024),
          lastDate: DateTime.now().add(const Duration(days: 1)),
          initialDateRange: _range,
        );
        if (picked != null) _apply(() => _range = picked);
      } else if (i <= statuses.length) {
        final st = statuses[i - 1];
        _apply(() => _status = _status == st ? null : st);
      } else if (i == statuses.length + 1) {
        _apply(() => _withLocation = !_withLocation);
      } else {
        final m = caretakers[i - statuses.length - 2];
        _apply(() =>
            _caretaker = _caretaker == m.profile.user ? null : m.profile.user);
      }
    }

    final filters = Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: FilterSearchBar(
        controller: _search,
        onSearch: (_) => setState(() {}),
        hint: 'Search caretaker or patient',
        choices: choices,
        activeLabel: active.isEmpty ? null : active.join(' · '),
        onPick: pick,
      ),
    );

    return Column(
      children: [
        filters,
        Expanded(
          child: AsyncView<TeamAttendance>(
            key: ValueKey(_version),
            load: _load,
            builder: (context, data, reload) => RefreshIndicator(
              onRefresh: reload,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Row(children: [
                    AmountTile('Present', '${data.present}', color: AppColors.success),
                    const SizedBox(width: 8),
                    AmountTile('Absent', '${data.absent}', color: AppColors.danger),
                    const SizedBox(width: 8),
                    AmountTile('Hours', data.totalHours.toStringAsFixed(1), color: Accents.blue),
                  ]),
                  const SizedBox(height: 12),
                  if (_shown(data.items).isEmpty)
                    const EmptyNote('No attendance for these filters.'),
                  for (final a in _shown(data.items))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _Row(a: a, t: t),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.a, required this.t});
  final AttendanceModel a;
  final TextTheme t;

  @override
  Widget build(BuildContext context) {
    final photo = a.checkInPhoto;
    return SimpleCard(
      padding: const EdgeInsets.all(12),
      onTap: photo == null
          ? null
          : () => showDialog<void>(
                context: context,
                builder: (_) => Dialog(
                  child: Image.network(AppConfig.mediaUrl(photo), fit: BoxFit.contain),
                ),
              ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 56,
              height: 56,
              child: photo == null
                  ? const ColoredBox(
                      color: AppColors.fieldFill,
                      child: Icon(Icons.no_photography_outlined, color: AppColors.textMuted))
                  : Image.network(AppConfig.mediaUrl(photo),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const ColoredBox(
                          color: AppColors.fieldFill,
                          child: Icon(Icons.image_not_supported_outlined))),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${a.caretakerName ?? a.caretakerEmail} - ${Fmt.date(a.attendanceDate) ?? a.attendanceDate}',
                    style: t.titleSmall),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 12,
                  runSpacing: 2,
                  children: [
                    if ((a.patientName ?? '').isNotEmpty)
                      _Meta(Icons.personal_injury_outlined, Accents.violet,
                          a.patientName!),
                    _Meta(Icons.login_rounded, Accents.green,
                        'In ${Fmt.dateTime(a.checkIn) ?? '-'}'),
                    _Meta(Icons.logout_rounded, Accents.orange,
                        'Out ${Fmt.dateTime(a.checkOut) ?? '-'}'),
                    _Meta(Icons.timer_outlined, Accents.blue,
                        '${a.workingHours} h'),
                  ],
                ),
                if (a.checkInLocation != null)
                  _Meta(Icons.place_outlined, Accents.pink,
                      '${a.checkInLocation}'),
              ],
            ),
          ),
          Column(
            children: [
              StatusChip(a.status ?? '-'),
              if (a.checkInMapUrl != null)
                IconButton(
                  tooltip: tr('Open on map'),
                  icon: const Icon(Icons.location_on_outlined),
                  onPressed: () => openLink(context, Uri.parse(a.checkInMapUrl!)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta(this.icon, this.color, this.text);
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Flexible(
              child: Text(text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall),
            ),
          ],
        ),
      );
}
