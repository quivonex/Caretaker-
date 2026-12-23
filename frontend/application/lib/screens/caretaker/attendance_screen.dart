import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../models/attendance/attendance_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_detail.dart';
import '../shared/attendance_resources.dart';

const _violetGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [AppColors.primaryDark, AppColors.primary, AppColors.primaryLight],
);

class CaretakerAttendanceScreen extends StatefulWidget {
  const CaretakerAttendanceScreen({super.key});

  @override
  State<CaretakerAttendanceScreen> createState() =>
      _CaretakerAttendanceScreenState();
}

class _CaretakerAttendanceScreenState extends State<CaretakerAttendanceScreen> {
  static const _pageSize = 30;
  static const _filters = <String, String>{
    '': 'All',
    'PRESENT': 'Present',
    'HALF_DAY': 'Half Day',
    'ABSENT': 'Absent',
    'LEAVE': 'Leave',
  };

  late ResourceConfig<AttendanceModel> _config;
  Future<void>? _pendingLoad;
  List<AttendanceModel>? _records;
  String? _error;
  bool _acting = false;
  int _visible = _pageSize;
  String _status = '';
  DateTime _now = DateTime.now();
  late DateTime _month = DateTime(_now.year, _now.month);
  DateTime? _historyMonth;
  DateTime? _day;
  late final Timer _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 30), (_) {
      final now = DateTime.now();
      if (_now.minute != now.minute || !_sameDay(_now, now)) {
        final dayChanged = !_sameDay(_now, now);
        setState(() => _now = now);
        if (dayChanged) unawaited(_reload());
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_reload());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _config = attendanceConfig(context);
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  Future<void> _reload() => _pendingLoad ??= _fetch().whenComplete(() {
    _pendingLoad = null;
  });

  Future<void> _fetch() async {
    setState(() => _error = null);
    try {
      final records = await _config.load();
      if (!mounted) return;
      setState(() => _records = [...records]..sort(_newestFirst));
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Unable to load attendance.');
    }
  }

  int _newestFirst(AttendanceModel a, AttendanceModel b) {
    final dateOrder = b.attendanceDate.compareTo(a.attendanceDate);
    if (dateOrder != 0) return dateOrder;
    final timeOrder = (b.checkIn ?? b.createdAt).compareTo(
      a.checkIn ?? a.createdAt,
    );
    return timeOrder == 0 ? b.id.compareTo(a.id) : timeOrder;
  }

  Future<void> _runAction(Future<bool> Function() action) async {
    if (_acting) return;
    setState(() => _acting = true);
    try {
      if (await action() && mounted) {
        // A refresh started before the form was submitted may return old data.
        await _pendingLoad;
        if (mounted) await _reload();
      }
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  Future<void> _open(AttendanceModel item) async {
    final config = _config;
    final acted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            ResourceDetailScreen<AttendanceModel>(config: config, item: item),
      ),
    );
    if (acted == true && mounted) {
      await _pendingLoad;
      if (mounted) await _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final records = _records;
    final error = _error;
    final today = DateUtils.dateOnly(_now);
    final todayRecords =
        records?.where((item) => _sameDay(_dateOf(item), today)) ??
            const <AttendanceModel>[];
    final latest = todayRecords.firstOrNull;
    final active = todayRecords.where(_isOpen).firstOrNull;
    final todayRecord = active ?? latest;
    final started = _hasTime(todayRecord?.checkIn);
    final finished = _hasTime(todayRecord?.checkOut);
    final shiftReady = records != null && error == null;
    final checkout = active == null
        ? null
        : _config.actions.where((action) {
      return action.visible?.call(active) ?? true;
    }).firstOrNull;
    final byDay = <int, String>{};
    var hours = 0.0;
    for (final item in records ?? const <AttendanceModel>[]) {
      final date = _dateOf(item);
      if (date == null || !_sameMonth(date, _month)) continue;
      final status = _statusOf(item);
      if (_dayStatusPriority(status) > _dayStatusPriority(byDay[date.day])) {
        byDay[date.day] = status;
      }
      final value = double.tryParse(item.workingHours.trim());
      if (value != null && value.isFinite && value >= 0) hours += value;
    }
    final history = (records ?? const <AttendanceModel>[]).where((item) {
      final date = _dateOf(item);
      return (_historyMonth == null || _sameMonth(date, _historyMonth!)) &&
          (_day == null || _sameDay(date, _day!)) &&
          (_status.isEmpty || _statusOf(item) == _status);
    }).toList();
    final monthOptions = <DateTime>{
      DateTime(today.year, today.month),
      if (_historyMonth != null) _historyMonth!,
      for (final item in records ?? const <AttendanceModel>[])
        if (_dateOf(item) case final date?) DateTime(date.year, date.month),
    }.toList()..sort((a, b) => b.compareTo(a));

    return ColoredBox(
      color: AppColors.background,
      child: RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 18),
          children: [
            _TodayCard(
              now: _now,
              record: todayRecord,
              ready: shiftReady,
              unavailable: error != null,
              active: started && !finished,
              completed: finished,
              working: _acting,
              onAction: !shiftReady || _acting || finished
                  ? null
                  : started
                  ? (checkout == null || active == null
                  ? null
                  : () => _runAction(() => checkout.run(context, active)))
                  : () => _runAction(() => checkInForm(context)),
              onNewCheckIn: shiftReady && finished && !_acting
                  ? () => _runAction(() => checkInForm(context))
                  : null,
            ),
            const SizedBox(height: 14),
            _MonthlyOverview(
              month: _month,
              days: byDay,
              hours: hours,
              available: records != null,
            ),
            const SizedBox(height: 12),
            _AttendanceCalendar(
              month: _month,
              today: today,
              selected: _day,
              byDay: byDay,
              onMonth: (direction) => setState(() {
                _month = DateTime(_month.year, _month.month + direction);
              }),
              onDay: (date) => setState(() {
                _day = _sameDay(_day, date) ? null : date;
                _historyMonth = _month;
                _visible = _pageSize;
              }),
            ),
            const SizedBox(height: 16),
            Container(
              decoration: _panel().copyWith(
                color: const Color(0xFFF7FCFB),
                border: Border.all(color: Colors.white),
                borderRadius: BorderRadius.circular(18),
              ),
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: _panel().copyWith(
                          color: const Color(0xFFE7F4F3),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.history_rounded,
                          color: AppColors.primaryDark,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 7),
                      const Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            'Attendance History',
                            maxLines: 1,
                            style: _heading,
                          ),
                        ),
                      ),
                      if (records != null) ...[
                        const SizedBox(width: 8),
                        _RecordsCount(count: history.length),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  _HistoryFilters(
                    months: monthOptions,
                    selectedMonth: _historyMonth,
                    statuses: _filters,
                    selectedStatus: _status,
                    onRefresh: _reload,
                    onMonth: (value) => setState(() {
                      _historyMonth = value;
                      _day = null;
                      _visible = _pageSize;
                      if (value != null) _month = value;
                    }),
                    onStatus: (value) => setState(() {
                      _status = value;
                      _visible = _pageSize;
                    }),
                  ),
                  if (_day case final selected?)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: InputChip(
                        label: Text(Fmt.date(Fmt.apiDate(selected)) ?? ''),
                        onDeleted: () => setState(() {
                          _day = null;
                          _visible = _pageSize;
                        }),
                      ),
                    ),
                  const SizedBox(height: 10),
                  if (error != null) ...[
                    _HistoryState(
                      icon: Icons.cloud_off_rounded,
                      heading: 'Attendance could not load',
                      message: error,
                      onRetry: _reload,
                    ),
                    if (history.isNotEmpty) const SizedBox(height: 12),
                  ] else if (records == null)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (records.isEmpty) ...[
                      const SizedBox(height: 6),
                      const _EmptyAttendancePoster(),
                    ] else if (history.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 18),
                        child: Text(
                          'No records match these filters.',
                          style: _caption,
                          textAlign: TextAlign.center,
                        ),
                      ),
                  for (final item in history.take(_visible))
                    _AttendanceHistoryCard(
                      item: item,
                      onTap: () => _open(item),
                    ),
                  if (history.length > _visible)
                    TextButton(
                      onPressed: () => setState(() => _visible += _pageSize),
                      child: const Text('Load more'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _heading = TextStyle(
  color: AppColors.text,
  fontSize: 17,
  fontWeight: FontWeight.w700,
);
const _caption = TextStyle(color: AppColors.textMuted, fontSize: 12);

DateTime? _dateOf(AttendanceModel item) =>
    DateTime.tryParse(item.attendanceDate);
bool _sameMonth(DateTime? a, DateTime b) =>
    a != null && a.year == b.year && a.month == b.month;
bool _sameDay(DateTime? a, DateTime b) =>
    a != null && _sameMonth(a, b) && a.day == b.day;
bool _hasTime(String? value) => value != null && value.trim().isNotEmpty;
bool _isOpen(AttendanceModel item) =>
    _hasTime(item.checkIn) && !_hasTime(item.checkOut);

String _time(BuildContext context, String? raw) {
  if (!_hasTime(raw)) return '—';
  final value = raw!.trim();
  final dateTime = DateTime.tryParse(value);
  if (dateTime != null) {
    return TimeOfDay.fromDateTime(dateTime.toLocal()).format(context);
  }
  final clock = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(value);
  if (clock == null) return value;
  final hour = int.parse(clock.group(1)!);
  final minute = int.parse(clock.group(2)!);
  if (hour > 23 || minute > 59) return value;
  return TimeOfDay(hour: hour, minute: minute).format(context);
}

String _duration(double? value) {
  if (value == null || !value.isFinite || value < 0) return '—';
  final minutes = (value * 60).round();
  return '${minutes ~/ 60}h ${Fmt.two(minutes % 60)}m';
}

String _statusOf(AttendanceModel item) {
  final value = item.status?.trim().toUpperCase() ?? '';
  return switch (value) {
    'OFF' => 'WEEKLY_OFF',
    _ => value,
  };
}

int _dayStatusPriority(String? value) => switch (value) {
  'PRESENT' => 7,
  'HALF_DAY' => 6,
  'LEAVE' => 5,
  'ABSENT' => 4,
  'HOLIDAY' => 3,
  'WEEKLY_OFF' => 2,
  null || '' => 0,
  _ => 1,
};

Color _statusTone(String? value) => switch (value) {
  'PRESENT' => const Color(0xFF325651),
  'ABSENT' => const Color(0xFF875056),
  'HALF_DAY' => const Color(0xFF63512D),
  'LEAVE' => const Color(0xFF4F847D),
  'WEEKLY_OFF' => const Color(0xFF707B7A),
  'HOLIDAY' => const Color(0xFF775E94),
  _ => AppColors.primaryDark,
};

BoxDecoration _panel({bool raised = false}) => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(16),
  border: Border.all(color: raised ? Colors.white : AppColors.tonalBorder),
  boxShadow: [
    const BoxShadow(
      color: Color(0x190D726A),
      blurRadius: 13,
      offset: Offset(0, 4),
    ),
    if (raised) const BoxShadow(color: AppColors.primary, offset: Offset(0, 4)),
  ],
);

class _TodayCard extends StatelessWidget {
  const _TodayCard({
    required this.now,
    required this.record,
    required this.ready,
    required this.unavailable,
    required this.active,
    required this.completed,
    required this.working,
    this.onAction,
    this.onNewCheckIn,
  });

  final DateTime now;
  final AttendanceModel? record;
  final bool ready, unavailable, active, completed, working;
  final VoidCallback? onAction;
  final VoidCallback? onNewCheckIn;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final status = !ready
        ? (unavailable ? 'Unavailable' : 'Loading...')
        : completed
            ? 'Checked Out'
            : active
                ? 'Checked In'
                : 'Not Checked In';
    final action = completed ? 'Completed' : active ? 'Check Out' : 'Check In';
    final done = active || completed;
    final checkIn = record?.checkIn;
    final sparkle = Icon(Icons.auto_awesome_rounded,
        color: AppColors.primaryLight.withValues(alpha: 0.7), size: 18);

    Widget metric(IconData icon, String value, String label, Color color) =>
        Expanded(
          child: Row(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleSmall),
                    Text(label, style: t.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              SizedBox(
                width: 190,
                height: 150,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(left: 6, top: 18, child: sparkle),
                    Positioned(right: 10, top: 4, child: sparkle),
                    Positioned(right: 0, bottom: 34, child: sparkle),
                    Positioned(left: 18, bottom: 16, child: sparkle),
                    Container(
                      width: 140,
                      height: 140,
                      decoration: const BoxDecoration(
                        color: AppColors.tonal,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        width: 116,
                        height: 116,
                        decoration: BoxDecoration(
                          color: done ? AppColors.primary : Colors.white,
                          shape: BoxShape.circle,
                          border: done
                              ? null
                              : Border.all(
                                  color: AppColors.primary, width: 3),
                          boxShadow: AppColors.heroShadow,
                        ),
                        child: Icon(
                          completed
                              ? Icons.task_alt_rounded
                              : active
                                  ? Icons.check_rounded
                                  : Icons.fingerprint_rounded,
                          color: done ? Colors.white : AppColors.primary,
                          size: 72,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(status,
                  style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
              if (_hasTime(checkIn)) ...[
                const SizedBox(height: 2),
                Text(_time(context, checkIn),
                    style: t.titleMedium?.copyWith(color: AppColors.text)),
              ],
              const SizedBox(height: 2),
              Text(Fmt.date(Fmt.apiDate(now)) ?? '',
                  style: t.bodyMedium?.copyWith(color: AppColors.textMuted)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Today's Summary", style: t.titleMedium),
              const SizedBox(height: 12),
              Row(
                children: [
                  metric(
                      Icons.schedule_rounded,
                      _duration(double.tryParse(record?.workingHours ?? '')),
                      'Working Hours',
                      AppColors.primaryDeep),
                  metric(
                      Icons.check_circle_rounded,
                      record == null ? 'Not started' : Fmt.label(_statusOf(record!)),
                      'Status',
                      done ? AppColors.success : AppColors.textSubtle),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  metric(Icons.login_rounded, _time(context, record?.checkIn),
                      'Check In', AppColors.primary),
                  metric(Icons.logout_rounded, _time(context, record?.checkOut),
                      'Check Out', AppColors.primary),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(54),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14)),
            textStyle:
                const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          onPressed: working ? null : onAction,
          icon: working
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.2, color: Colors.white),
                )
              : Icon(completed
                  ? Icons.task_alt_rounded
                  : active
                      ? Icons.logout_rounded
                      : Icons.login_rounded),
          label: Text(action),
        ),
        if (onNewCheckIn != null)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: onNewCheckIn,
              child: const Text('Check in again'),
            ),
          ),
      ],
    );
  }
}

class _MonthlyOverview extends StatelessWidget {
  const _MonthlyOverview({
    required this.month,
    required this.days,
    required this.hours,
    required this.available,
  });
  final DateTime month;
  final Map<int, String> days;
  final double hours;
  final bool available;

  @override
  Widget build(BuildContext context) {
    String count(String status) =>
        available ? '${days.values.where((value) => value == status).length}' : '—';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          const _OverviewIcon(Icons.bar_chart_rounded),
          const SizedBox(width: 7),
          const Expanded(child: Text('Monthly Overview', style: _heading)),
          Flexible(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: _Pill(
                icon: Icons.fiber_manual_record,
                label: MaterialLocalizations.of(context).formatMonthYear(month),
                tone: AppColors.primaryDark,
              ),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: _OverviewTile(
            'Present Days', count('PRESENT'), Icons.check_rounded, const Color(0xFF44857C),
          )),
          const SizedBox(width: 8),
          Expanded(child: _OverviewTile(
            'Absent Days', count('ABSENT'), Icons.close_rounded, const Color(0xFFBA7979),
          )),
        ]),
        const SizedBox(height: 8),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: _OverviewTile(
            'Half Days', count('HALF_DAY'), Icons.timelapse_rounded, const Color(0xFFAC8B54),
          )),
          const SizedBox(width: 8),
          Expanded(child: _OverviewTile(
            'Working Hours', available ? _duration(hours) : '—',
            Icons.schedule_rounded, AppColors.primary,
          )),
        ]),
      ],
    );
  }
}

