import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/attendance/attendance_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../utils/json.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import '../../widgets/loaders/state_views.dart';
import '../../widgets/tables/resource_config.dart';
import '../shared/attendance_resources.dart';
import '../shared/context_ext.dart';
import '../../widgets/tables/resource_detail.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/common/filter_pill.dart';

const _purple = Color(0xFF326370);
const _dark = Color(0xFF22414B);
const _lavender = Color(0xFFC9D9DD);
const _gradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF396C77), _purple, _dark],
);

class AdminAttendanceScreen extends StatefulWidget {
  const AdminAttendanceScreen({super.key});

  @override
  State<AdminAttendanceScreen> createState() =>
      _AdminAttendanceScreenState();
}

class _AdminAttendanceScreenState extends State<AdminAttendanceScreen> {
  static const int _pageSize = 100;

  late final ResourceConfig<AttendanceModel> _config;
  final TextEditingController _search = TextEditingController();

  late Loader<AttendanceModel> _loader;
  String? _filter;
  DateTime? _selectedDate;
  DateTime? _selectedMonth;
  Object? _selectedCaretaker;
  int? _total;
  List<AttendanceModel>? _items;
  String? _error;
  int _visible = _pageSize;
  int _request = 0;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _config = attendanceConfig(context);
      _loader = _config.load;
      _reload();
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final request = ++_request;
    setState(() {
      _items = null;
      _error = null;
      _total = null;
    });

