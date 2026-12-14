import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/care_requests/care_request_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/cards/care_status_timeline.dart';
import '../../widgets/cards/record_card.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/loaders/state_views.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_detail.dart';
import '../shared/care_request_resources.dart';
import '../shared/context_ext.dart';
import '../../widgets/common/filter_pill.dart';

class AdminCareRequestsScreen extends StatefulWidget {
  const AdminCareRequestsScreen({super.key});

  @override
  State<AdminCareRequestsScreen> createState() =>
      _AdminCareRequestsScreenState();
}

class _AdminCareRequestsScreenState extends State<AdminCareRequestsScreen> {
  static const _pageSize = 100;

  late final ResourceConfig<CareRequestModel> _config = careRequestConfig(context);
  late Loader<CareRequestModel> _loader = _config.load;
  final _search = TextEditingController();
  List<CareRequestModel>? _items;
  String? _error;
  String? _filter;
  String? _selectedStatus;
  DateTimeRange? _selectedDateRange;
  int? _total;
  int _visible = _pageSize;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final request = ++_request;
    final isUnfiltered = _filter == null;
    setState(() {
      _items = null;
      _error = null;
    });

    try {
      final items = await _loader();
      if (!mounted || request != _request) return;
      setState(() {
        _items = items;
        if (isUnfiltered) _total = items.length;
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = error is ApiException ? error.message : 'Something went wrong.';
      });
    }
  }

  Future<void> _applyFilter(ListFilter<CareRequestModel> filter) async {
    final Loader<CareRequestModel>? loader;
    String? selectedStatus;
    DateTimeRange? selectedDateRange;
    if (filter.label == 'Status') {
      final careRequests = context.services.careRequests;
      final status = await _showCompactCareRequestStatusSheet(
        context,
        selectedStatus: _selectedStatus,
      );
      if (status == null) return;
      selectedStatus = status;
      loader = () => careRequests.byStatus(status);
    } else if (filter.label == 'Created between') {
      final careRequests = context.services.careRequests;
      final range = await showDialog<DateTimeRange>(
        context: context,
        builder: (_) => _PremiumDateRangeDialog(
          initialDateRange: _selectedDateRange,
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        ),
      );
      if (range == null) return;
      selectedDateRange = range;
      final start = Fmt.apiDate(range.start);
      final end = Fmt.apiDate(range.end);
      loader = () => careRequests.byDate(start, end);
    } else if (filter.label == 'Server search') {
      final careRequests = context.services.careRequests;
      final query = await showDialog<String>(
        context: context,
        builder: (_) => const _CareRequestSearchDialog(),
      );
      if (query == null || query.trim().isEmpty) return;
      loader = () => careRequests.search(query);
    } else {
      loader = await filter.pick(context);
    }

    if (!mounted || loader == null) return;
    _loader = loader;
    _filter = filter.label;
    _selectedStatus = selectedStatus;
    _selectedDateRange = selectedDateRange;
    _visible = _pageSize;
    await _reload();
  }

  void _clearFilter() {
    _loader = _config.load;
    _filter = null;
    _selectedStatus = null;
    _selectedDateRange = null;
    _visible = _pageSize;
    _reload();
  }

  bool _matches(CareRequestModel item, String query) {
    return <String>[
      '${item.id}',
      _config.titleOf(item),
      _config.subtitleOf?.call(item) ?? '',
      Fmt.label(_config.statusOf?.call(item)),
      for (final field in _config.fields) field.value(item) ?? '',
    ].join(' ').toLowerCase().contains(query);
  }

  Future<void> _open(CareRequestModel item) async {
    var changed = false;
    try {
      changed = await _config.onOpen?.call(item) ?? false;
    } catch (_) {
      // The detail screen can still be opened if the optional hook fails.
    }
    if (!mounted) return;

    final acted = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ResourceDetailScreen<CareRequestModel>(
          config: _config,
          item: item,
          careRequestStyle: true,
          detailBuilder: (_, request) => [_CareRequestDetails(request: request)],
          preferPrimaryAction: (action) => !action.danger,
        ),
      ),
    );
    if (mounted && (changed || acted == true)) await _reload();
  }

  Widget _card(CareRequestModel item) {
    final preview = <String>[];

    for (final field in _config.fields.where(
          (field) => field.column,
    )) {
      final value = field.value(item);

      if (value == null ||
          value.isEmpty ||
          value == '-') {
        continue;
      }

      preview.add('${field.label}: $value');

      if (preview.length == 2) break;
    }

    return RecordCard(
      modernSplit: true,
      title: _config.titleOf(item),
      subtitle: _config.subtitleOf?.call(item),
      status: _config.statusOf?.call(item),
      reference: '',
      pills: preview,
      onTap: () => _open(item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim();
    final filtersActive = _filter != null || query.isNotEmpty;
    final normalizedQuery = query.toLowerCase();
    final items = _items;
    final results = normalizedQuery.isEmpty
        ? items
        : items?.where((item) => _matches(item, normalizedQuery)).toList();
    final count = results?.length;
    final shown = results?.take(_visible).toList() ?? const <CareRequestModel>[];
    final hasMore = count != null && count > shown.length;

    final Widget? state;
    if (_error != null) {
      state = StateCard(
        icon: Icons.wifi_off_rounded,
        title: '${_config.title} could not load',
        message: _error,
        onAction: _reload,
        isError: true,
      );
    } else if (count == null) {
      state = const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: LoadingView(),
      );
    } else if (count == 0) {
      state = _CareRequestsEmptyCard(
        title: filtersActive ? 'No matching care requests.' : _config.emptyMessage,
        description: filtersActive
            ? 'Try changing your filters or search.'
            : 'Care requests will appear here once they are available.',
        onRefresh: _reload,
      );
    } else {
      state = null;
    }

    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: 1 + (state != null ? 1 : shown.length + (hasMore ? 1 : 0)),
        itemBuilder: (context, index) {
          if (index == 0) {
            return _CareRequestsHeader(
              title: _config.title,
              description: _config.notice ?? 'View and manage your care requests.',
              total: _total,
              resultCount: count,
              filters: _config.filters,
              activeFilter: _filter,
              selectedStatus: _selectedStatus,
              selectedDateRange: _selectedDateRange,
              search: _search,
              onClear: _clearFilter,
              onFilter: _applyFilter,
              onSearch: (_) => setState(() => _visible = _pageSize),
              onRefresh: _reload,
            );
          }
          if (state != null) return state;
          if (index <= shown.length) return _card(shown[index - 1]);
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

class _CareRequestDetails extends StatefulWidget {
  const _CareRequestDetails({required this.request});

  final CareRequestModel request;

  @override
  State<_CareRequestDetails> createState() => _CareRequestDetailsState();
}

class _CareRequestDetailsState extends State<_CareRequestDetails> {
  int _selected = 0;

  static const _navy = Color(0xFF263A40);
  static const _teal = Color(0xFF29585C);
  static const _muted = Color(0xFF505E62);

  String _visitTime(BuildContext context, String? value) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(value?.trim() ?? '');
    if (match != null) {
      final hour = int.parse(match.group(1)!);
      final minute = int.parse(match.group(2)!);
      if (hour < 24 && minute < 60) {
        return MaterialLocalizations.of(context).formatTimeOfDay(
          TimeOfDay(hour: hour, minute: minute),
          alwaysUse24HourFormat: MediaQuery.of(context).alwaysUse24HourFormat,
        );
      }
    }
    return Fmt.text(Fmt.time(value));
  }

  @override
  Widget build(BuildContext context) {
    final request = widget.request;
    final status = request.status.trim().toUpperCase();
    final statusColor = AppColors.status(status);
    final date = Fmt.text(Fmt.date(request.preferredDate));
    final time = _visitTime(context, request.preferredTime);
    final timeline = CareStatusTimeline(
      status: request.status,
      showCurrentLabel: true,
      createdAt: request.createdAt,
    );
    final notes = request.adminNotes.trim();
    final reason = request.rejectionReason.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CareDetailCard(
          background: const _CareDetailArtwork(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (status.isNotEmpty)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TonalPill(
                    Fmt.label(status),
                    icon: status == 'APPROVED' ? Icons.check_circle_rounded : Icons.flag_outlined,
                    background: Color.alphaBlend(statusColor.withValues(alpha: .14), Colors.white),
                    foreground: Color.lerp(statusColor, Colors.black, .38)!,
                  ),
                ),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 27),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.white,
                      child: CircleAvatar(
                        radius: 27,
                        backgroundColor: Color(0xFFE2EBEC),
                        child: Icon(Icons.person_rounded, color: _teal, size: 34),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            Fmt.text(request.patientName),
                            style: const TextStyle(color: _navy, fontSize: 22, height: 1.12, fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 4),
                          Text(Fmt.text(request.serviceName),
                              style: const TextStyle(color: _navy, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 2),
                          Text(Fmt.text(request.customerEmail), style: const TextStyle(color: _muted)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 9),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _CareDetailCard(
          padding: const EdgeInsets.all(3),
          child: LayoutBuilder(builder: (context, constraints) {
            final showIcons = constraints.maxWidth > 360 &&
                MediaQuery.textScalerOf(context).scale(14) < 17;
            return SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: 0, label: const Text('Overview'),
                    icon: showIcons ? const Icon(Icons.assignment_outlined) : null),
                ButtonSegment(value: 1, label: const Text('Activity'),
                    icon: showIcons ? const Icon(Icons.monitor_heart_outlined) : null),
                ButtonSegment(value: 2, label: const Text('Documents'),
                    icon: showIcons ? const Icon(Icons.description_outlined) : null),
              ],
              selected: {_selected},
              onSelectionChanged: (value) => setState(() => _selected = value.single),
              style: ButtonStyle(
                minimumSize: const WidgetStatePropertyAll(Size(0, 42)),
                padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 2, vertical: 8)),
                side: const WidgetStatePropertyAll(BorderSide(color: Color(0xFFE2EAEB))),
                backgroundColor: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.selected) ? const Color(0xFF244C50) : Colors.white,
                ),
                foregroundColor: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.selected) ? Colors.white : _navy,
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 10),
        if (_selected == 0) ...[
          _CareDetailCard(
            heading: 'Appointment Details',
            icon: Icons.calendar_month_outlined,
            child: Column(
              children: [
                LayoutBuilder(builder: (context, constraints) {
                  final dateTile = _CareDetailRow(
                    label: 'Preferred Date',
                    value: date,
                    icon: Icons.calendar_today_outlined,
                    shaded: true,
                  );
                  final timeTile = _CareDetailRow(
                    label: 'Preferred Time',
                    value: time,
                    icon: Icons.schedule_rounded,
                    gold: true,
                    shaded: true,
                  );
                  if (constraints.maxWidth < 265 || MediaQuery.textScalerOf(context).scale(14) > 18) {
                    return Column(children: [dateTile, const SizedBox(height: 6), timeTile]);
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: dateTile),
                      const SizedBox(width: 8),
                      Expanded(child: timeTile),
                    ],
                  );
                }),
                const SizedBox(height: 6),
                _CareDetailRow(
                  label: 'Address',
                  value: Fmt.text(request.addressDetails),
                  icon: Icons.location_on_outlined,
                  shaded: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 9),
          _CareDetailCard(
            heading: 'Care Information',
            icon: Icons.volunteer_activism_outlined,
            gold: true,
            child: Column(
              children: [
                _CareDetailRow(label: 'Medical Condition', value: Fmt.text(request.medicalCondition),
                    icon: Icons.medical_services_outlined, gold: true),
                const Divider(height: 1, color: Color(0xFFE2E8EA)),
                _CareDetailRow(label: 'Injury Details', value: Fmt.text(request.injuryDetails),
                    icon: Icons.healing_outlined, gold: true),
                const Divider(height: 1, color: Color(0xFFE2E8EA)),
                _CareDetailRow(label: 'Requirements', value: Fmt.text(request.additionalRequirements),
                    icon: Icons.health_and_safety_outlined, gold: true),
              ],
            ),
          ),
          if ((notes.isNotEmpty && notes != '-') || (reason.isNotEmpty && reason != '-')) ...[
            const SizedBox(height: 9),
            _CareDetailCard(
              heading: 'Admin Notes',
              icon: Icons.notes_rounded,
              child: Column(
                children: [
                  if (notes.isNotEmpty && notes != '-')
                    _CareDetailRow(label: 'Notes', value: notes, icon: Icons.notes_rounded),
                  if (reason.isNotEmpty && reason != '-')
                    _CareDetailRow(label: 'Rejection reason', value: reason, icon: Icons.info_outline),
                ],
              ),
            ),
          ],
          const SizedBox(height: 9),
          timeline,
        ] else if (_selected == 1)
          timeline
        else
          const _CareDetailCard(
            heading: 'Documents',
            icon: Icons.description_outlined,
            child: Text('Documents are unavailable in this view.',
                style: TextStyle(color: _muted)),
          ),
      ],
    );
  }
}