class _OverviewTile extends StatelessWidget {
  const _OverviewTile(this.title, this.value, this.icon, this.tone);
  final String title, value;
  final IconData icon;
  final Color tone;

  @override
  Widget build(BuildContext context) => Container(
    height: 76,
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Colors.white, Color.lerp(Colors.white, tone, .09)!],
      ),
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: Color.lerp(Colors.white, tone, .25)!),
      boxShadow: [
        BoxShadow(color: tone.withValues(alpha: .32), offset: const Offset(0, 3)),
        BoxShadow(color: tone.withValues(alpha: .12), blurRadius: 9, offset: const Offset(0, 5)),
      ],
    ),
    child: Row(children: [
      PhysicalShape(
        clipper: const _AttendanceHexagon(),
        color: tone, elevation: 3, shadowColor: tone,
        child: _Hex(size: 34, color: tone,
            child: Icon(icon, size: 19, color: Colors.white)),
      ),
      const SizedBox(width: 8),
      Expanded(child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
              child: Text(title, style: _caption.copyWith(fontSize: 13, fontWeight: FontWeight.w600), maxLines: 1)),
          const SizedBox(height: 3),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
              child: Text(value, style: _heading.copyWith(fontSize: 22, fontWeight: FontWeight.w800))),
        ],
      )),
    ]),
  );
}