    try {
      final items = await _loader();
      if (!mounted || request != _request) return;
      setState(() {
        _items = items;
        _total = items.length;
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = error is ApiException
            ? error.message
            : 'Something went wrong.';
      });
    }
  }

  List<AttendanceModel>? get _filtered {
    final items = _items;
    if (items == null) return null;

    final query = _search.text.trim().toLowerCase();
    if (query.isEmpty) return items;

    return items.where((item) {
      final text = <String>[
        '${item.id}',
        _config.titleOf(item),
        _config.subtitleOf?.call(item) ?? '',
        Fmt.label(_config.statusOf?.call(item)),
        for (final field in _config.fields) field.value(item) ?? '',
      ].join(' ').toLowerCase();
      return text.contains(query);
    }).toList();
  }

  Future<void> _open(AttendanceModel item) async {
    var changed = false;
    try {
      changed = await _config.onOpen?.call(item) ?? false;
    } catch (_) {
      // The detail screen can still be opened.
    }
    if (!mounted) return;

    final acted = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ResourceDetailScreen<AttendanceModel>(config: _config, item: item),
      ),
    );

    if (mounted && (changed || acted == true)) {
      await _reload();
    }
  }

  Future<void> _applyFilter(ListFilter<AttendanceModel> filter) async {
    Loader<AttendanceModel>? loader;
    DateTime? selectedDate;
    DateTime? selectedMonth;
    Object? selectedCaretaker;
    if (filter.label == 'Date') {
      final api = context.services.attendance;
      final date = await showDialog<DateTime>(
        context: context,
        builder: (_) => _AttendanceDateDialog(
          initialDate: _selectedDate,
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        ),
      );
      if (date == null) return;
      selectedDate = date;
      final value = Fmt.apiDate(date);
      loader = () => api.byDate(value);
    } else if (filter.label == 'Month') {
      final api = context.services.attendance;
      final month = await showDialog<DateTime>(
        context: context,
        builder: (_) => _AttendanceMonthDialog(initialMonth: _selectedMonth),
      );
      if (month == null) return;
      selectedMonth = month;
      loader = () => api.monthly(month.year, month.month);
    } else if (filter.label == 'Caretaker') {
      final api = context.services.attendance;
      final lookup = context.lookup;
      final caretaker = await showDialog<Object>(
        context: context,
        builder: (_) => _AttendanceCaretakerDialog(
          initialSelection: _selectedCaretaker,
          loadOptions: () => lookup.caretakerUsers(<String, dynamic>{}),
        ),
      );
      if (caretaker == null || !mounted) return;
      selectedCaretaker = caretaker;
      loader = () => api.byCaretaker(asInt(caretaker));
    } else {
      loader = await filter.pick(context);
    }
    if (!mounted || loader == null) return;
    setState(() {
      _loader = loader!;
      _selectedDate = selectedDate;
      _selectedMonth = selectedMonth;
      _selectedCaretaker = selectedCaretaker;
      _filter = filter.label;
      _visible = _pageSize;
      _total = null;
    });
    await _reload();
  }

  void _clearFilter() {
    setState(() {
      _loader = _config.load;
      _filter = null;
      _selectedDate = null;
      _selectedMonth = null;
      _selectedCaretaker = null;
      _visible = _pageSize;
      _total = null;
    });
    _reload();
  }

  String _filterLabel(BuildContext context, String label) {
    final localizations = MaterialLocalizations.of(context);
    if (label == 'Date' && _selectedDate != null) {
      return localizations.formatCompactDate(_selectedDate!);
    }
    if (label == 'Month' && _selectedMonth != null) {
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${months[_selectedMonth!.month - 1]} ${_selectedMonth!.year}';
    }
    return label;
  }

  Widget _header(int? count) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _AttendanceHero(total: _total),
        const SizedBox(height: 12),
        SearchFilterBar(
          controller: _search, hintText: 'Search attendance…',
          onChanged: (_) => setState(() => _visible = _pageSize), onRefresh: _reload,
          options: [
          if (_config.filters.isNotEmpty) SearchFilterOption(label: 'All', selected: _filter == null, onTap: _clearFilter),
          for (final filter in _config.filters)
            SearchFilterOption(label: filter.label, activeLabel: _filterLabel(context, filter.label), selected: _filter == filter.label, onTap: () => _applyFilter(filter)),
          ],
        ),
        const SizedBox(height: 12),
        _AttendanceSection(
          title: _search.text.trim().isEmpty
              ? 'Attendance records'
              : 'Matching Attendance',
          count: count,
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = _filtered;
    final shown = all?.take(_visible).toList() ?? <AttendanceModel>[];
    final more = all != null && all.length > shown.length;
    final Widget? state;

    if (_error != null) {
      state = StateCard(
        icon: Icons.wifi_off_rounded,
        title: '${_config.title} could not load',
        message: _error,
        onAction: _reload,
        isError: true,
      );
    } else if (all == null) {
      state = const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: LoadingView(),
      );
    } else if (all.isEmpty) {
      final searching = _search.text.trim().isNotEmpty;
      state = _AttendanceEmpty(
        title: searching ? 'No matching attendance records.' : _config.emptyMessage,
        message: searching
            ? 'Try changing your search text.'
            : 'Attendance records will appear here.',
        onRefresh: _reload,
      );
    } else {
      state = null;
    }

    return RefreshIndicator(
      color: _purple,
      onRefresh: _reload,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: 1 + (state != null ? 1 : shown.length + (more ? 1 : 0)),
        itemBuilder: (context, index) {
          if (index == 0) return _header(all?.length);
          if (state != null) return state;
          if (index <= shown.length) {
            final item = shown[index - 1];
            return Padding(
              padding: const EdgeInsets.only(bottom: 13),
              child: _AttendanceRecord(
                item: item,
                onTap: () => _open(item),
              ),
            );
          }
          return FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.tonal,
              foregroundColor: AppColors.primary,
            ),
            onPressed: () => setState(() => _visible += _pageSize),
            child: const Text('Load more'),
          );
        },
      ),
    );
  }
}

