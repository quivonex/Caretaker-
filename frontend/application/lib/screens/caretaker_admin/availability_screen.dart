import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/availability/availability_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../utils/json.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import '../../widgets/loaders/state_views.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/app_bars/page_header.dart';
import '../shared/availability_resources.dart';
import '../shared/context_ext.dart';
import '../../widgets/common/filter_pill.dart';

const _purple = Color(0xFF00807A);
const _dark = Color(0xFF0B4F4B);
const _lavender = Color(0xFFC4E8E5);
const _gradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF009C95), _purple, _dark],
);

class AdminAvailabilityScreen extends StatefulWidget {
  const AdminAvailabilityScreen({super.key});

  @override
  State<AdminAvailabilityScreen> createState() =>
      _AdminAvailabilityScreenState();
}

class _AdminAvailabilityScreenState extends State<AdminAvailabilityScreen> {
  static const int _pageSize = 100;

  late final ResourceConfig<AvailabilityModel> _config;
  final TextEditingController _search = TextEditingController();

  late Loader<AvailabilityModel> _loader;
  String? _filter;
  String? _selectedDay;
  int? _total;
  List<AvailabilityModel>? _items;
  String? _error;
  int _visible = _pageSize;
  int _request = 0;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _config = availabilityConfig(context);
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
    });

    try {
      final items = await _loader();
      if (!mounted || request != _request) return;
      setState(() {
        _items = items;
        if (_filter == null) _total = items.length;
        else _total = null;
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

  List<AvailabilityModel>? get _filtered {
    final items = _items;
    if (items == null) return null;

    final query = _search.text.trim().toLowerCase();
    if (query.isEmpty) return items;

    return items.where((item) {
      final text = <String>[
        '${item.id}',
        _config.titleOf(item),
        _config.subtitleOf?.call(item) ?? '',
        for (final field in _config.fields) field.value(item) ?? '',
      ].join(' ').toLowerCase();
      return text.contains(query);
    }).toList();
  }

  Future<void> _open(AvailabilityModel item) async {
    var changed = false;
    try {
      changed = await _config.onOpen?.call(item) ?? false;
    } catch (_) {
      // The detail screen can still be opened.
    }
    if (!mounted) return;

    final acted = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => _AvailabilityDetailScreen(item: item),
      ),
    );

    if (mounted && (changed || acted == true)) {
      await _reload();
    }
  }

  Future<void> _applyFilter(ListFilter<AvailabilityModel> filter) async {
    String? day;
    Loader<AvailabilityModel>? loader;
    if (filter.label == 'Day') {
      day = await showDialog<String>(
        context: context,
        builder: (_) => _WeeklyDayDialog(selected: _selectedDay),
      );
      if (!mounted || day == null) return;
      final api = context.services.availability;
      final chosenDay = day;
      loader = () => api.byDay(chosenDay);
    } else if (filter.label == 'Caretaker') {
      final api = context.services.availability;
      final lookup = context.lookup;
      final caretakerId = await showDialog<Object>(
        context: context,
        builder: (_) => _CaretakerFilterDialog(
          loadOptions: () => lookup.caretakerUsers(<String, dynamic>{}),
        ),
      );
      if (!mounted || caretakerId == null) return;
      loader = () => api.byCaretaker(asInt(caretakerId));
    } else {
      loader = await filter.pick(context);
    }
    if (!mounted || loader == null) return;
    final selectedLoader = loader;
    setState(() {
      _loader = selectedLoader;
      _filter = filter.label;
      _selectedDay = day;
      _visible = _pageSize;
      _total = null;
    });
    await _reload();
  }

  void _clearFilter() {
    setState(() {
      _loader = _config.load;
      _filter = null;
      _selectedDay = null;
      _visible = _pageSize;
      _total = null;
    });
    _reload();
  }

  Widget _header(int? count) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _AvailabilityHero(total: _total),
        const SizedBox(height: 12),
        SearchFilterBar(
          controller: _search, hintText: 'Search availability…',
          onChanged: (_) => setState(() => _visible = _pageSize), onRefresh: _reload,
          options: [
          if (_config.filters.isNotEmpty) SearchFilterOption(label: 'All', selected: _filter == null, onTap: _clearFilter),
          for (final filter in _config.filters)
            SearchFilterOption(label: filter.label, activeLabel: filter.label == 'Day' && _selectedDay != null ? Fmt.label(_selectedDay) : filter.label, selected: _filter == filter.label, onTap: () => _applyFilter(filter)),
          ],
        ),
        const SizedBox(height: 12),
        const _ViewOnlyNotice(),
        const SizedBox(height: 12),
        _AvailabilitySection(
          title: _search.text.trim().isEmpty
              ? 'Availability'
              : 'Matching Availability',
          count: count,
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = _filtered;
    final shown = all?.take(_visible).toList() ?? <AvailabilityModel>[];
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
      state = _AvailabilityEmpty(
        title: searching ? 'No matching schedules.' : _config.emptyMessage,
        message: searching
            ? 'Try changing your search text.'
            : 'Caretaker schedules will appear here.',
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
              child: _AvailabilityRecord(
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

class _ViewOnlyNotice extends StatelessWidget {
  const _ViewOnlyNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFDCE6E8),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFA7BFC5)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: _purple, size: 18),
          SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'View only',
                  style: TextStyle(
                    color: _dark,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Only caretakers can change their availability.',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RaisedSurface extends StatelessWidget {
  const _RaisedSurface({
    required this.child,
    this.color = _purple,
    this.elevation = 4,
    this.onTap,
  });

  final Widget child;
  final Color color;
  final double elevation;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(17);
    return Container(
      padding: EdgeInsets.only(bottom: elevation),
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          colors: [
            Color.lerp(color, Colors.black, 0.18)!,
            Color.lerp(color, Colors.white, 0.30)!,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.22),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white,
                Color.lerp(color, Colors.white, 0.91)!,
              ],
            ),
            border: Border.all(
              color: color.withValues(alpha: 0.28),
              width: 1.2,
            ),
          ),
          child: onTap == null ? child : InkWell(
            onTap: onTap,
            child: child,
          ),
        ),
      ),
    );
  }
}