class _OverviewIcon extends StatelessWidget {
  const _OverviewIcon(this.icon);
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    width: 29, height: 29,
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Colors.white, Color(0xFFEAE5F1)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(9),
      border: Border.all(color: Colors.white),
    ),
    child: Icon(icon, color: AppColors.primary, size: 19),
  );
}

class _AttendanceCalendar extends StatelessWidget {
  const _AttendanceCalendar({
    required this.month,
    required this.today,
    required this.selected,
    required this.byDay,
    required this.onMonth,
    required this.onDay,
  });
  final DateTime month, today;
  final DateTime? selected;
  final Map<int, String> byDay;
  final ValueChanged<int> onMonth;
  final ValueChanged<DateTime> onDay;

  @override
  Widget build(BuildContext context) {
    final local = MaterialLocalizations.of(context);
    final weekdays = local.narrowWeekdays;
    final lead = month.weekday - DateTime.monday;
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final rows = (lead + days + 6) ~/ 7;
    final legend = <String, String>{
      'PRESENT': 'Present',
      'ABSENT': 'Absent',
      'HALF_DAY': 'Half Day',
      'LEAVE': 'Leave',
      if (byDay.containsValue('WEEKLY_OFF')) 'WEEKLY_OFF': 'Off',
      if (byDay.containsValue('HOLIDAY')) 'HOLIDAY': 'Holiday',
    };

    return Container(
      decoration: _panel().copyWith(
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white, Color(0xFFF9F7FB)]),
        boxShadow: const [BoxShadow(color: Color(0xFFDED7EA), offset: Offset(0, 3)), BoxShadow(color: Color(0x190D726A), blurRadius: 12, offset: Offset(0, 5))],
      ),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      child: Column(children: [
        Row(children: [
          const _OverviewIcon(Icons.calendar_month_rounded),
          const SizedBox(width: 6),
          Expanded(child: Text(local.formatMonthYear(month), style: _heading)),
          _monthButton('Previous month', Icons.chevron_left_rounded, -1),
          const SizedBox(width: 8),
          _monthButton('Next month', Icons.chevron_right_rounded, 1),
        ]),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(color: const Color(0xFFEEF8F6), borderRadius: BorderRadius.circular(8)),
          child: Row(children: [
            for (var i = 0; i < 7; i++)
              Expanded(child: Center(child: Text(weekdays[(i + 1) % 7], style: _caption.copyWith(color: AppColors.primaryDark, fontWeight: FontWeight.w600)))),
          ]),
        ),
        const SizedBox(height: 4),
        for (var row = 0; row < rows; row++)
          Row(children: [
            for (var col = 0; col < 7; col++)
              Expanded(child: _dayCell(context, row * 7 + col - lead + 1, days)),
          ]),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 5),
          decoration: BoxDecoration(color: const Color(0xFFEEF8F6), borderRadius: BorderRadius.circular(10)),
          child: Wrap(
            alignment: WrapAlignment.spaceEvenly,
            spacing: 7,
            runSpacing: 6,
            children: [
              for (final entry in legend.entries)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _statusTone(entry.key),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(entry.value, style: _caption.copyWith(fontSize: 12)),
                ]),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _monthButton(String tooltip, IconData icon, int delta) => Tooltip(
    message: tr(tooltip),
    child: Material(
      color: Colors.transparent,
      child: Ink(
        width: 36, height: 36,
        decoration: const BoxDecoration(shape: BoxShape.circle, gradient: _violetGradient),
        child: InkWell(customBorder: const CircleBorder(), onTap: () => onMonth(delta),
            child: Icon(icon, color: Colors.white, size: 22)),
      ),
    ),
  );