class _AttendanceSection extends StatelessWidget {
  const _AttendanceSection({required this.title, required this.count});

  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFF99B5BC)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: Container(
              width: 5,
              decoration: const BoxDecoration(
                gradient: _gradient,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 8, 8, 8),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: _lavender,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.event_available_outlined,
                    color: _purple,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFFEBF0F1),
                          Color(0xFFB7CBD0),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white),
                    ),
                    child: Text(
                      count == 1 ? '1 record' : '$count records',
                      style: const TextStyle(
                        color: _dark,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GradientIconButton extends StatelessWidget {
  const _GradientIconButton({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(gradient: _gradient, borderRadius: BorderRadius.circular(11)),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon, color: Colors.white, size: 21),
      ),
    );
  }
}

class _AttendanceFilter extends StatelessWidget {
  const _AttendanceFilter({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilterPill(
      label: label,
      icon: icon,
      selected: selected,
      onTap: onTap,
      margin: EdgeInsets.zero,
    );
  }
}

// The angled panel is decorative and does not intercept gestures.
class _AttendanceHero extends StatelessWidget {
  const _AttendanceHero({required this.total});
  final int? total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(2, 2, 2, 6),
      decoration: BoxDecoration(
        gradient: _gradient,
        borderRadius: BorderRadius.circular(21),
        boxShadow: const [
          BoxShadow(color: Color(0x5022414B), blurRadius: 13, offset: Offset(0, 6)),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Colors.white, Color(0xFFDEE7E9)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [
            BoxShadow(color: Color(0x2422414B), blurRadius: 12, offset: Offset(0, 5)),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 65,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(15, 15, 5, 15),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD9E3E6),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text('CARETAKER MANAGEMENT', style: TextStyle(color: _purple, fontSize: 9, fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(height: 12),
                      const FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text('Attendance', style: TextStyle(color: _dark, fontSize: 26, fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(height: 7),
                      const Text('View and manage\nattendance records.', style: TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.35)),
                      const SizedBox(height: 12),
                      Row(children: [
                        Container(width: 52, height: 4, decoration: BoxDecoration(gradient: _gradient, borderRadius: BorderRadius.circular(4))),
                        const SizedBox(width: 4),
                        Container(width: 20, height: 4, decoration: BoxDecoration(color: const Color(0xFF8DACB3), borderRadius: BorderRadius.circular(4))),
                      ]),
                    ],
                  ),
                ),
              ),
              Expanded(
                flex: 35,
                child: ClipPath(
                  clipper: _AngledAttendanceClipper(),
                  child: Container(
                    decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF396C77), _purple, _dark])),
                    padding: const EdgeInsets.fromLTRB(22, 12, 8, 12),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(colors: [Color(0xFFF0F4F5), Color(0xFFADC4CA)], begin: Alignment.topLeft, end: Alignment.bottomRight), border: Border.all(color: Colors.white, width: 2), boxShadow: const [BoxShadow(color: Color(0x661D3740), blurRadius: 6, offset: Offset(0, 4))]),
                          child: const Icon(Icons.event_available_outlined, color: _purple, size: 29),
                        ),
                        const SizedBox(height: 8),
                        FittedBox(fit: BoxFit.scaleDown, child: Text(total?.toString() ?? '—', style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800))),
                        const SizedBox(height: 3),
                        const FittedBox(fit: BoxFit.scaleDown, child: Text('TOTAL RECORDS', style: TextStyle(color: Color(0xFFDAE4E6), fontSize: 9, fontWeight: FontWeight.w600))),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class _AngledAttendanceClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => Path()
    ..moveTo(size.width * .23, 0)
    ..lineTo(size.width, 0)
    ..lineTo(size.width, size.height)
    ..lineTo(size.width * .23, size.height)
    ..lineTo(0, size.height * .5)
    ..close();

  @override
  bool shouldReclip(covariant _AngledAttendanceClipper oldClipper) => false;
}

class _AttendanceEmpty extends StatelessWidget {
  const _AttendanceEmpty({required this.title, required this.message, required this.onRefresh});
  final String title;
  final String message;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFA4BEC4)),
    ),
    child: Row(children: [
      Container(width: 38, height: 38, decoration: BoxDecoration(color: _lavender, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.event_available_outlined, color: _purple, size: 22)),
      const SizedBox(width: 10),
      Expanded(child: Text(title, style: const TextStyle(color: AppColors.text, fontSize: 13, fontWeight: FontWeight.w600))),
      IconButton(onPressed: onRefresh, tooltip: 'Refresh records', icon: const Icon(Icons.refresh_rounded, color: _purple)),
    ]),
  );
}