class _CareDetailCard extends StatelessWidget {
  const _CareDetailCard({
    required this.child,
    this.heading,
    this.icon,
    this.background,
    this.gold = false,
    this.padding = const EdgeInsets.all(11),
  });

  final Widget child;
  final String? heading;
  final IconData? icon;
  final Widget? background;
  final bool gold;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Colors.white, Color(0xFFF2F6F7)]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2EAEC)),
        boxShadow: const [
          BoxShadow(color: Color(0x19284F56), blurRadius: 12, offset: Offset(0, 3)),
        ],
      ),
      child: Stack(
        children: [
          if (background != null) Positioned.fill(child: background!),
          Padding(
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (heading != null) ...[
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: gold ? const Color(0xFFC4AB7D) : const Color(0xFF285559),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(icon, size: 18,
                            color: gold ? const Color(0xFF392C1A) : Colors.white),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(heading!, style: const TextStyle(
                            color: Color(0xFF263A40), fontSize: 16, fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                ],
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CareDetailRow extends StatelessWidget {
  const _CareDetailRow({
    required this.label,
    required this.value,
    required this.icon,
    this.gold = false,
    this.shaded = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool gold;
  final bool shaded;

  @override
  Widget build(BuildContext context) {
    final tone = gold ? const Color(0xFFF3EEE5) : const Color(0xFFEDF3F4);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
      decoration: BoxDecoration(
        color: shaded ? tone : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(color: tone, borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, size: 19,
                color: gold ? const Color(0xFF705533) : const Color(0xFF29585C)),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: LayoutBuilder(builder: (context, constraints) {
              const labelStyle = TextStyle(color: Color(0xFF505E62), fontSize: 12);
              final valueStyle = TextStyle(
                color: const Color(0xFF263A40),
                fontWeight: shaded ? FontWeight.w800 : FontWeight.w600,
              );
              if (!shaded && constraints.maxWidth > 260 &&
                  MediaQuery.textScalerOf(context).scale(14) < 17) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Text(label, style: labelStyle)),
                    const SizedBox(width: 8),
                    Expanded(flex: 2, child: Text(value, style: valueStyle)),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: labelStyle),
                  Text(value, style: valueStyle),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _CareDetailArtwork extends StatelessWidget {
  const _CareDetailArtwork();

  @override
  Widget build(BuildContext context) => const IgnorePointer(
    child: CustomPaint(painter: _CareDetailWave()),
  );
}

class _CareDetailWave extends CustomPainter {
  const _CareDetailWave();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final edge = Path()
      ..moveTo(0, h * .89)
      ..cubicTo(w * .15, h * 1.22, w * .88, h * 1.24, w * .94, 0);
    final panel = Path.from(edge)
      ..lineTo(w, 0)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      panel,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF357176), Color(0xFF1F3C41)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      edge,
      Paint()
        ..color = const Color(0xFFB9A371)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final leaves = Path()
      ..moveTo(w * .935, h * .83)
      ..quadraticBezierTo(w * .933, h * .75, w * .953, h * .69)
      ..quadraticBezierTo(w * .964, h * .78, w * .935, h * .83)
      ..moveTo(w * .936, h * .84)
      ..quadraticBezierTo(w * .958, h * .79, w * .984, h * .8)
      ..quadraticBezierTo(w * .971, h * .86, w * .936, h * .84);
    canvas.drawPath(leaves, Paint()..color = const Color(0xFFC8B385));
  }

  @override
  bool shouldRepaint(covariant _CareDetailWave oldDelegate) => false;
}

class _CareRequestsHeader extends StatelessWidget {
  const _CareRequestsHeader({
    required this.title,
    required this.description,
    required this.total,
    required this.resultCount,
    required this.filters,
    required this.activeFilter,
    required this.selectedStatus,
    required this.selectedDateRange,
    required this.search,
    required this.onClear,
    required this.onFilter,
    required this.onSearch,
    required this.onRefresh,
  });

  final String title;
  final String description;
  final int? total;
  final int? resultCount;
  final List<ListFilter<CareRequestModel>> filters;
  final String? activeFilter;
  final String? selectedStatus;
  final DateTimeRange? selectedDateRange;
  final TextEditingController search;
  final VoidCallback onClear;
  final ValueChanged<ListFilter<CareRequestModel>> onFilter;
  final ValueChanged<String> onSearch;
  final VoidCallback onRefresh;

  String _dateLabel(BuildContext context) {
    final range = selectedDateRange;
    if (range == null) return 'Date';

    final labels = MaterialLocalizations.of(context);
    final sameYear = range.start.year == range.end.year;
    final format = sameYear ? labels.formatShortMonthDay : labels.formatShortDate;
    final start = format(range.start);
    if (DateUtils.isSameDay(range.start, range.end)) return start;
    return '$start – ${format(range.end)}';
  }

  @override
  Widget build(BuildContext context) {
    final count = resultCount;
    final status = selectedStatus;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _RequestsHero(title: title, description: description, total: total),
        const SizedBox(height: 12),
        SearchFilterBar(
          controller: search, hintText: 'Search requests…',
          onChanged: onSearch, onRefresh: onRefresh,
          options: [
          if (filters.isNotEmpty) SearchFilterOption(label: 'All', selected: activeFilter == null, onTap: onClear),
          for (final filter in filters)
            SearchFilterOption(label: switch (filter.label) { 'Server search' => 'Advanced Filter', 'Created between' => 'Date', _ => filter.label },
              activeLabel: switch (filter.label) { 'Created between' => _dateLabel(context), 'Status' when status != null => Fmt.label(status), 'Server search' => 'Advanced', _ => filter.label },
              selected: activeFilter == filter.label, onTap: () => onFilter(filter)),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            gradient: const LinearGradient(
              colors: [Color(0xFF326370), Color(0xFFC3D4D8)],
            ),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFF7FAFB),
              borderRadius: BorderRadius.circular(11.5),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFFC8D9DD),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.assignment_outlined,
                    color: AppColors.primary,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    activeFilter == null && search.text.trim().isEmpty
                        ? 'All Requests'
                        : 'Matching Requests',
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFEBF0F1), Color(0xFFC2D4D8)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white),
                    ),
                    child: Text(
                      count == 1 ? '1 record' : '$count records',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.primaryDark,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _RequestsHero extends StatelessWidget {
  const _RequestsHero({
    required this.title,
    required this.description,
    required this.total,
  });

  final String title;
  final String description;
  final int? total;

  static const _ink = Color(0xFF1C3033);
  static const _teal = Color(0xFF2D565B);
  static const _panel = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF486975), Color(0xFF243C45), Color(0xFF111D21)],
    stops: [0, .48, 1],
  );
  static const _gold = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE9E5CE), Color(0xFFAB9265), Color(0xFFD5C7A0), Color(0xFF856B46)],
    stops: [0, .36, .65, 1],
  );

  Widget _label(double scale, bool stacked) {
    final words = title.trim().split(RegExp(r'\s+'));
    final headlineStyle = TextStyle(
      color: _ink,
      fontSize: 27 * scale,
      fontWeight: FontWeight.w900,
      fontStyle: FontStyle.italic,
      height: 1,
    );
    final headline = Wrap(
      spacing: 5 * scale,
      runSpacing: 4 * scale,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(words.first, style: headlineStyle),
        if (words.length > 1)
          Container(
            padding: EdgeInsets.fromLTRB(
              7 * scale, 2 * scale, 10 * scale, 3 * scale,
            ),
            decoration: BoxDecoration(
              gradient: _panel,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(7 * scale),
                topRight: Radius.circular(4 * scale),
                bottomLeft: Radius.circular(4 * scale),
                bottomRight: Radius.circular(14 * scale),
              ),
            ),
            child: Text(
              words.skip(1).join(' '),
              style: headlineStyle.copyWith(color: Colors.white),
            ),
          ),
      ],
    );
    final countPill = Container(
      constraints: BoxConstraints(minWidth: 28 * scale),
      padding: EdgeInsets.symmetric(horizontal: 7 * scale, vertical: 2 * scale),
      decoration: BoxDecoration(
        gradient: _gold,
        borderRadius: BorderRadius.circular(6 * scale),
      ),
      child: Text(
        total?.toString() ?? '—',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: _ink,
          fontSize: 19 * scale,
          height: 1.06,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
    final countLabel = Text(
      'Total Requests',
      style: TextStyle(
        color: _ink,
        fontSize: 11.5 * scale,
        height: 1.15,
        fontWeight: FontWeight.w800,
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFF1F6F6), Color(0xFFD2E0E1)],
            ),
            borderRadius: BorderRadius.circular(22 * scale),
            border: Border.all(color: const Color(0xFFA1B5B6)),
            boxShadow: const [
              BoxShadow(color: Color(0x26326166), blurRadius: 4, offset: Offset(0, 2)),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 9 * scale, vertical: 3 * scale),
            child: Wrap(
              spacing: 5 * scale,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(Icons.volunteer_activism_outlined, size: 17 * scale, color: _teal),
                Text(
                  'CARE MANAGEMENT',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 9.5 * scale,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 9 * scale),
        Semantics(
          header: true,
          label: title,
          excludeSemantics: true,
          child: stacked
              ? headline
              : FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: headline,
          ),
        ),
        SizedBox(height: 4 * scale),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 166 * scale),
          child: Text(
            description,
            style: TextStyle(
              color: const Color(0xFF495457),
              fontSize: 12 * scale,
              height: 1.17,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        SizedBox(height: 8 * scale),
        Container(
          width: 44 * scale,
          height: 2.5 * scale,
          decoration: BoxDecoration(
            gradient: _gold,
            borderRadius: BorderRadius.circular(4 * scale),
          ),
        ),
        SizedBox(height: 10 * scale),
        Container(
          padding: EdgeInsets.fromLTRB(8 * scale, 4 * scale, 7 * scale, 4 * scale),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFCFDFD), Color(0xFFE1EBEC)],
            ),
            borderRadius: BorderRadius.circular(10 * scale),
            border: Border.all(color: const Color(0xFFABBDBF)),
            boxShadow: const [
              BoxShadow(color: Color(0x292B5C60), blurRadius: 5, offset: Offset(0, 3)),
            ],
          ),
          child: stacked
              ? Wrap(
            spacing: 7 * scale,
            runSpacing: 4 * scale,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Icon(Icons.assignment_outlined, color: _teal, size: 19 * scale),
              countLabel,
              countPill,
            ],
          )
              : FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.assignment_outlined, color: _teal, size: 19 * scale),
                SizedBox(width: 7 * scale),
                countLabel,
                Container(
                  width: scale,
                  height: 18 * scale,
                  margin: EdgeInsets.symmetric(horizontal: 8 * scale),
                  color: _teal,
                ),
                countPill,
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    const artwork = _RequestIllustration(
      kind: _RequestArtwork.hero,
      fallback: Icons.volunteer_activism_outlined,
      alignment: Alignment.bottomRight,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final stacked =
            width < 265 || MediaQuery.textScalerOf(context).scale(14) > 18;
        final scale = stacked ? 1.0 : width / 390;
        final radius = BorderRadius.circular(21 * scale);
        final label = _label(scale, stacked);

        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: const LinearGradient(
              colors: [Color(0xFF111D22), Color(0xFF4C6E79)],
            ),
            boxShadow: [
              BoxShadow(color: const Color(0x6616272D), blurRadius: 14 * scale, offset: Offset(0, 7 * scale)),
              BoxShadow(color: const Color(0x3364A5B1), blurRadius: 19 * scale, offset: Offset(0, 2 * scale)),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.only(bottom: 4 * scale),
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(painter: _RequestsHeroBackdrop(stacked: stacked)),
                  ),
                  if (!stacked) ...[
                    Positioned(
                      top: width * .012,
                      right: 0,
                      bottom: 0,
                      width: width * .475,
                      child: artwork,
                    ),
                    const Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(painter: _RequestsHeroTrim()),
                      ),
                    ),
                    ConstrainedBox(
                      constraints: BoxConstraints(minHeight: width * .515),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          width * .048,
                          width * .058,
                          width * .435,
                          width * .058,
                        ),
                        child: label,
                      ),
                    ),
                  ] else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                          child: label,
                        ),
                        SizedBox(
                          height: width * .52,
                          child: const DecoratedBox(
                            decoration: BoxDecoration(gradient: _panel),
                            child: artwork,
                          ),
                        ),
                      ],
                    ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Padding(
                        padding: EdgeInsets.all(3 * scale),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18 * scale),
                            border: Border.all(color: const Color(0x99FFFFFF)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: radius,
                          border: Border.all(
                            width: (1.8 * scale).clamp(1.0, 4.0).toDouble(),
                            color: const Color(0xFFA9D1D9),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RequestsHeroBackdrop extends CustomPainter {
  const _RequestsHeroBackdrop({required this.stacked});

  final bool stacked;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Colors.white, Color(0xFFF5F9FA), Color(0xFFDDE7EA)],
      ).createShader(bounds),
    );
    if (stacked) return;

    final divider = Path()
      ..moveTo(w * .74, 0)
      ..cubicTo(w * .704, h * .055, w * .575, h * .455, w * .502, h * .78)
      ..cubicTo(w * .481, h * .88, w * .465, h * .97, w * .416, h);
    final panel = Path.from(divider)
      ..lineTo(w, h)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(
      panel,
      Paint()..shader = _RequestsHero._panel.createShader(
        Rect.fromLTRB(w * .415, 0, w, h),
      ),
    );
    // Soft navy glow and glass reflection, clipped behind the artwork.
    canvas.save();
    canvas.clipPath(panel);
    canvas.drawRect(
      bounds,
      Paint()..shader = const RadialGradient(
        colors: [Color(0x5583B7C8), Color(0x0083B7C8)],
      ).createShader(Rect.fromCircle(
        center: Offset(w * .85, h * .32), radius: h * .85,
      )),
    );
    final shine = Path()
      ..moveTo(w * .63, 0)
      ..lineTo(w * .96, 0)
      ..quadraticBezierTo(w * .83, h * .22, w * .52, h * .52)
      ..close();
    canvas.drawPath(shine, Paint()..shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0x38FFFFFF), Color(0x00FFFFFF)],
    ).createShader(bounds));
    canvas.restore();
    canvas.drawPath(
      divider,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * .008
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD3C69E), Color(0xFFBBA376), Color(0x00BBA376)],
          stops: [0, .55, .86],
        ).createShader(bounds),
    );

    final corner = Path()
      ..moveTo(0, 0)
      ..lineTo(w * .119, 0)
      ..quadraticBezierTo(w * .043, h * .063, 0, h * .18)
      ..close();
    canvas.drawPath(
      corner,
      Paint()..shader = _RequestsHero._gold.createShader(
        Rect.fromLTWH(0, 0, w * .12, h * .18),
      ),
    );

    final leaves = Path()
      ..moveTo(w * .486, h * .246)
      ..cubicTo(w * .478, h * .158, w * .512, h * .132, w * .53, h * .099)
      ..cubicTo(w * .54, h * .186, w * .508, h * .171, w * .486, h * .246)
      ..close()
      ..moveTo(w * .501, h * .247)
      ..cubicTo(w * .521, h * .165, w * .547, h * .192, w * .57, h * .164)
      ..cubicTo(w * .559, h * .246, w * .532, h * .224, w * .501, h * .247)
      ..close();
    canvas.drawPath(
      leaves,
      Paint()..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xFFE9E5CE), Color(0xFFAC9165), Color(0xFFD5C7A2), Color(0xFF856B46)],
      ).createShader(Rect.fromLTRB(w * .48, h * .10, w * .57, h * .25)),
    );
  }

  @override
  bool shouldRepaint(covariant _RequestsHeroBackdrop oldDelegate) {
    return stacked != oldDelegate.stacked;
  }
}

