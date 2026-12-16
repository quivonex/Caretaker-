import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/service_tracking/service_tracking_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../utils/constants.dart';
import '../../widgets/loaders/state_views.dart';
import '../../widgets/tables/resource_config.dart';
import '../shared/tracking_resources.dart';
import '../shared/context_ext.dart';
import '../../widgets/tables/resource_detail.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/common/filter_pill.dart';

const _purple = Color(0xFF00807A);
const _dark = Color(0xFF0B4F4B);
const _lavender = Color(0xFFC4E8E5);
const _gradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF009C95), _purple, _dark],
);

class AdminServiceTrackingScreen extends StatefulWidget {
  const AdminServiceTrackingScreen({super.key});

  @override
  State<AdminServiceTrackingScreen> createState() =>
      _AdminServiceTrackingScreenState();
}

class _AdminServiceTrackingScreenState extends State<AdminServiceTrackingScreen> {
  static const int _pageSize = 100;

  late final ResourceConfig<ServiceTrackingModel> _config;
  final TextEditingController _search = TextEditingController();

  late Loader<ServiceTrackingModel> _loader;
  String? _filter;
  DateTime? _selectedDate;
  String? _selectedStatus;
  int? _total;
  List<ServiceTrackingModel>? _items;
  String? _error;
  int _visible = _pageSize;
  int _request = 0;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _config = trackingConfig(context);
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

  List<ServiceTrackingModel>? get _filtered {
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

  Future<void> _open(ServiceTrackingModel item) async {
    var changed = false;
    try {
      changed = await _config.onOpen?.call(item) ?? false;
    } catch (_) {
      // The detail screen can still be opened.
    }
    if (!mounted) return;

    final acted = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ResourceDetailScreen<ServiceTrackingModel>(config: _config, item: item),
      ),
    );