class _AttendanceRecord extends StatelessWidget {
  const _AttendanceRecord({required this.item, required this.onTap});
  final AttendanceModel item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = item.status;
    final accent = status == null || status.isEmpty ? _purple : AppColors.status(status);
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: accent.withValues(alpha: .25))),
      elevation: 2,
      shadowColor: const Color(0x3022414B),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Container(width: 40, height: 40, decoration: BoxDecoration(gradient: _gradient, borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.event_available_outlined, color: Colors.white, size: 23)),
              const SizedBox(width: 10),
              Expanded(child: Text(Fmt.date(item.attendanceDate) ?? '—', style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 15, letterSpacing: 0))),
              if (status != null && status.isNotEmpty) StatusChip(status),
            ]),
            const SizedBox(height: 10),
            Text(item.caretakerEmail, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _AttendanceValue(label: 'Check in', value: Fmt.dateTime(item.checkIn) ?? '—')),
              const SizedBox(width: 8),
              Expanded(child: _AttendanceValue(label: 'Check out', value: Fmt.dateTime(item.checkOut) ?? '—')),
            ]),
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: Text('${item.workingHours} h', style: const TextStyle(color: AppColors.textMuted, fontSize: 12, letterSpacing: 0))),
              const Text('View details', style: TextStyle(color: _dark, fontWeight: FontWeight.w600, fontSize: 12)),
              const Icon(Icons.chevron_right_rounded, color: _purple, size: 18),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _AttendanceValue extends StatelessWidget {
  const _AttendanceValue({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(color: const Color(0xFFE7EDEE), borderRadius: BorderRadius.circular(9)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
      const SizedBox(height: 4),
      Text(value, style: const TextStyle(color: _dark, fontWeight: FontWeight.w600, fontSize: 12, letterSpacing: 0)),
    ]),
  );
}

class _AttendanceDateDialog extends StatefulWidget {
  const _AttendanceDateDialog({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
  });

  final DateTime? initialDate;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  State<_AttendanceDateDialog> createState() =>
      _AttendanceDateDialogState();
}