class _AvailabilityHero extends StatelessWidget {
  const _AvailabilityHero({required this.total});

  final int? total;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(21);
    return Container(
      padding: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: _gradient,
        boxShadow: [
          BoxShadow(
            color: _purple.withValues(alpha: 0.32),
            blurRadius: 19,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: const Color(0xFFA0BAC1), width: 1.5),
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.topRight,
            colors: [Color(0xFF1C353D), Color(0xFF294F5A), Color(0xFF4B7A84)],
          ),
        ),
        child: Stack(
          children: [
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _AvailabilityWaves()),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(15),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 250 ||
                      MediaQuery.textScalerOf(context).scale(14) > 18;
                  final content = Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: Colors.white38),
                        ),
                        child: const Text(
                          'CARE SCHEDULE',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      const SizedBox(height: 9),
                      const Text(
                        'Availability',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'View caretaker schedules and working hours.',
                        style: TextStyle(
                          color: Color(0xFFE0E8EA),
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.20),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: Colors.white38),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.schedule,
                                color: Colors.white,
                                size: 17,
                              ),
                              const SizedBox(width: 5),
                              const Text(
                                'Total Schedules',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 7),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: Text(
                                  total?.toString() ?? '—',
                                  style: const TextStyle(
                                    color: _dark,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                  const art = SizedBox(
                    height: 128,
                    child: _AvailabilityArt(),
                  );
                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [content, const SizedBox(height: 10), art],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(flex: 6, child: content),
                      const SizedBox(width: 6),
                      const Expanded(flex: 4, child: art),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvailabilityWaves extends CustomPainter {
  const _AvailabilityWaves();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final glow = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0x45FFFFFF), Colors.transparent],
      ).createShader(Rect.fromCircle(center: Offset(w * 0.8, h * 0.25), radius: w * 0.4));
    canvas.drawRect(Offset.zero & size, glow);
    final wave = Path()
      ..moveTo(0, h * 0.90)
      ..cubicTo(w * 0.3, h * 0.73, w * 0.55, h * 1.05, w, h * 0.79)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(wave, Paint()..color = const Color(0x449EB9BF));
    final lower = Path()
      ..moveTo(0, h * 0.97)
      ..cubicTo(w * 0.3, h * 0.85, w * 0.65, h * 1.06, w, h * 0.91)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(lower, Paint()..color = const Color(0x6600807A));
  }

  @override
  bool shouldRepaint(covariant _AvailabilityWaves oldDelegate) => false;
}