    if (mounted && (changed || acted == true)) {
      await _reload();
    }
  }

  Future<void> _applyFilter(ListFilter<ServiceTrackingModel> filter) async {
    final api = context.services.tracking;
    Loader<ServiceTrackingModel>? loader;
    DateTime? selectedDate;
    String? selectedStatus;
    if (filter.label == 'Service date') {
      final date = await showDialog<DateTime>(
        context: context,
        builder: (_) => _TrackingDateDialog(
          initialDate: _selectedDate,
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        ),
      );
      if (date == null || !mounted) return;
      selectedDate = date;
      loader = () => api.byDate(Fmt.apiDate(date));
    } else if (filter.label == 'Status') {
      final status = await showDialog<String>(
        context: context,
        builder: (_) => _TrackingStatusDialog(selected: _selectedStatus),
      );
      if (status == null || !mounted) return;
      selectedStatus = status;
      loader = () => api.byStatus(status);
    } else {
      loader = await filter.pick(context);
    }
    if (!mounted || loader == null) return;
    final nextLoader = loader;
    setState(() {
      _loader = nextLoader;
      _selectedDate = selectedDate;
      _selectedStatus = selectedStatus;
      _filter = filter.label;
      _visible = _pageSize;
    });
    await _reload();
  }

  void _clearFilter() {
    setState(() {
      _loader = _config.load;
      _filter = null;
      _selectedDate = null;
      _selectedStatus = null;
      _visible = _pageSize;
    });
    _reload();
  }

  String _filterLabel(BuildContext context, String label) {
    if (label == 'Service date' && _selectedDate != null) {
      return MaterialLocalizations.of(context).formatCompactDate(_selectedDate!);
    }
    if (label == 'Status' && _selectedStatus != null) {
      return Fmt.label(_selectedStatus);
    }
    return label;
  }

  Widget _header(int? count) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TrackingHero(total: _total),
        const SizedBox(height: 12),
        SearchFilterBar(
          controller: _search, hintText: 'Search services…',
          onChanged: (_) => setState(() => _visible = _pageSize), onRefresh: _reload,
          options: [
          if (_config.filters.isNotEmpty) SearchFilterOption(label: 'All', selected: _filter == null, onTap: _clearFilter),
          for (final filter in _config.filters)
            SearchFilterOption(label: filter.label, activeLabel: _filterLabel(context, filter.label), selected: _filter == filter.label, onTap: () => _applyFilter(filter)),
          ],
        ),
        const SizedBox(height: 12),
        _TrackingSection(
          title: _search.text.trim().isEmpty
              ? 'Service Tracking'
              : 'Matching Services',
          count: count,
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = _filtered;
    final shown = all?.take(_visible).toList() ?? <ServiceTrackingModel>[];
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
      state = _TrackingEmpty(
        title: searching ? 'No matching service records.' : _config.emptyMessage,
        message: searching
            ? 'Try changing your search text.'
            : 'Service Tracking will appear here.',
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
              child: _TrackingRecord(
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

class _TrackingSection extends StatelessWidget {
  const _TrackingSection({required this.title, required this.count});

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
                    Icons.timeline_rounded,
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
                          Color(0xFFDDF3F1),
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

class _TrackingFilter extends StatelessWidget {
  const _TrackingFilter({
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

// Decorative timeline: not a live progress indicator.
class _TrackingHero extends StatelessWidget {
  const _TrackingHero({required this.total});
  final int? total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(2, 2, 2, 6),
      decoration: BoxDecoration(
        gradient: _gradient,
        borderRadius: BorderRadius.circular(21),
        boxShadow: const [BoxShadow(color: Color(0x500B4F4B), blurRadius: 13, offset: Offset(0, 6))],
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Colors.white, Color(0xFFC0D2D6)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: Row(
          children: [
            const SizedBox(width: 92, height: 116, child: _TrackingTimelineArt()),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('SERVICE ACTIVITY', style: TextStyle(color: _purple, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1)),
                  const SizedBox(height: 7),
                  const FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('Service Tracking', style: TextStyle(color: _dark, fontSize: 25, fontWeight: FontWeight.w800))),
                  const SizedBox(height: 5),
                  const Text('Track service progress', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(11), border: Border.all(color: const Color(0xFF93B1B8))),
                    child: Row(children: [
                      const Expanded(child: Text('Total Services', style: TextStyle(color: _dark, fontSize: 12, fontWeight: FontWeight.w600))),
                      const SizedBox(width: 5),
                      Expanded(child: Align(alignment: Alignment.centerRight, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(total?.toString() ?? '—', style: const TextStyle(color: _dark, fontSize: 25, fontWeight: FontWeight.w800))))),
                    ]),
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

class _TrackingTimelineArt extends StatelessWidget {
  const _TrackingTimelineArt();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.only(bottom: 5),
    decoration: BoxDecoration(color: _dark, borderRadius: BorderRadius.circular(15)),
    child: Container(
      decoration: BoxDecoration(gradient: _gradient, borderRadius: BorderRadius.circular(15), border: Border.all(color: const Color(0xFFA0BAC1))),
      child: CustomPaint(painter: _TrackingTimelinePainter()),
    ),
  );
}

class _TrackingTimelinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width * .24;
    final ys = [size.height * .20, size.height * .50, size.height * .80];
    final paint = Paint()..color = const Color(0xFFC4E8E5)..strokeWidth = 2..strokeCap = StrokeCap.round;
    for (double y = ys.first; y < ys.last; y += 7) {
      canvas.drawLine(Offset(x, y), Offset(x, y + 3), paint);
    }
    for (var i = 0; i < ys.length; i++) {
      final y = ys[i];
      canvas.drawCircle(Offset(x, y), 10, Paint()..color = Colors.white);
      canvas.drawCircle(Offset(x, y), 8, Paint()..color = i == 1 ? const Color(0xFFE7EEEA) : const Color(0xFFC4E8E5));
      final tick = Path()..moveTo(x - 4, y)..lineTo(x - 1, y + 3)..lineTo(x + 5, y - 4);
      canvas.drawPath(tick, Paint()..color = (i == 1 ? const Color(0xFF3B6661) : _purple)..style = PaintingStyle.stroke..strokeWidth = 1.8..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + 17, y - 5, size.width * .40, 5), const Radius.circular(3)), Paint()..color = const Color(0xCCFFFFFF));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + 17, y + 5, size.width * .28, 3), const Radius.circular(2)), Paint()..color = const Color(0xFFC4E8E5));
    }
  }
  @override
  bool shouldRepaint(covariant _TrackingTimelinePainter oldDelegate) => false;
}

class _TrackingEmpty extends StatelessWidget {
  const _TrackingEmpty({required this.title, required this.message, required this.onRefresh});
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
      Container(width: 38, height: 38, decoration: BoxDecoration(color: _lavender, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.timeline_rounded, color: _purple, size: 22)),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(color: AppColors.text, fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 3),
        Text(message, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
      ])),
      IconButton(onPressed: onRefresh, tooltip: 'Refresh records', icon: const Icon(Icons.refresh_rounded, color: _purple)),
    ]),
  );
}