  Widget _dayCell(BuildContext context, int day, int days) {
    if (day < 1 || day > days) return const SizedBox(height: 40);
    final date = DateTime(month.year, month.month, day);
    final active = _sameDay(selected, date);
    final current = _sameDay(today, date);
    final status = byDay[day];
    final radius = BorderRadius.circular(30);
    final dateLabel = MaterialLocalizations.of(context).formatFullDate(date);

    return Semantics(
      button: true,
      selected: active,
      label: tr(status == null ? dateLabel : '$dateLabel, ${Fmt.label(status)}'),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: () => onDay(date),
            child: ExcludeSemantics(
              child: Container(
                constraints: const BoxConstraints(minHeight: 36),
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: active ? _violetGradient : null,
                  color: active ? null : current ? const Color(0xFFEEF8F6) : status != null && status != 'PRESENT' ? _statusTone(status).withValues(alpha: .08) : Colors.transparent,
                  border: active ? Border.all(color: Colors.white, width: 1.5) : current ? Border.all(color: AppColors.primary) : null,
                  boxShadow: active ? const [BoxShadow(color: Color(0x402BAE9F), blurRadius: 6, offset: Offset(0, 3))] : null,
                ),
                alignment: Alignment.center,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('$day', style: TextStyle(
                    color: active ? Colors.white : AppColors.text,
                    fontSize: 12, fontWeight: FontWeight.w600,
                  )),
                  const SizedBox(height: 2),
                  _Dot(status == null ? Colors.transparent
                      : active ? Colors.white : _statusTone(status)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

IconData _historyStatusIcon(String status) => switch (status) {
  'PRESENT' => Icons.check_circle_rounded,
  'HALF_DAY' => Icons.timelapse_rounded,
  'ABSENT' => Icons.cancel_rounded,
  'LEAVE' => Icons.calendar_today_rounded,
  '' => Icons.grid_view_rounded,
  _ => Icons.event_note_rounded,
};

class _HistoryFilters extends StatefulWidget {
  const _HistoryFilters({
    required this.months,
    required this.selectedMonth,
    required this.statuses,
    required this.selectedStatus,
    required this.onMonth,
    required this.onStatus,
    required this.onRefresh,
  });

  final List<DateTime> months;
  final DateTime? selectedMonth;
  final Map<String, String> statuses;
  final String selectedStatus;
  final ValueChanged<DateTime?> onMonth;
  final ValueChanged<String> onStatus;
  final Future<void> Function() onRefresh;

  @override
  State<_HistoryFilters> createState() => _HistoryFiltersState();
}

class _HistoryFiltersState extends State<_HistoryFilters> {
  bool _refreshing = false;

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try { await widget.onRefresh(); }
    finally { if (mounted) setState(() => _refreshing = false); }
  }

  @override
  Widget build(BuildContext context) {
    final local = MaterialLocalizations.of(context);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: DecoratedBox(
                decoration: _panel(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<DateTime>(
                      isExpanded: true,
                      value: widget.selectedMonth,
                      hint: const Text('All months'),
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppColors.primaryDark,
                      ),
                      onChanged: widget.onMonth,
                      items: [
                        const DropdownMenuItem<DateTime>(
                          child: Text('All months'),
                        ),
                        for (final month in widget.months)
                          DropdownMenuItem(
                            value: month,
                            child: Text(
                              local.formatMonthYear(month),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFF4F0F8),
                border: Border.fromBorderSide(BorderSide(color: Color(0xFFBBA9D0))),
                boxShadow: [BoxShadow(color: Color(0xFFBFE2DD), offset: Offset(0, 4))],
              ),
              child: IconButton(
                tooltip: tr('Refresh records'),
                onPressed: _refreshing ? null : _refresh,
                icon: _refreshing ? const SizedBox(width: 21, height: 21, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.refresh_rounded, color: AppColors.primary, size: 25),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Material(
          color: const Color(0xFFF5F2F8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
            side: const BorderSide(color: AppColors.tonalBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            children: [
              for (final entry in widget.statuses.entries)
                Expanded(
                  child: _HistoryFilter(
                    status: entry.key,
                    label: entry.value,
                    selected: entry.key == widget.selectedStatus,
                    onTap: () => widget.onStatus(entry.key),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HistoryFilter extends StatelessWidget {
  const _HistoryFilter({
    required this.status,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String status, label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(3, 5, 3, 3),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _historyStatusIcon(status),
                  size: 15,
                  color: selected ? AppColors.primary : _statusTone(status),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: selected ? AppColors.primaryDark : AppColors.text,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: selected ? 18 : 0,
                  height: 2,
                  decoration: BoxDecoration(
                    gradient: _violetGradient,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AttendanceHistoryCard extends StatelessWidget {
  const _AttendanceHistoryCard({required this.item, required this.onTap});

  final AttendanceModel item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final date = _dateOf(item);
    final status = _statusOf(item);
    final tone = _statusTone(status);
    final local = MaterialLocalizations.of(context);
    final radius = BorderRadius.circular(19);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFDFCFE), Color(0xFFE8E1F0)],
        ),
        borderRadius: radius,
        border: Border.all(color: const Color(0xFFB9A8CA), width: 1.5),
        boxShadow: const [
          BoxShadow(color: Color(0xFFD7CDE1), offset: Offset(0, 4)),
          BoxShadow(color: Color(0x1870588E), blurRadius: 10, offset: Offset(0, 5)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    gradient: _violetGradient,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(children: [
                      const Positioned.fill(child: CustomPaint(painter: _AttendanceHeaderShine())),
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: SizedBox(width: double.infinity, child: Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            Row(mainAxisSize: MainAxisSize.min, children: [
                              Container(
                                width: 32, height: 34,
                                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(9)),
                                child: const Icon(Icons.calendar_month_outlined, color: Colors.white, size: 21),
                              ),
                              const SizedBox(width: 7),
                              Flexible(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                                Text(date == null ? item.attendanceDate : local.formatMediumDate(date),
                                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
                                if (date != null) Text(const ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'][date.weekday - 1],
                                    style: const TextStyle(color: Color(0xFFEBE4F3), fontSize: 11)),
                              ])),
                            ]),
                            if (status.isNotEmpty)
                              _Pill(label: Fmt.label(status), tone: tone, background: Color.alphaBlend(tone.withValues(alpha: .12), Colors.white), icon: _historyStatusIcon(status)),
                          ],
                        )),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 12),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _HistoryMetric(icon: Icons.login_rounded, label: 'Check In', value: _time(context, item.checkIn)),
                  const SizedBox(width: 5),
                  _HistoryMetric(icon: Icons.logout_rounded, label: 'Check Out', value: _time(context, item.checkOut)),
                  const SizedBox(width: 5),
                  _HistoryMetric(icon: Icons.schedule_rounded, label: 'Work Hours', value: _duration(double.tryParse(item.workingHours))),
                ]),
                const SizedBox(height: 3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AttendanceHeaderShine extends CustomPainter {
  const _AttendanceHeaderShine();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: .12);
    for (final offset in [0.0, 30.0]) {
      final x = size.width * .57 + offset;
      canvas.drawPath(Path()..moveTo(x, 0)..lineTo(x + 18, 0)
        ..lineTo(x + 18 - size.height, size.height)
        ..lineTo(x - size.height, size.height)..close(), paint);
    }
  }
  @override
  bool shouldRepaint(covariant _AttendanceHeaderShine oldDelegate) => false;
}

class _HistoryMetric extends StatelessWidget {
  const _HistoryMetric({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label, value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Stack(
      alignment: Alignment.topCenter,
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.fromLTRB(3, 18, 3, 9),
          decoration: BoxDecoration(
            color: const Color(0xFFFCFDFD),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFD1C6DC)),
            boxShadow: const [BoxShadow(color: Color(0x55CDC2D9), offset: Offset(0, 3))],
          ),
          child: Column(children: [
            Text(label, textAlign: TextAlign.center, style: _caption.copyWith(fontSize: 10)),
            const SizedBox(height: 5),
            Text(value, textAlign: TextAlign.center, style: _heading.copyWith(fontSize: 13, color: AppColors.primaryDark)),
          ]),
        ),
        Container(
          width: 27, height: 27,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFE8E1F0),
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: Icon(icon, size: 15, color: AppColors.primaryDark),
        ),
      ],
    ),
  );
}

class _EmptyAttendancePoster extends StatelessWidget {
  const _EmptyAttendancePoster();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _panel().copyWith(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFC7BCD7), width: 1.25),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2270588E),
            blurRadius: 9,
            offset: Offset(0, 3),
          ),
        ],
        gradient: const LinearGradient(
          colors: [Color(0xFFFCFAFD), Color(0xFFF0ECF4)],
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: CustomPaint(
          painter: const _MetricWave(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 14, 14),
            child: Row(
              children: [
                const ExcludeSemantics(
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: CustomPaint(painter: _EmptyAttendanceArt()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    decoration: const BoxDecoration(
                      border: BorderDirectional(
                        start: BorderSide(color: AppColors.tonalBorder),
                      ),
                    ),
                    padding: const EdgeInsetsDirectional.only(start: 10),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('No Attendance Records', style: _heading),
                        SizedBox(height: 4),
                        Text('Your attendance records will appear here.', style: _caption),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyAttendanceArt extends CustomPainter {
  const _EmptyAttendanceArt();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 64, size.height / 64);
    final paint = Paint();
    final sheet = RRect.fromRectAndRadius(
      const Rect.fromLTWH(7, 12, 42, 39),
      const Radius.circular(8),
    );
    canvas.drawShadow(Path()..addRRect(sheet), AppColors.primaryDark, 5, true);
    canvas.drawRRect(sheet.shift(const Offset(0, 2)), paint..color = const Color(0xFFE2D9EE));
    canvas.drawRRect(sheet, paint..color = Colors.white);
    canvas.save();
    canvas.clipRRect(sheet);
    const header = Rect.fromLTWH(7, 12, 42, 14);
    canvas.drawRect(header, paint..shader = _violetGradient.createShader(header));
    paint.shader = null;
    canvas.restore();
    paint.strokeCap = StrokeCap.round;
    for (final x in const [19.0, 37.0]) {
      canvas.drawLine(
        Offset(x, 9), Offset(x, 18),
        paint..color = const Color(0xFFE9E1F2)..strokeWidth = 4,
      );
    }
    paint.color = const Color(0xFFEAE4F1);
    for (final x in const [16.0, 27.0, 38.0]) {
      for (final y in const [33.0, 42.0]) {
        canvas.drawCircle(Offset(x, y), 3, paint);
      }
    }
    final handle = paint..color = AppColors.primaryDark..strokeWidth = 6;
    canvas.drawLine(const Offset(49, 49), const Offset(58, 58), handle);
    const center = Offset(43, 43);
    canvas.drawCircle(center, 10, paint..color = AppColors.primary);
    canvas.drawCircle(center, 6.5, paint..color = const Color(0xFFE6DEF0));
    canvas.drawCircle(const Offset(41, 41), 2, paint..color = Colors.white);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _EmptyAttendanceArt oldDelegate) => false;
}

class _HistoryState extends StatelessWidget {
  const _HistoryState({
    required this.icon,
    required this.heading,
    required this.message,
    this.onRetry,
  });
  final IconData icon;
  final String heading, message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Container(
    decoration: _panel(raised: true),
    padding: const EdgeInsets.all(14),
    child: Column(children: [
      Icon(icon, color: AppColors.primary, size: 34),
      const SizedBox(height: 5),
      Text(heading, style: _heading, textAlign: TextAlign.center),
      const SizedBox(height: 3),
      Text(message, style: _caption, textAlign: TextAlign.center),
      if (onRetry != null)
        TextButton(onPressed: onRetry, child: const Text('Try again')),
    ]),
  );
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.tone, this.background, this.icon});
  final String label;
  final Color tone;
  final Color? background;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: background ?? tone.withValues(alpha: .10),
      borderRadius: BorderRadius.circular(30),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      if (icon case final symbol?) ...[
        Icon(symbol, size: 13, color: tone),
        const SizedBox(width: 4),
      ],
      Flexible(child: Text(label, style: TextStyle(
        color: tone, fontSize: 11, fontWeight: FontWeight.w700,
      ))),
    ]),
  );
}

class _Dot extends StatelessWidget {
  const _Dot(this.color);
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: 6,
    height: 6,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class _RecordsCount extends StatelessWidget {
  const _RecordsCount({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final label = count == 1 ? 'Record' : 'Records';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF5F1F8), Color(0xFFE5DEED)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.tonalBorder),
        boxShadow: const [
          BoxShadow(color: Color(0x2270588E), blurRadius: 5, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.event_available_rounded,
            size: 12,
            color: AppColors.primaryDark,
          ),
          const SizedBox(width: 3),
          Text(
            '$count $label',
            style: _caption.copyWith(
              fontSize: 11,
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _Hex extends StatelessWidget {
  const _Hex({required this.size, required this.color, required this.child});
  final double size;
  final Color color;
  final Widget child;
  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: const _AttendanceHexagon(),
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color.lerp(color, Colors.white, .17)!, color],
      )),
      child: child,
    ),
  );
}

class _AttendanceHexagon extends CustomClipper<Path> {
  const _AttendanceHexagon();
  @override
  Path getClip(Size size) => Path()
    ..moveTo(size.width * .5, 0)
    ..lineTo(size.width * .95, size.height * .25)
    ..lineTo(size.width * .95, size.height * .75)
    ..lineTo(size.width * .5, size.height)
    ..lineTo(size.width * .05, size.height * .75)
    ..lineTo(size.width * .05, size.height * .25)
    ..close();
  @override
  bool shouldReclip(covariant _AttendanceHexagon oldClipper) => false;
}

class _MetricWave extends CustomPainter {
  const _MetricWave({this.light = false});
  final bool light;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Path()..moveTo(0, h * .82)..cubicTo(w * .35, h * .42, w * .55, h * 1.15, w, h * .66)..lineTo(w,h)..lineTo(0,h)..close();
    canvas.drawPath(p, Paint()..color = light ? const Color(0x33FFFFFF) : const Color(0x667DD1C7));
    canvas.drawPath(Path()..moveTo(0,h*.82)..cubicTo(w*.35,h*.42,w*.55,h*1.15,w,h*.66), Paint()..color=Colors.white.withOpacity(.8)..style=PaintingStyle.stroke..strokeWidth=1);
  }
  @override
  bool shouldRepaint(covariant _MetricWave oldDelegate) => oldDelegate.light != light;
}