class _RequestsHeroTrim extends CustomPainter {
  const _RequestsHeroTrim();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final lowerLeft = Path()
      ..moveTo(0, h * .855)
      ..quadraticBezierTo(w * .104, h * .973, w * .328, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      lowerLeft,
      Paint()..shader = _RequestsHero._panel.createShader(
        Rect.fromLTRB(0, h * .855, w * .328, h),
      ),
    );
    final leftRim = Path()
      ..moveTo(0, h * .855)
      ..quadraticBezierTo(w * .104, h * .973, w * .328, h);
    canvas.drawPath(
      leftRim,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * .005
        ..shader = _RequestsHero._gold.createShader(
          Rect.fromLTRB(0, h * .855, w * .328, h),
        ),
    );

    final lowerRight = Path()
      ..moveTo(w * .785, h)
      ..quadraticBezierTo(w * .918, h * .982, w, h * .888)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      lowerRight,
      Paint()..shader = const LinearGradient(
        colors: [Color(0xFF21373F), Color(0xFF608793)],
      ).createShader(Rect.fromLTRB(w * .785, h * .888, w, h)),
    );
    final rightRim = Path()
      ..moveTo(w * .785, h)
      ..quadraticBezierTo(w * .918, h * .982, w, h * .888);
    canvas.drawPath(
      rightRim,
      Paint()
        ..color = const Color(0xFFCCDFE1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * .002,
    );
  }

  @override
  bool shouldRepaint(covariant _RequestsHeroTrim oldDelegate) => false;
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onPressed,
    this.iconOnly = false,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onPressed;
  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    return FilterPill(
      label: label,
      icon: icon,
      selected: selected,
      onTap: onPressed,
      iconOnly: iconOnly,
      margin: EdgeInsets.zero,
    );
  }
}