class _AttendanceDateDialogState
    extends State<_AttendanceDateDialog> {
  static const _purple = Color(0xFF326370);
  static const _dark = Color(0xFF22414B);
  static const _gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF477782), _purple, _dark],
  );

  late DateTime _selected;
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final now = DateUtils.dateOnly(DateTime.now());
    final initial = widget.initialDate ?? now;
    final bounded = initial.isBefore(widget.firstDate)
        ? widget.firstDate
        : initial.isAfter(widget.lastDate)
        ? widget.lastDate
        : initial;
    _selected = DateUtils.dateOnly(bounded);
    _month = DateTime(bounded.year, bounded.month);
  }

  bool _allowed(DateTime day) =>
      !day.isBefore(DateUtils.dateOnly(widget.firstDate)) &&
          !day.isAfter(DateUtils.dateOnly(widget.lastDate));

  bool _monthAllowed(DateTime month) {
    final last = DateTime(month.year, month.month + 1, 0);
    return !last.isBefore(widget.firstDate) &&
        !month.isAfter(widget.lastDate);
  }

  void _select(DateTime day) {
    if (!_allowed(day)) return;
    setState(() => _selected = day);
  }

  void _moveMonth(int offset) {
    final next = DateTime(_month.year, _month.month + offset);
    if (_monthAllowed(next)) {
      setState(() => _month = next);
    }
  }

  void _apply() {
    Navigator.of(context).pop(_selected);
  }

  Widget _dateBox(String label, DateTime? value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: const Color(0xFF96B3BA)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF31606C),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value == null
                  ? 'Select date'
                  : MaterialLocalizations.of(context).formatFullDate(value),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _dark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _calendar() {
    final labels = MaterialLocalizations.of(context);
    final firstWeekday = labels.firstDayOfWeekIndex;
    final offset = DateUtils.firstDayOffset(
      _month.year,
      _month.month,
      labels,
    );
    final days = DateUtils.getDaysInMonth(_month.year, _month.month);
    final rows = ((offset + days) / 7).ceil();
    final today = DateUtils.dateOnly(DateTime.now());

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFB2C8CD)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed: _monthAllowed(DateTime(_month.year, _month.month - 1))
                    ? () => _moveMonth(-1)
                    : null,
                icon: const Icon(Icons.chevron_left_rounded),
                color: _purple,
              ),
              Expanded(
                child: Text(
                  labels.formatMonthYear(_month),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: AppColors.text,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed: _monthAllowed(DateTime(_month.year, _month.month + 1))
                    ? () => _moveMonth(1)
                    : null,
                icon: const Icon(Icons.chevron_right_rounded),
                color: _purple,
              ),
            ],
          ),
          Row(
            children: [
              for (int i = 0; i < 7; i++)
                Expanded(
                  child: Center(
                    child: Text(
                      labels.narrowWeekdays[(firstWeekday + i) % 7],
                      style: const TextStyle(
                        color: Color(0xFF396C77),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 5),
          for (int row = 0; row < rows; row++)
            Row(
              children: [
                for (int col = 0; col < 7; col++)
                  Expanded(
                    child: _dayCell(row * 7 + col - offset + 1, days, today),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _dayCell(int number, int days, DateTime today) {
    if (number < 1 || number > days) {
      return const SizedBox(height: 39);
    }
    final day = DateTime(_month.year, _month.month, number);
    final enabled = _allowed(day);
    final endpoint = DateUtils.isSameDay(day, _selected);
    final isToday = DateUtils.isSameDay(day, today);

    return Semantics(
      button: true,
      selected: endpoint,
      enabled: enabled,
      label: MaterialLocalizations.of(context).formatFullDate(day),
      child: InkWell(
        onTap: enabled ? () => _select(day) : null,
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: 39,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: endpoint ? _gradient : null,
                  border: isToday && !endpoint
                      ? Border.all(color: _purple)
                      : null,
                ),
                child: Text(
                  '$number',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: endpoint
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: !enabled
                        ? const Color(0xFF83A4AC)
                        : endpoint
                        ? Colors.white
                        : isToday
                        ? _dark
                        : AppColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canApply = _allowed(_selected);
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 390),
        child: Container(
          padding: const EdgeInsets.only(bottom: 5),
          decoration: BoxDecoration(
            gradient: _gradient,
            borderRadius: BorderRadius.circular(23),
            boxShadow: const [
              BoxShadow(
                color: Color(0x55326370),
                blurRadius: 20,
                offset: Offset(0, 7),
              ),
            ],
          ),
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.white, Color(0xFFC3D4D8)],
              ),
              borderRadius: BorderRadius.circular(23),
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            gradient: _gradient,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.calendar_month_rounded,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Select date',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.text,
                                ),
                              ),
                              Text(
                                'Filter attendance records',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded),
                          color: _purple,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _dateBox('Selected Date', _selected),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _calendar(),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _dark,
                              backgroundColor: Colors.white,
                              minimumSize: const Size(0, 44),
                              side: const BorderSide(color: Color(0xFF81A3AB)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: canApply ? _gradient : null,
                              color: canApply ? null : const Color(0xFF2F5D69),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: FilledButton(
                              onPressed: canApply ? _apply : null,
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                disabledBackgroundColor: Colors.transparent,
                                foregroundColor: Colors.white,
                                disabledForegroundColor: const Color(0xFFDCE5E8),
                                minimumSize: const Size(0, 44),
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(11),
                                ),
                              ),
                              child: const Text('Apply'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AttendanceMonthDialog extends StatefulWidget {
  const _AttendanceMonthDialog({this.initialMonth});

  final DateTime? initialMonth;

  @override
  State<_AttendanceMonthDialog> createState() => _AttendanceMonthDialogState();
}

class _AttendanceMonthDialogState extends State<_AttendanceMonthDialog> {
  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  late int _year;
  late int _month;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialMonth ?? DateTime.now();
    _year = initial.year;
    _month = initial.month;
  }

  void _apply() => Navigator.of(context).pop(DateTime(_year, _month));

  Future<void> _pickYear() async {
    final year = await showDialog<int>(
      context: context,
      builder: (_) => _AttendanceYearDialog(initialYear: _year),
    );
    if (mounted && year != null) setState(() => _year = year);
  }

  Widget _yearSelector() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0xFF94B2B9)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Previous year',
            color: _purple,
            onPressed: _year > 1 ? () => setState(() => _year--) : null,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: TextButton(
              onPressed: _pickYear,
              child: Text('$_year', style: const TextStyle(
                color: _dark, fontSize: 19, fontWeight: FontWeight.w800,
              )),
            ),
          ),
          IconButton(
            tooltip: 'Next year',
            color: _purple,
            onPressed: _year < 9999 ? () => setState(() => _year++) : null,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }

  Widget _monthGrid() {
    return LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth < 240 ? 2 : 3;
      final width = (constraints.maxWidth - (columns - 1) * 8) / columns;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (int i = 0; i < _months.length; i++)
            SizedBox(
              width: width,
              child: Semantics(
                selected: _month == i + 1,
                button: true,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(() => _month = i + 1),
                    child: Ink(
                      height: 42,
                      decoration: BoxDecoration(
                        color: _month == i + 1 ? null : Colors.white,
                        gradient: _month == i + 1 ? _gradient : null,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF94B2B9)),
                      ),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(_months[i], style: TextStyle(
                              fontSize: 13,
                              fontWeight: _month == i + 1 ? FontWeight.w700 : FontWeight.w500,
                              color: _month == i + 1 ? Colors.white : _dark,
                            )),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final canApply = _year >= 1 && _year <= 9999;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 390),
        child: Container(
          padding: const EdgeInsets.only(bottom: 5),
          decoration: BoxDecoration(
            gradient: _gradient,
            borderRadius: BorderRadius.circular(23),
            boxShadow: const [
              BoxShadow(
                color: Color(0x55326370),
                blurRadius: 20,
                offset: Offset(0, 7),
              ),
            ],
          ),
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.white, Color(0xFFC3D4D8)],
              ),
              borderRadius: BorderRadius.circular(23),
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            gradient: _gradient,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.calendar_month_rounded,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Select month',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.text,
                                ),
                              ),
                              Text(
                                'Filter attendance by month',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded),
                          color: _purple,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _yearSelector(),
                    const SizedBox(height: 12),
                    _monthGrid(),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _dark,
                              backgroundColor: Colors.white,
                              minimumSize: const Size(0, 44),
                              side: const BorderSide(color: Color(0xFF81A3AB)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: canApply ? _gradient : null,
                              color: canApply ? null : const Color(0xFF2F5D69),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: FilledButton(
                              onPressed: canApply ? _apply : null,
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                disabledBackgroundColor: Colors.transparent,
                                foregroundColor: Colors.white,
                                disabledForegroundColor: const Color(0xFFDCE5E8),
                                minimumSize: const Size(0, 44),
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(11),
                                ),
                              ),
                              child: const Text('Apply'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AttendanceYearDialog extends StatefulWidget {
  const _AttendanceYearDialog({required this.initialYear});
  final int initialYear;

  @override
  State<_AttendanceYearDialog> createState() => _AttendanceYearDialogState();
}

class _AttendanceYearDialogState extends State<_AttendanceYearDialog> {
  late final TextEditingController _controller;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '${widget.initialYear}');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFFE8EEEF),
      title: const Text('Select year'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Year'),
          validator: (value) {
            final year = int.tryParse(value?.trim() ?? '');
            return year == null || year < 1 || year > 9999
                ? 'Enter a valid year' : null;
          },
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        TextButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop(int.parse(_controller.text.trim()));
            }
          },
          child: const Text('Apply'),
        ),
      ],
    );
  }
}