class _TrackingRecord extends StatelessWidget {
  const _TrackingRecord({required this.item, required this.onTap});
  final ServiceTrackingModel item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = item.status;
    final accent = status.isEmpty ? _purple : AppColors.status(status);
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: accent.withValues(alpha: .25))),
      elevation: 2,
      shadowColor: const Color(0x300B4F4B),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Container(width: 40, height: 40, decoration: BoxDecoration(gradient: _gradient, borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.timeline_rounded, color: Colors.white, size: 23)),
              const SizedBox(width: 10),
              Expanded(child: Text('Assignment', style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 15))),
              if (status.isNotEmpty) StatusChip(status),
            ]),
            const SizedBox(height: 10),
            Text('${Fmt.date(item.serviceDate) ?? '—'} • ${item.caretakerEmail}', style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _TrackingValue(label: 'Started', value: Fmt.dateTime(item.startedAt) ?? '—')),
              const SizedBox(width: 8),
              Expanded(child: _TrackingValue(label: 'Ended', value: Fmt.dateTime(item.endedAt) ?? '—')),
            ]),
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: Text('${item.durationMinutes} min', style: const TextStyle(color: AppColors.textMuted, fontSize: 12))),
              const Text('View details', style: TextStyle(color: _dark, fontWeight: FontWeight.w600, fontSize: 12)),
              const Icon(Icons.chevron_right_rounded, color: _purple, size: 18),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _TrackingValue extends StatelessWidget {
  const _TrackingValue({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(color: const Color(0xFFE7EDEE), borderRadius: BorderRadius.circular(9)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
      const SizedBox(height: 4),
      Text(value, style: const TextStyle(color: _dark, fontWeight: FontWeight.w600, fontSize: 12)),
    ]),
  );
}

class _TrackingDateDialog extends StatefulWidget {
  const _TrackingDateDialog({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
  });

  final DateTime? initialDate;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  State<_TrackingDateDialog> createState() =>
      _TrackingDateDialogState();
}

class _TrackingDateDialogState
    extends State<_TrackingDateDialog> {
  static const _purple = Color(0xFF00807A);
  static const _dark = Color(0xFF0B4F4B);
  static const _gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF009C95), _purple, _dark],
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
          border: Border.all(color: const Color(0xFF7FCFCA)),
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
                        color: Color(0xFF009C95),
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
                color: Color(0x5500807A),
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
                colors: [Colors.white, Color(0xFFC4E8E5)],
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
                                'Filter service records',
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
                              side: const BorderSide(color: Color(0xFF7FCFCA)),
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


class _TrackingStatusDialog extends StatelessWidget {
  const _TrackingStatusDialog({required this.selected});
  final String? selected;

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.transparent,
    insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 390),
      child: Container(
        padding: const EdgeInsets.fromLTRB(3, 3, 3, 6),
        decoration: BoxDecoration(gradient: _gradient, borderRadius: BorderRadius.circular(24)),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Colors.white, Color(0xFFC0D2D7)]),
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Container(width: 40, height: 40, decoration: BoxDecoration(gradient: _gradient, borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.timeline_rounded, color: Colors.white)),
                const SizedBox(width: 10),
                const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Select status', style: TextStyle(color: AppColors.text, fontSize: 18, fontWeight: FontWeight.w700)),
                  Text('Filter service records', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                ])),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: _purple), tooltip: 'Close'),
              ]),
              const SizedBox(height: 12),
              for (final status in Choices.trackingStatus)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: selected == status ? _lavender : Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: selected == status ? _purple : const Color(0xFFC4E8E5))),
                    child: ListTile(
                      onTap: () => Navigator.pop(context, status),
                      leading: Icon(status == 'COMPLETED' ? Icons.task_alt_rounded : status == 'CANCELLED' ? Icons.cancel_outlined : Icons.timelapse_rounded, color: AppColors.status(status)),
                      title: Text(Fmt.label(status), style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text)),
                      trailing: Icon(selected == status ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: _purple),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ),
    ),
  );
}