class _CareRequestsEmptyCard extends StatelessWidget {
  const _CareRequestsEmptyCard({
    required this.title,
    required this.description,
    required this.onRefresh,
  });

  final String title;
  final String description;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(20);
    return Container(
      padding: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(
          colors: [Color(0xFF22414B), Color(0xFF5D8891)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40326370),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, Color(0xFFDAE4E6)],
          ),
          border: Border.all(color: Colors.white, width: 2),
          borderRadius: radius,
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _RequestsWave(
                      color: Color(0xFFADC4C9),
                      highlight: Color(0xFFD2DFE2),
                      rise: 1.2,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 23),
                child: Column(
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final height = (constraints.maxWidth * .47)
                            .clamp(123.0, 185.0)
                            .toDouble();
                        return SizedBox(
                          width: constraints.maxWidth,
                          height: height,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              const CustomPaint(painter: _EmptyArtworkBackdrop()),
                              const Padding(
                                padding: EdgeInsets.fromLTRB(9, 0, 13, 1),
                                child: _RequestIllustration(
                                  kind: _RequestArtwork.empty,
                                  fallback: Icons.assignment_outlined,
                                ),
                              ),
                              Positioned(
                                right: constraints.maxWidth * .10,
                                top: 11,
                                child: ExcludeSemantics(
                                  child: Transform.rotate(
                                    angle: -.60,
                                    child: const Icon(
                                      Icons.send_rounded,
                                      size: 20,
                                      color: Color(0xFF6C939C),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 7),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: text.titleMedium?.copyWith(
                        color: AppColors.text,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      description,
                      textAlign: TextAlign.center,
                      style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 15),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFF356773), Color(0xFF1F3B44)],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x55254751),
                            blurRadius: 13,
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: FilledButton.icon(
                        onPressed: onRefresh,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Refresh Requests'),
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
  }
}

enum _RequestArtwork { hero, empty }

class _RequestIllustration extends StatelessWidget {
  const _RequestIllustration({
    required this.kind,
    required this.fallback,
    this.alignment = Alignment.center,
  });

  final _RequestArtwork kind;
  final IconData fallback;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Image(
        image: kind == _RequestArtwork.hero ? _heroImage : _emptyImage,
        fit: BoxFit.contain,
        alignment: alignment,
        filterQuality: FilterQuality.high,
        errorBuilder: (context, error, stackTrace) => Center(
          child: CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.tonal,
            child: Icon(fallback, color: AppColors.primaryDark, size: 30),
          ),
        ),
      ),
    );
  }
}

