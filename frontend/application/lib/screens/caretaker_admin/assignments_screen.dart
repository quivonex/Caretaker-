import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/assignments/assignment_model.dart';
import '../../models/request/assignment_requests.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../utils/json.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/common/filter_pill.dart';
import '../../widgets/loaders/state_views.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_detail.dart';
import '../shared/assignment_resources.dart';
import '../shared/context_ext.dart';

const _purple = Color(0xFF326370);
const _dark = Color(0xFF22414B);
const _lavender = Color(0xFFC9D9DD);
const _gradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF396C77), _purple, _dark],
);

class AdminAssignmentsScreen extends StatefulWidget {
  const AdminAssignmentsScreen({super.key});

  @override
  State<AdminAssignmentsScreen> createState() =>
      _AdminAssignmentsScreenState();
}

class _AdminAssignmentsScreenState extends State<AdminAssignmentsScreen> {
  static const _pageSize = 100;

  late final ResourceConfig<AssignmentModel> _config =
  assignmentConfig(context);
  late Loader<AssignmentModel> _loader = _config.load;
  final _search = TextEditingController();

  List<AssignmentModel>? _items;
  String? _error;
  String? _filter;
  String? _selectedStatus;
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
    final unfiltered = _filter == null;

    setState(() {
      _items = null;
      _error = null;
    });

    try {
      final items = await _loader();
      if (!mounted || request != _request) return;

      setState(() {
        _items = items;
        if (unfiltered) _total = items.length;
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

  Future<void> _applyFilter(ListFilter<AssignmentModel> filter) async {
    final Loader<AssignmentModel>? loader;
    String? selectedStatus;

    if (filter.label == 'Status') {
      final api = context.services.assignments;
      final status = await _showAssignmentStatusSheet(
        context,
        selectedStatus: _selectedStatus,
      );

      if (status == null || !mounted) return;

      selectedStatus = status;
      loader = () => api.byStatus(status);
    } else if (filter.label == 'Caretaker') {
      final api = context.services.assignments;
      final lookup = context.lookup;
      final caretakerId = await showDialog<Object>(
        context: context,
        builder: (_) => _CaretakerFilterDialog(
          loadOptions: () => lookup.caretakerUsers(<String, dynamic>{}),
        ),
      );
      if (caretakerId == null || !mounted) return;
      loader = () => api.byCaretaker(asInt(caretakerId));
    } else {
      loader = await filter.pick(context);
    }

    if (loader == null || !mounted) return;

    _loader = loader;
    _filter = filter.label;
    _selectedStatus = selectedStatus;
    _visible = _pageSize;
    await _reload();
  }

  void _clearFilter() {
    _loader = _config.load;
    _filter = null;
    _selectedStatus = null;
    _visible = _pageSize;
    _reload();
  }

  Future<void> _runAction(ListAction action) async {
    final changed = await action.run(context);
    if (!mounted || !changed) return;

    // Preserve the current filter and refresh the overall total.
    if (_filter != null) {
      _total = null;
    }
    await _reload();
  }

  Future<void> _newAssignment() async {
    final lookup = context.lookup;
    final api = context.services.assignments;
    final messenger = ScaffoldMessenger.of(context);
    final message = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _NewAssignmentDialog(
        loadRequests: () => lookup.approvedRequests(<String, dynamic>{}),
        loadCaretakers: () => lookup.caretakerUsers(<String, dynamic>{}),
        submit: (values) => api.create(
          AssignmentCreateRequest.fromForm(values),
        ),
      ),
    );
    if (!mounted || message == null) return;
    if (message.isNotEmpty) showSnack(messenger, message);
    if (_filter != null) _total = null;
    await _reload();
  }

  Future<void> _open(AssignmentModel item) async {
    var changed = false;
    try {
      changed = await _config.onOpen?.call(item) ?? false;
    } catch (_) {
      // The detail screen can still be opened.
    }
    if (!mounted) return;

    final acted = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ResourceDetailScreen<AssignmentModel>(
          config: _config,
          item: item,
        ),
      ),
    );

    if (mounted && (changed || acted == true)) {
      if (_filter != null) _total = null;
      await _reload();
    }
  }