class _AvailabilityArt extends StatelessWidget {
  const _AvailabilityArt();

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 128,
          height: 140,
          child: CustomPaint(painter: _AvailabilityArtPainter()),
        ),
      ),
    );
  }
}

class _AvailabilityArtPainter extends CustomPainter {
  const _AvailabilityArtPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;
    void rounded(double x, double y, double w, double h, double r, Color color) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        paint..color = color,
      );
    }

    canvas.drawCircle(const Offset(64, 70), 56,
        paint..color = const Color(0x66AEC5CB));
    canvas.save();
    canvas.translate(55, 65);
    canvas.rotate(-0.12);
    canvas.translate(-55, -65);
    rounded(13, 27, 90, 94, 12, const Color(0xFF376975));
    rounded(8, 21, 90, 94, 12, const Color(0xFFEFF3F4));
    rounded(8, 21, 90, 26, 10, const Color(0xFF009C95));
    rounded(27, 12, 7, 19, 3.5, _dark);
    rounded(72, 12, 7, 19, 3.5, _dark);
    for (var i = 0; i < 12; i++) {
      rounded(19 + (i % 4) * 18.0, 55 + (i ~/ 4) * 17.0,
          12, 12, 3, i == 5 || i == 9 ? _purple : const Color(0xFFB1C7CC));
    }
    canvas.restore();
    const center = Offset(99, 110);
    canvas.drawCircle(center.translate(4, 4), 26, paint..color = const Color(0xFF376975));
    canvas.drawCircle(center, 26, paint..color = _dark);
    canvas.drawCircle(center, 21, paint..color = const Color(0xFFDDF3F1));
    final hands = Paint()..color = _purple..strokeWidth = 3.5..strokeCap = StrokeCap.round;
    canvas.drawLine(center, center.translate(0, -13), hands);
    canvas.drawLine(center, center.translate(10, 6), hands);
    canvas.drawCircle(center, 3, paint..color = _purple);
  }

  @override
  bool shouldRepaint(covariant _AvailabilityArtPainter oldDelegate) => false;
}

class _AvailabilitySection extends StatelessWidget {
  const _AvailabilitySection({required this.title, required this.count});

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
                    Icons.schedule,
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

class _AvailabilityRecord extends StatelessWidget {
  const _AvailabilityRecord({required this.item, required this.onTap});