class _RequestsWave extends CustomPainter {
  const _RequestsWave({
    required this.color,
    required this.highlight,
    required this.rise,
  });

  final Color color;
  final Color highlight;
  final double rise;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;
    final high = Path()
      ..moveTo(0, height - 19 * rise)
      ..cubicTo(width * .22, height - 31 * rise, width * .38, height + 7,
          width * .57, height - 8 * rise)
      ..cubicTo(width * .78, height + 2, width * .87, height - 43 * rise,
          width, height - 34 * rise)
      ..lineTo(width, height)
      ..lineTo(0, height)
      ..close();
    final low = Path()
      ..moveTo(0, height - 10 * rise)
      ..cubicTo(width * .20, height - 18 * rise, width * .38, height + 7,
          width * .59, height - 3 * rise)
      ..cubicTo(width * .83, height, width * .88, height - 24 * rise,
          width, height - 21 * rise)
      ..lineTo(width, height)
      ..lineTo(0, height)
      ..close();
    canvas.drawPath(high, Paint()..color = highlight);
    canvas.drawPath(low, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _RequestsWave oldDelegate) =>
      color != oldDelegate.color ||
          highlight != oldDelegate.highlight ||
          rise != oldDelegate.rise;
}

class _EmptyArtworkBackdrop extends CustomPainter {
  const _EmptyArtworkBackdrop();

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;
    canvas.drawOval(
      Rect.fromLTWH(width * .16, height * .15, width * .68, height * .74),
      Paint()..color = const Color(0xFFE1E9EB),
    );
    canvas.drawOval(
      Rect.fromLTWH(width * .24, height * .88, width * .52, height * .065),
      Paint()..color = const Color(0xFFC5D6DA),
    );
  }

  @override
  bool shouldRepaint(covariant _EmptyArtworkBackdrop oldDelegate) => false;
}