  List<AssignmentModel>? get _filtered {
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

  Widget _header(int? count) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _AssignmentHero(total: _total),
        const SizedBox(height: 14),
        SearchFilterBar(
          controller: _search, hintText: 'Search assignments…',
          onChanged: (_) => setState(() => _visible = _pageSize), onRefresh: _reload,
          options: [
          if (_config.filters.isNotEmpty) SearchFilterOption(label: 'All', selected: _filter == null, onTap: _clearFilter),
          for (final filter in _config.filters)
            SearchFilterOption(label: filter.label, activeLabel: filter.label == 'Status' && _selectedStatus != null ? Fmt.label(_selectedStatus) : filter.label, selected: _filter == filter.label, onTap: () => _applyFilter(filter)),
          ],
        ),
        const SizedBox(height: 13),
        if (_config.listActions.length > 1) ...[
          Wrap(
            spacing: 8,
            children: [
              for (final action in _config.listActions.skip(1))
                ActionChip(
                  avatar: Icon(action.icon, size: 18),
                  label: Text(action.label),
                  onPressed: () => _runAction(action),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        _AssignmentSection(
          title: _filter == null && _search.text.trim().isEmpty
              ? 'Assignments'
              : 'Matching Assignments',
          count: count,
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _card(AssignmentModel item) {
    final preview = <String>[];
    for (final field in _config.fields.where((f) => f.column)) {
      final value = field.value(item);
      if (value != null && value.isNotEmpty && value != '-') {
        preview.add('${field.label}: $value');
      }
      if (preview.length == 2) break;
    }

    return _AssignmentRecord(
      title: _config.titleOf(item),
      subtitle: _config.subtitleOf?.call(item),
      status: _config.statusOf?.call(item),
      reference: '',
      preview: preview,
      onTap: () => _open(item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = _filtered;
    final shown = all?.take(_visible).toList() ?? <AssignmentModel>[];
    final more = all != null && all.length > shown.length;
    final primary = _config.listActions.isEmpty
        ? null
        : _config.listActions.first;
    final error = _error;
    final Widget? state;

    if (error != null) {
      state = StateCard(
        icon: Icons.wifi_off_rounded,
        title: '${_config.title} could not load',
        message: error,
        onAction: _reload,
        isError: true,
      );
    } else if (all == null) {
      state = const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: LoadingView(),
      );
    } else if (all.isEmpty) {
      final filtered = _filter != null || _search.text.trim().isNotEmpty;
      state = _AssignmentEmpty(
        title: filtered ? 'No matching assignments.' : _config.emptyMessage,
        message: filtered
            ? 'Try changing your filters or search.'
            : 'New assignments will appear here once they are available.',
        onRefresh: _reload,
      );
    } else {
      state = null;
    }

    return Stack(
      children: [
        Positioned.fill(
          child: RefreshIndicator(
            color: _purple,
            onRefresh: _reload,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                16, 4, 16, primary == null ? 24 : 96,
              ),
              itemCount: 1 + (state != null
                  ? 1
                  : shown.length + (more ? 1 : 0)),
              itemBuilder: (context, index) {
                if (index == 0) return _header(all?.length);
                if (state != null) return state;
                if (index <= shown.length) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 13),
                    child: _card(shown[index - 1]),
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
          ),
        ),
        if (primary != null)
          Positioned(
            right: 16,
            bottom: 16,
            child: _NewAssignmentButton(
              onTap: _newAssignment,
            ),
          ),
      ],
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

class _AssignmentHero extends StatelessWidget {
  const _AssignmentHero({required this.total});

  final int? total;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(21);
    return Container(
      padding: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(colors: [Color(0xFF16272D), Color(0xFF96A9AE)]),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF16272D).withValues(alpha: 0.38),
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
            colors: [Colors.white, Color(0xFFF7FAFB), Color(0xFFE4ECEF)],
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: LayoutBuilder(
                  builder: (context, constraints) => CustomPaint(
                    painter: _AssignmentSplitPainter(
                      compact: constraints.maxWidth < 280 ||
                          MediaQuery.textScalerOf(context).scale(14) > 18,
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  margin: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(color: Colors.white70),
                  ),
                ),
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
                          gradient: const LinearGradient(colors: [Colors.white, Color(0xFFDBE5E8)]),
                          boxShadow: const [BoxShadow(color: Color(0x22596E74), blurRadius: 5, offset: Offset(0, 2))],
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: const Color(0xFFC4D1D4)),
                        ),
                        child: const Text(
                          'CARE ASSIGNMENTS',
                          style: TextStyle(
                            color: Color(0xFF263B40),
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      const SizedBox(height: 9),
                      const Text(
                        'Assignments',
                        style: TextStyle(
                          color: Color(0xFF263B40),
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        width: 39,
                        height: 3,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(2),
                          gradient: const LinearGradient(colors: [
                            Color(0xFF827053), Color(0xFFE2D8BE),
                          ]),
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Manage and track your caregiver assignments.',
                        style: TextStyle(
                          color: Color(0xFF4E5C60),
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.white, Color(0xFFECF1F3)]),
                          boxShadow: const [BoxShadow(color: Color(0x33596F75), blurRadius: 8, offset: Offset(0, 3))],
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: const Color(0xFFC4D1D4)),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.badge_outlined,
                                color: Color(0xFF263B40),
                                size: 17,
                              ),
                              const SizedBox(width: 5),
                              const Text(
                                'Total Assignments',
                                style: TextStyle(
                                  color: Color(0xFF263B40),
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
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                                    colors: [Color(0xFFEFEBDC), Color(0xFFBCAC8A), Color(0xFFE3DAC0), Color(0xFF8E7C5D)],
                                  ),
                                  borderRadius: BorderRadius.circular(7),
                                  border: Border.all(color: const Color(0xFFEBE4D4)),
                                  boxShadow: const [BoxShadow(color: Color(0x55716248), blurRadius: 4, offset: Offset(0, 2))],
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
                    height: 132,
                    child: _AssignmentArt(premium: true),
                  );
                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [content, const SizedBox(height: 10), art],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(flex: 5, child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: content,
                      )),
                      const SizedBox(width: 16),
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

class _AssignmentSplitPainter extends CustomPainter {
  const _AssignmentSplitPainter({required this.compact});

  final bool compact;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bounds = Offset.zero & size;
    final edge = Path();
    if (compact) {
      edge.moveTo(0, h - 154);
      edge.quadraticBezierTo(w * .5, h - 170, w, h - 154);
    } else {
      edge.moveTo(w * .67, 0);
      edge.quadraticBezierTo(w * .55, h * .48, w * .60, h);
    }
    final navy = Path.from(edge);
    if (compact) {
      navy.lineTo(w, h);
      navy.lineTo(0, h);
    } else {
      navy.lineTo(w, h);
      navy.lineTo(w, 0);
    }
    navy.close();
    canvas.drawPath(navy, Paint()..shader = const LinearGradient(
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
      colors: [Color(0xFF4A6F77), Color(0xFF294149), Color(0xFF111D22)],
    ).createShader(bounds));
    canvas.save();
    canvas.clipPath(navy);
    canvas.drawRect(bounds, Paint()..shader = RadialGradient(
      colors: const [Color(0x88A1CCD5), Colors.transparent],
    ).createShader(Rect.fromCircle(
      center: Offset(w * .79, h * .48), radius: w * .24,
    )));
    canvas.restore();
    final gold = Paint()..shader = const LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF6D5B42), Color(0xFFE4DCC3), Color(0xFF917F60), Color(0xFFE2D8BD), Color(0xFF705E44)],
    ).createShader(bounds);
    canvas.drawPath(edge, Paint()..shader = gold.shader
      ..style = PaintingStyle.stroke..strokeWidth = 3.2);
    final shine = Path()..moveTo(w * .68, 0)..lineTo(w * .94, 0)
      ..lineTo(w * .65, h)..lineTo(w * .53, h)..close();
    canvas.save();
    canvas.clipPath(navy);
    canvas.drawPath(shine, Paint()..shader = const LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [Color(0x66FFFFFF), Color(0x08FFFFFF), Color(0x24FFFFFF)],
    ).createShader(bounds));
    canvas.drawRect(bounds, Paint()..shader = const LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0x44FFFFFF), Colors.transparent, Color(0x33000000)],
      stops: [0, .32, 1],
    ).createShader(bounds));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AssignmentSplitPainter oldDelegate) =>
      oldDelegate.compact != compact;
}

class _AssignmentWaves extends CustomPainter {
  const _AssignmentWaves();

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
    canvas.drawPath(lower, Paint()..color = const Color(0x66326370));
  }