  final AvailabilityModel item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = item.isAvailable
        ? const Color(0xFF00807A)
        : const Color(0xFFB07F84);
    return _RaisedSurface(
      color: color,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: _gradient,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(Icons.schedule, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(Fmt.label(item.day), style: const TextStyle(
                        color: AppColors.text, fontSize: 16, fontWeight: FontWeight.w800,
                      )),
                      const SizedBox(height: 4),
                      Text('${Fmt.time(item.startTime)} – ${Fmt.time(item.endTime)}',
                        style: const TextStyle(color: _dark, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: Color.lerp(color, Colors.white, 0.88),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(item.isAvailable ? 'Available' : 'Unavailable',
                    style: TextStyle(color: Color.lerp(color, Colors.black, 0.2), fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(item.caretakerEmail, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            const Divider(height: 18, color: Color(0xFFC1D3D8)),
            Row(
              children: [
                const Spacer(),
                const Text('View details', style: TextStyle(color: _purple, fontSize: 12, fontWeight: FontWeight.w700)),
                const Icon(Icons.chevron_right_rounded, color: _purple, size: 18),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AvailabilityEmpty extends StatelessWidget {
  const _AvailabilityEmpty({required this.title, required this.message, required this.onRefresh});

  final String title;
  final String message;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return _RaisedSurface(
      elevation: 5,
      child: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(child: CustomPaint(painter: _AvailabilityWaves())),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 20),
            child: Column(
              children: [
                const SizedBox(width: double.infinity, height: 124, child: _AvailabilityArt()),
                const SizedBox(height: 10),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.text, fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12, height: 1.4),
                ),
                const SizedBox(height: 14),
                _GradientButton(label: 'Refresh Schedules', icon: Icons.refresh_rounded, onTap: onRefresh),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GradientButton extends StatelessWidget {
  const _GradientButton({required this.label, required this.icon, required this.onTap});

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: _gradient,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: _purple.withValues(alpha: 0.30), blurRadius: 12, offset: const Offset(0, 5))],
      ),
      child: FilledButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 19),
        label: Text(label),
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 46),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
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

class _AvailabilityFilter extends StatelessWidget {
  const _AvailabilityFilter({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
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


// Compact weekly grid. Selection immediately returns the backend day value.
class _WeeklyDayDialog extends StatelessWidget {
  const _WeeklyDayDialog({required this.selected});

  final String? selected;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Container(
          padding: const EdgeInsets.only(bottom: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: _gradient,
            boxShadow: [
              BoxShadow(
                color: _purple.withValues(alpha: 0.28),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white, width: 2),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.white, Color(0xFFBDD0D5)],
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: Colors.white),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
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
                                'Select day',
                                style: TextStyle(
                                  color: AppColors.text,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'Filter availability by weekday',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 11,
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
                    const SizedBox(height: 14),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth >=
                            MediaQuery.textScalerOf(context).scale(13) * 21
                            ? 3
                            : 2;
                        final width =
                            (constraints.maxWidth - (columns - 1) * 6) / columns;
                        return SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final day in Choices.days)
                                SizedBox(
                                  width: width,
                                  child: _dayTile(context, day),
                                ),
                            ],
                          ),
                        );
                      },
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

  Widget _dayTile(BuildContext context, String day) {
    final active = selected == day;
    return Semantics(
      selected: active,
      button: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            color: active ? null : Colors.white,
            gradient: active ? _gradient : null,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: const Color(0xFF7FCFCA)),
          ),
          child: InkWell(
            onTap: () => Navigator.of(context).pop(day),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: Center(
                  child: Text(
                    Fmt.label(day),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: active ? Colors.white : _dark,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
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

class _CaretakerFilterDialog extends StatefulWidget {
  const _CaretakerFilterDialog({required this.loadOptions});

  final Future<List<Option>> Function() loadOptions;

  @override
  State<_CaretakerFilterDialog> createState() => _CaretakerFilterDialogState();
}

class _CaretakerFilterDialogState extends State<_CaretakerFilterDialog> {
  late Future<List<Option>> _options;
  Object? _selected;
  String _query = '';

  @override
  void initState() {
    super.initState();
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
                colors: [Colors.white, Color(0xFFDDF3F1), Color(0xFFC4E8E5)],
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
                              'Find caretaker availability',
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
                          child: FilledButton.icon(
                            onPressed: _selected == null
                                ? null
                                : () => Navigator.of(context).pop(_selected),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: Colors.transparent,
                              disabledForegroundColor: const Color(0xFFDDF3F1),
                              elevation: 0,
                              minimumSize: const Size(0, 44),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                            label: const Text('Apply'),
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


// Admin-only read-only availability details.
class _AvailabilityDetailScreen extends StatelessWidget {
  const _AvailabilityDetailScreen({required this.item});

  final AvailabilityModel item;

  @override
  Widget build(BuildContext context) {
    final statusColor = item.isAvailable
        ? const Color(0xFF375C59)
        : const Color(0xFF94676E);
    return Scaffold(
      appBar: const PageAppBar('Availability'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1E3942), _purple, Color(0xFF507E87)],
                ),
                border: Border.all(color: const Color(0xFF8CABB2), width: 1.5),
                boxShadow: const [
                  BoxShadow(color: Color(0x440B4F4B), blurRadius: 12,
                      offset: Offset(0, 5)),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCEDCE0),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: const Icon(Icons.schedule_rounded,
                        color: _purple, size: 42),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('WEEKLY SCHEDULE', style: TextStyle(
                            color: Color(0xFFE0E8EB), fontSize: 10,
                            letterSpacing: 1, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 3),
                        Text(Fmt.label(item.day), style: const TextStyle(
                            color: Colors.white, fontSize: 23,
                            fontWeight: FontWeight.w800)),
                        const SizedBox(height: 3),
                        SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 5,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0x2BFFFFFF),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: const Color(0x59FFFFFF)),
                                ),
                                child: Text(
                                  '${Fmt.time(item.startTime) ?? '—'} – ${Fmt.time(item.endTime) ?? '—'}',
                                  style: const TextStyle(color: Colors.white, fontSize: 13,
                                      fontWeight: FontWeight.w600),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: item.isAvailable
                                      ? const Color(0xFFE7EEED)
                                      : const Color(0xFFFAF5F5),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.circle, size: 8, color: statusColor),
                                    const SizedBox(width: 6),
                                    Flexible(child: Text(
                                      item.isAvailable ? 'Available' : 'Unavailable',
                                      style: TextStyle(color: statusColor, fontSize: 12,
                                          fontWeight: FontWeight.w700),
                                    )),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(width: 4, height: 20,
                    decoration: BoxDecoration(color: _purple,
                        borderRadius: BorderRadius.circular(4))),
                const SizedBox(width: 9),
                const Text('Schedule details', style: TextStyle(
                    color: AppColors.text, fontSize: 17, fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(builder: (context, constraints) {
              final start = _AvailabilityTimeCard(
                label: 'Start Time', value: Fmt.time(item.startTime) ?? '—',
                caption: 'Schedule starts', color: const Color(0xFF436A67),
              );
              final end = _AvailabilityTimeCard(
                label: 'End Time', value: Fmt.time(item.endTime) ?? '—',
                caption: 'Schedule ends', color: _purple,
              );
              if (constraints.maxWidth < 300 ||
                  MediaQuery.textScalerOf(context).scale(14) > 19) {
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [start, const SizedBox(height: 12), end]);
              }
              return Row(children: [Expanded(child: start),
                const SizedBox(width: 10), Expanded(child: end)]);
            }),
            const SizedBox(height: 16),
            _RaisedSurface(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 46, height: 46,
                      decoration: BoxDecoration(gradient: _gradient,
                          borderRadius: BorderRadius.circular(13)),
                      child: const Icon(Icons.person_outline_rounded,
                          color: Colors.white, size: 28),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Caretaker', style: TextStyle(
                            color: AppColors.textMuted, fontSize: 12)),
                        const SizedBox(height: 5),
                        Text(item.caretakerEmail, style: const TextStyle(
                            color: AppColors.text, fontSize: 15,
                            fontWeight: FontWeight.w700)),
                      ],
                    )),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvailabilityTimeCard extends StatelessWidget {
  const _AvailabilityTimeCard({required this.label, required this.value,
    required this.caption, required this.color});

  final String label;
  final String value;
  final String caption;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return _RaisedSurface(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                width: 34, height: 34,
                decoration: BoxDecoration(
                    color: Color.lerp(color, Colors.white, 0.87),
                    borderRadius: BorderRadius.circular(10)),
                child: Icon(Icons.schedule_rounded, color: color, size: 21),
              ),
              const SizedBox(width: 8),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(
                      color: AppColors.textMuted, fontSize: 11)),
                  const SizedBox(height: 3),
                  FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
                      child: Text(value, style: const TextStyle(
                          color: _dark, fontSize: 23, fontWeight: FontWeight.w800))),
                ],
              )),
            ]),
            const SizedBox(height: 12),
            Text(caption, style: const TextStyle(
                color: AppColors.textMuted, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