const _heroImage = AssetImage('assets/images/care_requests_patient_banner.png');
const _emptyImage = AssetImage('assets/images/care_requests_empty_screen.png');

// Admin-only compact status selector.
Future<String?> _showCompactCareRequestStatusSheet(
    BuildContext context, {
      required String? selectedStatus,
    }) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return _CompactCareRequestStatusSheet(
        selectedStatus: selectedStatus,
      );
    },
  );
}

class _CompactCareRequestStatusSheet extends StatelessWidget {
  const _CompactCareRequestStatusSheet({
    required this.selectedStatus,
  });

  final String? selectedStatus;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.55,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color(0xFFEDF2F4)],
        ),
        border: Border.all(color: const Color(0xFFA0BAC1)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFF93B0B7),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Row(
                children: [
                  const Icon(Icons.tune_rounded, color: AppColors.primary),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Text(
                      'Request Status',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: AppColors.primary),
                  ),
                ],
              ),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: Choices.careRequestStatus.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 4),
                  itemBuilder: (context, index) {
                    final status = Choices.careRequestStatus[index];
                    final selected = selectedStatus == status;
                    final (color, icon) = switch (status) {
                      'PENDING' => (const Color(0xFF957C56), Icons.schedule_rounded),
                      'REVIEWING' => (const Color(0xFF6E9FB1), Icons.fact_check_outlined),
                      'APPROVED' => (const Color(0xFF3C6E6C), Icons.verified_outlined),
                      'ASSIGNED' => (AppColors.primary, Icons.assignment_ind_outlined),
                      'IN_PROGRESS' => (const Color(0xFF6E9FB1), Icons.play_circle_outline),
                      'COMPLETED' => (const Color(0xFF3C6E6C), Icons.check_circle_outline),
                      'CANCELLED' => (const Color(0xFF9C815C), Icons.cancel_outlined),
                      'REJECTED' => (const Color(0xFFBA8686), Icons.block),
                      _ => (AppColors.primary, Icons.info_outline),
                    };
                    return Semantics(
                      button: true,
                      selected: selected,
                      child: Material(
                        color: selected ? const Color(0xFFDAE4E7) : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                          side: BorderSide(
                            color: selected ? AppColors.primary : const Color(0xFFCDDBDF),
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => Navigator.of(context).pop(status),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 44),
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            child: Row(
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Icon(icon, color: color, size: 18),
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Text(
                                    Fmt.label(status),
                                    style: const TextStyle(
                                      color: AppColors.text,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Icon(
                                  selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                                  color: selected ? AppColors.primary : const Color(0xFFB1C7CC),
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================
// PREMIUM FLOATING DATE RANGE PICKER
// =====================================================

class _PremiumDateRangeDialog extends StatefulWidget {
  const _PremiumDateRangeDialog({
    required this.initialDateRange,
    required this.firstDate,
    required this.lastDate,
  });

  final DateTimeRange? initialDateRange;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  State<_PremiumDateRangeDialog> createState() =>
      _PremiumDateRangeDialogState();
}

class _PremiumDateRangeDialogState
    extends State<_PremiumDateRangeDialog> {
  static const _purple = Color(0xFF326370);
  static const _dark = Color(0xFF22414B);
  static const _gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF477782), _purple, _dark],
  );

  DateTime? _start;
  DateTime? _end;
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    _start = widget.initialDateRange?.start;
    _end = widget.initialDateRange?.end;
    final now = DateUtils.dateOnly(DateTime.now());
    final initial = _start ?? now;
    final bounded = initial.isBefore(widget.firstDate)
        ? widget.firstDate
        : initial.isAfter(widget.lastDate)
        ? widget.lastDate
        : initial;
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
    setState(() {
      if (_start == null || _end != null) {
        _start = day;
        _end = null;
      } else if (day.isBefore(_start!)) {
        _end = _start;
        _start = day;
      } else {
        _end = day;
      }
    });
  }

  void _moveMonth(int offset) {
    final next = DateTime(_month.year, _month.month + offset);
    if (_monthAllowed(next)) {
      setState(() => _month = next);
    }
  }

  void _apply() {
    if (_start == null || _end == null) return;
    Navigator.of(context).pop(
      DateTimeRange(start: _start!, end: _end!),
    );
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
                  : MaterialLocalizations.of(context).formatShortDate(value),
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
    final start = DateUtils.isSameDay(day, _start);
    final end = DateUtils.isSameDay(day, _end);
    final endpoint = start || end;
    final inRange = _start != null &&
        _end != null &&
        !day.isBefore(_start!) &&
        !day.isAfter(_end!);
    final isToday = DateUtils.isSameDay(day, today);

    return Semantics(
      button: true,
      selected: endpoint || inRange,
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
              if (inRange && !DateUtils.isSameDay(_start, _end))
                Positioned.fill(
                  top: 4,
                  bottom: 4,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xFFC8D9DD),
                      borderRadius: BorderRadius.horizontal(
                        left: start ? const Radius.circular(20) : Radius.zero,
                        right: end ? const Radius.circular(20) : Radius.zero,
                      ),
                    ),
                  ),
                ),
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
                    fontWeight: endpoint || inRange
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: !enabled
                        ? const Color(0xFF83A4AC)
                        : endpoint
                        ? Colors.white
                        : inRange || isToday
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
    final canApply = _start != null && _end != null;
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
                                'Select date range',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.text,
                                ),
                              ),
                              Text(
                                'Filter care requests by date',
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
                        _dateBox('Start Date', _start),
                        const SizedBox(width: 8),
                        _dateBox('End Date', _end),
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
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Flexible(child: Text('Apply Date Range')),
                                  SizedBox(width: 5),
                                  Icon(Icons.arrow_forward_rounded, size: 17),
                                ],
                              ),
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