  @override
  bool shouldRepaint(covariant _AssignmentWaves oldDelegate) => false;
}

class _AssignmentArt extends StatelessWidget {
  const _AssignmentArt({this.premium = false});

  final bool premium;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 128,
          height: 140,
          child: CustomPaint(painter: _AssignmentArtPainter(premium: premium)),
        ),
      ),
    );
  }
}

class _AssignmentArtPainter extends CustomPainter {
  const _AssignmentArtPainter({this.premium = false});

  final bool premium;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;
    void rounded(double x, double y, double w, double h, double r, Color c) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        paint..color = c,
      );
    }
    if (premium) {
      canvas.drawCircle(const Offset(64, 70), 60,
          Paint()..color = const Color(0x0DFFFFFF));
      canvas.drawCircle(const Offset(64, 70), 52,
          Paint()..color = const Color(0x55A1B7BC)
            ..style = PaintingStyle.stroke..strokeWidth = 1);
      canvas.drawCircle(const Offset(64, 70), 60, Paint()..shader = const RadialGradient(colors: [Color(0x66A6D0D7), Colors.transparent]).createShader(const Rect.fromLTWH(4, 10, 120, 120)));
      canvas.save();
      canvas.translate(64, 70);
      canvas.rotate(-0.12);
      canvas.translate(-64, -70);
    } else {
      canvas.drawCircle(const Offset(64, 70), 60, paint..color = const Color(0x66AEC5CB));
    }
    if (premium) {
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(31, 24, 77, 106), const Radius.circular(13)), Paint()..color = const Color(0x99091013)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    }
    rounded(30, 22, 77, 106, 13, premium ? const Color(0xFF101C21) : const Color(0xFF3A6D78));
    rounded(21, 16, 77, 106, 13, premium ? const Color(0xFFC6D3D6) : const Color(0xFF779BA3));
    rounded(26, 21, 67, 96, 9, const Color(0xFFFDFEFE));
    rounded(44, 9, 32, 16, 5, premium ? const Color(0xFFB7AA8E) : _dark);
    if (premium) {
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(44, 9, 32, 16), const Radius.circular(5)), Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFE9E4CF), Color(0xFF998869), Color(0xFFDDD1B3)]).createShader(const Rect.fromLTWH(44, 9, 32, 16)));
    }
    canvas.drawCircle(const Offset(47, 48), 10, paint..color = const Color(0xFF477782));
    rounded(32, 59, 30, 15, 8, const Color(0xFF477782));
    rounded(68, 42, 17, 4, 2, const Color(0xFF658E97));
    rounded(68, 51, 14, 4, 2, const Color(0xFF99B5BB));
    for (var i = 0; i < 3; i++) {
      rounded(35, 82 + i * 10.0, 43 - i * 4.0, 4, 2, const Color(0xFF87A7AF));
    }
    if (premium) canvas.restore();
    canvas.drawCircle(const Offset(98, 112), 22, paint..color = Colors.white);
    canvas.drawCircle(const Offset(98, 112), 19, paint..color = _purple);
    final check = Path()..moveTo(89, 112)..lineTo(96, 119)..lineTo(108, 105);
    canvas.drawPath(check, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 3.5..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(covariant _AssignmentArtPainter oldDelegate) => oldDelegate.premium != premium;
}

