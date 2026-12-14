import 'package:flutter/material.dart';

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

  void _apply(void Function() change) => setState(() {
        change();
        _version++;
      });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final filters = Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (widget.caretakerUserId == null)
            DropdownButton<int?>(
              value: _caretaker,
              hint: const Text('All caretakers'),
              underline: const SizedBox.shrink(),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('All caretakers')),
                for (final m in _team)
                  DropdownMenuItem<int?>(value: m.profile.user, child: Text(m.name)),
              ],
              onChanged: (v) => _apply(() => _caretaker = v),
            ),
          ActionChip(
            avatar: const Icon(Icons.date_range, size: 18),
            label: Text(_range == null
                ? 'Any date'
                : '${Fmt.date(apiDate(_range!.start))} - ${Fmt.date(apiDate(_range!.end))}'),
            onPressed: () async {
              final picked = await showDateRangePicker(
                context: context,
                firstDate: DateTime(2024),
                lastDate: DateTime.now().add(const Duration(days: 1)),
                initialDateRange: _range,
              );
              if (picked != null) _apply(() => _range = picked);
            },
          ),
          for (final s in const ['PRESENT', 'ABSENT', 'HALF_DAY', 'LEAVE'])
            ChoiceChip(
              label: Text(Fmt.label(s)),
              selected: _status == s,
              onSelected: (on) => _apply(() => _status = on ? s : null),
            ),
          FilterChip(
            label: const Text('With location'),
            selected: _withLocation,
            onSelected: (on) => _apply(() => _withLocation = on),
          ),
        ],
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
                    AmountTile('Hours', data.totalHours.toStringAsFixed(1)),
                  ]),
                  const SizedBox(height: 12),
                  if (data.items.isEmpty) const EmptyNote('No attendance for these filters.'),
                  for (final a in data.items)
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
                Text(
                    '${a.patientName ?? ''}  In ${Fmt.dateTime(a.checkIn) ?? '-'}'
                    '  Out ${Fmt.dateTime(a.checkOut) ?? '-'}  ${a.workingHours} h',
                    style: t.bodySmall),
                if (a.checkInLocation != null)
                  Text('Location: ${a.checkInLocation}', style: t.bodySmall),
              ],
            ),
          ),
          Column(
            children: [
              StatusChip(a.status ?? '-'),
              if (a.checkInMapUrl != null)
                IconButton(
                  tooltip: 'Open on map',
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