class _CareRequestSearchDialog extends StatefulWidget {
  const _CareRequestSearchDialog();

  @override
  State<_CareRequestSearchDialog> createState() => _CareRequestSearchDialogState();
}

class _CareRequestSearchDialogState extends State<_CareRequestSearchDialog> {
  static const _purple = Color(0xFF326370);
  static const _dark = Color(0xFF22414B);
  static const _gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF477782), _purple, _dark],
  );

  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _apply() {
    if (_formKey.currentState?.validate() != true) return;
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(22);
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Container(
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
                child: Form(
                  key: _formKey,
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
                            child: const Icon(Icons.search_rounded, color: Colors.white, size: 25),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Server Search', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.text)),
                                SizedBox(height: 3),
                                Text('Find your care requests', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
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
                      const SizedBox(height: 18),
                      const Text('Search text *', style: TextStyle(color: _dark, fontWeight: FontWeight.w600, fontSize: 12)),
                      const SizedBox(height: 7),
                      TextFormField(
                        controller: _controller,
                        textInputAction: TextInputAction.search,
                        onFieldSubmitted: (_) => _apply(),
                        validator: (value) => value == null || value.trim().isEmpty ? 'Search text is required.' : null,
                        decoration: InputDecoration(
                          hintText: 'Enter search text...',
                          prefixIcon: const Icon(Icons.search_rounded, color: _purple),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFF81A3AB)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: _purple, width: 1.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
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
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                              ),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: _gradient,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: FilledButton(
                                onPressed: _apply,
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(0, 44),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                                ),
                                child: const Text('Apply  →'),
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
      ),
    );
  }
}