class _AssignmentFilter extends StatelessWidget {
  const _AssignmentFilter({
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

class _AssignmentSection extends StatelessWidget {
  const _AssignmentSection({required this.title, required this.count});

  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        gradient: const LinearGradient(colors: [_purple, Color(0xFFC3D4D8)]),
      ),
      child: Container(
        padding: const EdgeInsets.all(8),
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
                color: _lavender,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(Icons.badge_outlined, color: _purple, size: 19),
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
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _lavender,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white),
                ),
                child: Text(
                  count == 1 ? '1 record' : '$count records',
                  style: const TextStyle(color: _dark, fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Color _statusColor(String? status) {
  switch (status?.trim().toUpperCase()) {
    case 'COMPLETED':
      return const Color(0xFF3C6E6C);
    case 'ACCEPTED':
      return const Color(0xFF6E9FB1);
    case 'IN_PROGRESS':
      return const Color(0xFF957C56);
    case 'REJECTED':
    case 'CANCELLED':
      return const Color(0xFFBA8686);
    default:
      return _purple;
  }
}

class _AssignmentRecord extends StatelessWidget {
  const _AssignmentRecord({
    required this.title,
    required this.subtitle,
    required this.status,
    required this.reference,
    required this.preview,
    required this.onTap,
  });

  final String title;
  final String? subtitle;
  final String? status;
  final String reference;
  final List<String> preview;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(status);
    final value = subtitle;
    final statusValue = status;
    return _RaisedSurface(
      color: color,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: _gradient,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.badge_outlined, color: Colors.white, size: 23),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (value != null && value.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          value,
                          style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
                if (statusValue != null && statusValue.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 105),
                    child: StatusChip(statusValue),
                  ),
                ],
              ],
            ),
            if (preview.isNotEmpty) ...[
              const SizedBox(height: 9),
              for (final field in preview)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    field,
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                ),
            ],
            const SizedBox(height: 7),
            Divider(height: 1, color: color.withValues(alpha: 0.16)),
            const SizedBox(height: 8),
            Row(
              children: [
                const Spacer(),
                Text('View', style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
                Icon(Icons.chevron_right_rounded, color: color, size: 19),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AssignmentEmpty extends StatelessWidget {
  const _AssignmentEmpty({required this.title, required this.message, required this.onRefresh});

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
            child: IgnorePointer(child: CustomPaint(painter: _AssignmentWaves())),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 20),
            child: Column(
              children: [
                const SizedBox(width: double.infinity, height: 124, child: _AssignmentArt()),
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
                _GradientButton(label: 'Refresh Assignments', icon: Icons.refresh_rounded, onTap: onRefresh),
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


// =====================================================
// ASSIGNMENT STATUS SELECTION BOTTOM SHEET
// =====================================================

Future<String?> _showAssignmentStatusSheet(
    BuildContext context, {
      required String? selectedStatus,
    }) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return _AssignmentStatusSheet(
        selectedStatus: selectedStatus,
      );
    },
  );
}

class _AssignmentStatusOption {
  const _AssignmentStatusOption({
    required this.value,
    required this.label,
    required this.description,
    required this.icon,
    required this.color,
    required this.background,
  });

  final String value;
  final String label;
  final String description;
  final IconData icon;
  final Color color;
  final Color background;
}

const _assignmentStatusOptions = <_AssignmentStatusOption>[
  _AssignmentStatusOption(
    value: 'ASSIGNED',
    label: 'Assigned',
    description: 'Assigned to a caretaker',
    icon: Icons.badge_outlined,
    color: Color(0xFF326370),
    background: Color(0xFFD5E1E4),
  ),
  _AssignmentStatusOption(
    value: 'ACCEPTED',
    label: 'Accepted',
    description: 'Accepted by the caretaker',
    icon: Icons.check_circle_outline_rounded,
    color: Color(0xFF6E9FB1),
    background: Color(0xFFECF4F6),
  ),
  _AssignmentStatusOption(
    value: 'REJECTED',
    label: 'Rejected',
    description: 'Rejected by the caretaker',
    icon: Icons.block_rounded,
    color: Color(0xFFBA8686),
    background: Color(0xFFF6EEEE),
  ),
  _AssignmentStatusOption(
    value: 'COMPLETED',
    label: 'Completed',
    description: 'Assignment completed',
    icon: Icons.task_alt_rounded,
    color: Color(0xFF3C6E6C),
    background: Color(0xFFE4EEED),
  ),
  _AssignmentStatusOption(
    value: 'CANCELLED',
    label: 'Cancelled',
    description: 'Assignment cancelled',
    icon: Icons.cancel_outlined,
    color: Color(0xFF9C815C),
    background: Color(0xFFF4EEE5),
  ),
];

class _AssignmentStatusSheet extends StatelessWidget {
  const _AssignmentStatusSheet({
    required this.selectedStatus,
  });

  final String? selectedStatus;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(26);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.55,
      ),
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color(0xFFEDF2F4)],
        ),
        border: Border.all(
          color: const Color(0xFFA0BAC1),
          width: 1.5,
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 7, 14, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFF93B0B7),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      gradient: _gradient,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.tune_rounded,
                      color: Colors.white,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Assignment Status',
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    style: IconButton.styleFrom(
                      backgroundColor: _lavender,
                      foregroundColor: _purple,
                    ),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (final option in _assignmentStatusOptions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: _AssignmentStatusTile(
                    option: option,
                    selected: selectedStatus == option.value,
                    onTap: () => Navigator.of(context).pop(option.value),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AssignmentStatusTile extends StatelessWidget {
  const _AssignmentStatusTile({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final _AssignmentStatusOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(13);

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? const Color(0xFFDAE4E7) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? const Color(0xFF477782) : const Color(0xFFCDDBDF),
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 5,
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: option.background,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    option.icon,
                    color: option.color,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    option.label,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected ? _purple : const Color(0xFFB1C7CC),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


// Compact caretaker filter popup (admin assignments only).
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
                          child: FilledButton.icon(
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
                            iconAlignment: IconAlignment.end,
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

class _NewAssignmentButton extends StatelessWidget {
  const _NewAssignmentButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: _dark,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: _purple.withValues(alpha: .25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: _gradient,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .2),
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: Colors.white54),
                    ),
                    child: const Icon(Icons.add, size: 16, color: Colors.white),
                  ),
                  const SizedBox(width: 7),
                  const Text(
                    'New Assignment',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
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

class _NewAssignmentDialog extends StatefulWidget {
  const _NewAssignmentDialog({
    required this.loadRequests,
    required this.loadCaretakers,
    required this.submit,
  });

  final Future<List<Option>> Function() loadRequests;
  final Future<List<Option>> Function() loadCaretakers;
  final Future<String> Function(Map<String, dynamic>) submit;

  @override
  State<_NewAssignmentDialog> createState() => _NewAssignmentDialogState();
}

class _NewAssignmentDialogState extends State<_NewAssignmentDialog> {
  final _notes = TextEditingController();
  Option? _request;
  Option? _caretaker;
  bool _busy = false;
  String? _error;
  Map<String, String> _fieldErrors = {};

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pick(bool request) async {
    final result = await showDialog<Option>(
      context: context,
      builder: (_) => _AssignmentOptionDialog(
        title: request ? 'Approved care request' : 'Caretaker',
        load: request ? widget.loadRequests : widget.loadCaretakers,
        selected: request ? _request : _caretaker,
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      if (request) {
        _request = result;
        _fieldErrors.remove('care_request');
      } else {
        _caretaker = result;
        _fieldErrors.remove('caretaker');
      }
    });
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _error = null;
      _fieldErrors = {
        if (_request == null) 'care_request': 'Approved care request is required',
        if (_caretaker == null) 'caretaker': 'Caretaker is required',
      };
    });
    if (_fieldErrors.isNotEmpty) return;
    setState(() => _busy = true);
    try {
      final notes = _notes.text.trim();
      final message = await widget.submit({
        'care_request': _request!.value,
        'caretaker': _caretaker!.value,
        if (notes.isNotEmpty) 'admin_notes': notes,
      });
      if (mounted) Navigator.of(context).pop(message);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
        _fieldErrors = Map<String, String>.of(error.fieldErrors);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Something went wrong.';
      });
    }
  }

  Widget _step(int number, String label, Widget child, {bool last = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: const TextStyle(color: _dark, fontWeight: FontWeight.w700)),
          const SizedBox(height: 7),
          child,
        ],
      ),
    );
  }

  Widget _header() {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _lavender),
        gradient: const LinearGradient(colors: [Colors.white, Color(0xFFE0EAEC)]),
      ),
      child: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _NewAssignmentHeaderPainter())),
          Row(
            children: [
              const Expanded(flex: 7, child: Padding(
                padding: EdgeInsets.fromLTRB(12, 14, 4, 14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('New assignment', style: TextStyle(color: _dark, fontSize: 17, fontWeight: FontWeight.w800)),
                  SizedBox(height: 5),
                  Text('Assign a caretaker to a care request', style: TextStyle(color: Color(0xFF647579), fontSize: 11)),
                  SizedBox(height: 7),
                  SizedBox(width: 42, height: 3, child: DecoratedBox(decoration: BoxDecoration(color: Color(0xFFB7AA8E), borderRadius: BorderRadius.all(Radius.circular(3))))),
                ]),
              )),
              Expanded(flex: 3, child: Stack(
                alignment: Alignment.center,
                children: [
                  const SizedBox(height: 90, width: double.infinity),
                  Container(
                    width: 34, height: 43,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6)),
                    child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
                      const Icon(Icons.check_rounded, color: _purple, size: 24),
                      Positioned(top: -4, child: Container(width: 17, height: 9, decoration: BoxDecoration(color: const Color(0xFFB7AA8E), borderRadius: BorderRadius.circular(3)))),
                    ]),
                  ),
                  Positioned(top: 0, right: 0, child: IconButton(
                    tooltip: 'Close', onPressed: _busy ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white, size: 17),
                    constraints: const BoxConstraints(minWidth: 36, minHeight: 36), padding: EdgeInsets.zero,
                  )),
                ],
              )),
            ],
          ),
        ],
      ),
    );
  }

  Widget _action({required bool primary, required VoidCallback? onTap, required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        gradient: primary ? _gradient : const LinearGradient(colors: [Colors.white, Color(0xFFC9D9DD)]),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF587F87), width: 1.5),
        boxShadow: [BoxShadow(color: _dark.withValues(alpha: .14), blurRadius: 5, offset: const Offset(0, 3))],
      ),
      padding: const EdgeInsets.all(2),
      child: Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), border: Border.all(color: Colors.white)),
        child: TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(foregroundColor: primary ? Colors.white : _dark, minimumSize: const Size(0, 40), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8)),
          child: child,
        ),
      ),
    );
  }

  Widget _selector(bool request) {
    final value = request ? _request : _caretaker;
    final error = _fieldErrors[request ? 'care_request' : 'caretaker'];
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: _busy ? null : () => _pick(request),
      child: InputDecorator(
        decoration: _assignmentInputDecoration(
          error: error,
          suffix: const Icon(Icons.keyboard_arrow_down_rounded, color: _purple),
        ),
        child: Text(
          value?.label ?? (request ? 'Select approved request' : 'Select caretaker'),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            color: value == null ? AppColors.textMuted : AppColors.text,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: SingleChildScrollView(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFADC4CA), width: 2),
              boxShadow: [BoxShadow(color: _dark.withValues(alpha: .24), blurRadius: 20, offset: const Offset(0, 8))],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(),
                const SizedBox(height: 16),
                _step(1, 'Approved care request *', _selector(true)),
                _step(2, 'Caretaker *', _selector(false)),
                _step(
                  3,
                  'Admin notes',
                  TextField(
                    controller: _notes,
                    enabled: !_busy,
                    minLines: 2,
                    maxLines: 4,
                    decoration: _assignmentInputDecoration(
                      hint: 'Enter assignment notes...',
                      error: _fieldErrors['admin_notes'],
                    ),
                  ),
                  last: true,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                ],
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(child: _action(primary: false, onTap: _busy ? null : () => Navigator.pop(context), child: const Text('Cancel'))),
                  const SizedBox(width: 10),
                  Expanded(flex: 2, child: _action(primary: true, onTap: _busy ? null : _submit,
                    child: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Assign  →', style: TextStyle(fontWeight: FontWeight.w700)),
                  )),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NewAssignmentHeaderPainter extends CustomPainter {
  const _NewAssignmentHeaderPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final edge = Path()..moveTo(w * .79, 0)..quadraticBezierTo(w * .81, h * .5, w * .69, h);
    final navy = Path.from(edge)..lineTo(w, h)..lineTo(w, 0)..close();
    canvas.drawPath(navy, Paint()..shader = _gradient.createShader(Offset.zero & size));
    canvas.drawPath(edge, Paint()..color = const Color(0xFFB7AA8E)..style = PaintingStyle.stroke..strokeWidth = 3);
  }
  @override
  bool shouldRepaint(covariant _NewAssignmentHeaderPainter oldDelegate) => false;
}

InputDecoration _assignmentInputDecoration({String? hint, String? error, Widget? suffix}) {
  return InputDecoration(
    hintText: hint,
    errorText: error,
    errorMaxLines: 3,
    suffixIcon: suffix,
    filled: true,
    fillColor: Colors.white,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Color(0xFF9FBAC0)),
    ),
  );
}