class _AttendanceCaretakerDialog extends StatefulWidget {
  const _AttendanceCaretakerDialog({required this.loadOptions, this.initialSelection});

  final Object? initialSelection;

  final Future<List<Option>> Function() loadOptions;

  @override
  State<_AttendanceCaretakerDialog> createState() => _AttendanceCaretakerDialogState();
}

class _AttendanceCaretakerDialogState extends State<_AttendanceCaretakerDialog> {
  late Future<List<Option>> _options;
  Object? _selected;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _selected = widget.initialSelection;
    _options = Future<List<Option>>.sync(widget.loadOptions);
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(22);
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: SingleChildScrollView(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.only(bottom: 5),
          decoration: BoxDecoration(
            gradient: _gradient,
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: _dark.withValues(alpha: 0.30),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.white, Color(0xFFE7EDEF), Color(0xFFBCCFD3)],
              ),
              borderRadius: radius,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white, width: 1.2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          gradient: _gradient,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.person_outline_rounded,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Filter by caretaker',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppColors.text,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Choose a caretaker to filter',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded, color: _purple),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Caretaker *',
                    style: TextStyle(color: _dark, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 7),
                  FutureBuilder<List<Option>>(
                    future: _options,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Padding(
                          padding: EdgeInsets.all(12),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      if (snapshot.hasError) {
                        return Column(
                          children: [
                            const Text('Could not load caretakers.'),
                            TextButton(
                              onPressed: () => setState(() {
                                _options = Future<List<Option>>.sync(widget.loadOptions);
                              }),
                              child: const Text('Retry'),
                            ),
                          ],
                        );
                      }
                      final options = snapshot.data ?? const <Option>[];
                      final matches = options.where((option) =>
                          option.label.toLowerCase().contains(_query)).toList();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            onChanged: (value) => setState(() {
                              _query = value.trim().toLowerCase();
                            }),
                            decoration: InputDecoration(
                              hintText: 'Search caretaker...',
                              prefixIcon: const Icon(Icons.search_rounded, color: _purple),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (matches.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(12),
                              child: Text('No caretakers found.'),
                            )
                          else
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 180),
                              child: ListView.separated(
                                shrinkWrap: true,
                                itemCount: matches.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 4),
                                itemBuilder: (context, index) {
                                  final option = matches[index];
                                  final selected = _selected == option.value;
                                  return Material(
                                    color: selected ? _lavender : Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(11),
                                      side: BorderSide(
                                        color: selected ? _purple : const Color(0xFFC1D3D8),
                                      ),
                                    ),
                                    child: ListTile(
                                      dense: true,
                                      leading: const Icon(Icons.person_outline, color: _purple),
                                      title: Text(option.label),
                                      trailing: Icon(
                                        selected ? Icons.check_circle : Icons.radio_button_unchecked,
                                        color: _purple,
                                      ),
                                      onTap: () => setState(() => _selected = option.value),
                                    ),
                                  );
                                },
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _dark,
                            backgroundColor: Colors.white,
                            minimumSize: const Size(0, 44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: _selected == null
                                ? const LinearGradient(
                              colors: [Color(0xFF356773), Color(0xFF2C5763)],
                            )
                                : _gradient,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: FilledButton(
                            onPressed: _selected == null
                                ? null
                                : () => Navigator.of(context).pop(_selected),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: Colors.transparent,
                              disabledForegroundColor: const Color(0xFFE7EDEF),
                              elevation: 0,
                              minimumSize: const Size(0, 44),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            child: const Text('Apply'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