class _AssignmentDialogSurface extends StatelessWidget {
  const _AssignmentDialogSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 420),
      padding: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(
        gradient: _gradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: _dark.withValues(alpha: .24), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Colors.white, Color(0xFFBFD2D6)]),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: Colors.white),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _AssignmentOptionDialog extends StatefulWidget {
  const _AssignmentOptionDialog({required this.title, required this.load, this.selected});

  final String title;
  final Future<List<Option>> Function() load;
  final Option? selected;

  @override
  State<_AssignmentOptionDialog> createState() => _AssignmentOptionDialogState();
}

class _AssignmentOptionDialogState extends State<_AssignmentOptionDialog> {
  late Future<List<Option>> _options = Future<List<Option>>.sync(widget.load);
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        child: _AssignmentDialogSurface(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(child: Text(widget.title, style: const TextStyle(color: _dark, fontSize: 17, fontWeight: FontWeight.bold))),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: _purple)),
                ],
              ),
              TextField(
                onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
                decoration: _assignmentInputDecoration(hint: 'Search...', suffix: const Icon(Icons.search, color: _purple)),
              ),
              const SizedBox(height: 10),
              FutureBuilder<List<Option>>(
                future: _options,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Column(
                      children: [
                        const Text('Could not load options.'),
                        TextButton(onPressed: () => setState(() => _options = Future<List<Option>>.sync(widget.load)), child: const Text('Retry')),
                      ],
                    );
                  }
                  final matches = (snapshot.data ?? const <Option>[]).where((option) => option.label.toLowerCase().contains(_query)).toList();
                  if (matches.isEmpty) return const Padding(padding: EdgeInsets.all(14), child: Text('No options found.'));
                  return ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .32),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: matches.length,
                      itemBuilder: (context, index) {
                        final option = matches[index];
                        final selected = option.value == widget.selected?.value;
                        return ListTile(
                          dense: true,
                          title: Text(option.label),
                          selected: selected,
                          selectedColor: _dark,
                          trailing: selected ? const Icon(Icons.check_circle, color: _purple) : null,
                          onTap: () => Navigator.pop(context, option),
                        );
                      },
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
