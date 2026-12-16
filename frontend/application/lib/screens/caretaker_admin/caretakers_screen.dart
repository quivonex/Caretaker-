import 'package:flutter/material.dart';

import '../../api/upload_file.dart';
import '../../models/request/caretaker_requests.dart';
import '../../utils/json.dart';
import '../../utils/upload_picker.dart';
import '../../widgets/app_bars/page_header.dart';
import '../../widgets/dialogs/app_form.dart' show FormSubmit;
import '../../widgets/dialogs/dialogs.dart';

import '../../api/api_exception.dart';
import '../../models/caretakers/caretaker_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/loaders/state_views.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_detail.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import '../shared/caretaker_resources.dart';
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

class AdminCaretakersScreen extends StatefulWidget {
  const AdminCaretakersScreen({super.key});

  @override
  State<AdminCaretakersScreen> createState() =>
      _AdminCaretakersScreenState();
}

class _AdminCaretakersScreenState extends State<AdminCaretakersScreen> {
  static const _pageSize = 100;

  late final ResourceConfig<CaretakerModel> _config =
  caretakerConfig(context);
  late Loader<CaretakerModel> _loader = _config.load;
  final _search = TextEditingController();

  List<CaretakerModel>? _items;
  String? _error;
  String? _filter;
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

  Future<void> _applyFilter(ListFilter<CaretakerModel> filter) async {
    final Loader<CaretakerModel>? loader;

    if (filter.label == 'Server search') {
      final api = context.services.caretakers;
      final query = await showDialog<String>(
        context: context,
        builder: (_) => const _ServerSearchDialog(),
      );

      if (query == null || !mounted) return;
      loader = () => api.search(query);
    } else if (filter.label == 'Location') {
      final api = context.services.caretakers;
      final fields = context.lookup.locationFields();
      final values = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (_) => _LocationFilterDialog(fields: fields),
      );

      if (values == null || values.isEmpty || !mounted) return;
      loader = () => api.filterByLocation({
        for (final entry in values.entries)
          '${entry.key}_id': entry.value,
      });
    } else {
      loader = await filter.pick(context);
    }

    if (loader == null || !mounted) return;

    _loader = loader;
    _filter = filter.label;
    _visible = _pageSize;
    await _reload();
  }

  void _clearFilter() {
    _loader = _config.load;
    _filter = null;
    _visible = _pageSize;
    _reload();
  }

  Future<void> _runAction(ListAction action) async {
    final changed = action.label.toLowerCase() == 'add profile'
        ? await _showAddCaretakerProfile(context)
        : await action.run(context);
    if (!mounted || !changed) return;

    // Preserve the current filter and refresh the overall total.
    if (_filter != null) {
      _total = null;
    }
    await _reload();
  }

  Future<void> _open(CaretakerModel item) async {
    var changed = false;
    try {
      changed = await _config.onOpen?.call(item) ?? false;
    } catch (_) {
      // The detail screen can still be opened.
    }
    if (!mounted) return;

    final acted = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ResourceDetailScreen<CaretakerModel>(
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

  List<CaretakerModel>? get _filtered {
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
        _CaretakerHero(total: _total),
        const SizedBox(height: 14),
        SearchFilterBar(
          controller: _search, hintText: 'Search caretakers…',
          onChanged: (_) => setState(() => _visible = _pageSize), onRefresh: _reload,
          options: [
          if (_config.filters.isNotEmpty) SearchFilterOption(label: 'All', selected: _filter == null, onTap: _clearFilter),
          for (final filter in _config.filters)
            SearchFilterOption(label: filter.label, activeLabel: filter.label, selected: _filter == filter.label, onTap: () => _applyFilter(filter)),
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
        _CaretakerSection(
          title: _filter == null && _search.text.trim().isEmpty
              ? 'Caretakers'
              : 'Matching Caretakers',
          count: count,
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _card(CaretakerModel item) {
    final preview = <String>[];
    for (final field in _config.fields.where((f) => f.column)) {
      final value = field.value(item);
      if (value != null && value.isNotEmpty && value != '-') {
        preview.add('${field.label}: $value');
      }
      if (preview.length == 2) break;
    }

    return _CaretakerRecord(
      title: _config.titleOf(item),
      subtitle: _config.subtitleOf?.call(item),
      status: _config.statusOf?.call(item),
      isActive: item.isActive,
      reference: '',
      preview: preview,
      onTap: () => _open(item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = _filtered;
    final shown = all?.take(_visible).toList() ?? <CaretakerModel>[];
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
      state = _CaretakerEmpty(
        title: filtered ? 'No matching caretakers.' : _config.emptyMessage,
        message: filtered
            ? 'Try changing your filters or search.'
            : 'Caretaker profiles will appear here once they are available.',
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
            child: _ProfileActionButton(
              label: primary.label,
              compact: true,
              icon: primary.icon,
              onTap: () => _runAction(primary),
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

class _CaretakerHero extends StatelessWidget {
  const _CaretakerHero({required this.total});
  final int? total;

  @override
  Widget build(BuildContext context) {
    final count = total?.toString() ?? '—';
    return Semantics(
      label: 'Caretakers. Manage your professional care team with ease. Total Caretakers: $count',
      child: ExcludeSemantics(
        child: LayoutBuilder(builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = width * 667 / 1304;
          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(21),
              boxShadow: const [
                BoxShadow(color: Color(0xFF0B4F4B), blurRadius: 0, offset: Offset(0, 4)),
                BoxShadow(color: Color(0x450B4F4B), blurRadius: 14, spreadRadius: 1, offset: Offset(0, 8)),
                BoxShadow(color: Color(0x3300807A), blurRadius: 24, spreadRadius: 2, offset: Offset(0, 10)),
                BoxShadow(color: Color(0xCCFFFFFF), blurRadius: 5, offset: Offset(0, -2)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(21),
              child: SizedBox(
                width: width, height: height,
                child: Stack(children: [
                  Positioned.fill(child: Image.asset('assets/images/caretakers_banner.png', fit: BoxFit.fill)),
                  Positioned(
                    left: width * .407, top: height * .713,
                    width: width * .058, height: height * .102,
                    child: FittedBox(fit: BoxFit.scaleDown, child: Text(count, style: TextStyle(color: const Color(0xFF1E3238), fontSize: width * .047, fontWeight: FontWeight.w800, height: 1))),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(21),
                          border: Border.all(color: const Color(0xFFC4E8E5), width: 1.4),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(19),
                              border: Border.all(color: const Color(0xEFFFFFFF), width: 1),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _CaretakerWaves extends CustomPainter {
  const _CaretakerWaves();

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
  bool shouldRepaint(covariant _CaretakerWaves oldDelegate) => false;
}

class _CaretakerArt extends StatelessWidget {
  const _CaretakerArt();

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 128,
          height: 140,
          child: CustomPaint(painter: _CaretakerArtPainter()),
        ),
      ),
    );
  }
}

class _CaretakerArtPainter extends CustomPainter {
  const _CaretakerArtPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;

    void rounded(
        double x,
        double y,
        double w,
        double h,
        double r,
        Color color,
        ) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h),
          Radius.circular(r),
        ),
        paint..color = color,
      );
    }

    canvas.drawCircle(
      const Offset(64, 70),
      60,
      paint..color = const Color(0x66AEC5CB),
    );

    // Layered profile card.
    canvas.save();
    canvas.translate(65, 65);
    canvas.rotate(0.10);
    canvas.translate(-65, -65);
    rounded(36, 22, 77, 106, 13, const Color(0xFF376A75));
    rounded(29, 15, 77, 106, 13, const Color(0xFF779BA3));
    rounded(33, 19, 69, 98, 10, const Color(0xFFFDFEFE));
    rounded(51, 9, 32, 15, 5, _dark);
    canvas.drawCircle(
      const Offset(51, 42),
      11,
      paint..color = const Color(0xFF009C95),
    );
    rounded(36, 55, 30, 14, 7, const Color(0xFF009C95));
    for (var i = 0; i < 3; i++) {
      rounded(74, 35 + i * 10.0, 21, 4, 2, const Color(0xFF658E97));
    }
    for (var i = 0; i < 2; i++) {
      rounded(40, 80 + i * 12.0, 52, 4, 2, const Color(0xFF87A7AF));
    }
    canvas.restore();

    // Medical kit in front of the profile card.
    rounded(18, 91, 22, 13, 5, const Color(0xFF376A75));
    rounded(5, 100, 50, 36, 10, const Color(0xFF376A75));
    rounded(2, 96, 50, 36, 10, const Color(0xFFE0E8EB));
    rounded(23, 103, 8, 22, 3, _purple);
    rounded(16, 110, 22, 8, 3, _purple);

    // Add profile badge.
    canvas.drawCircle(const Offset(105, 114), 21, paint..color = Colors.white);
    canvas.drawCircle(const Offset(105, 114), 18, paint..color = _purple);
    rounded(102, 103, 6, 22, 3, Colors.white);
    rounded(94, 111, 22, 6, 3, Colors.white);
  }

  @override
  bool shouldRepaint(covariant _CaretakerArtPainter oldDelegate) => false;
}

class _CaretakerFilter extends StatelessWidget {
  const _CaretakerFilter({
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
class _CaretakerSection extends StatelessWidget {
  const _CaretakerSection({required this.title, required this.count});

  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        gradient: const LinearGradient(colors: [_purple, Color(0xFFC4E8E5)]),
      ),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FAF8),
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
              child: const Icon(Icons.medical_services_outlined, color: _purple, size: 19),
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

class _CaretakerRecord extends StatelessWidget {
  const _CaretakerRecord({
    required this.title,
    required this.subtitle,
    required this.status,
    required this.isActive,
    required this.reference,
    required this.preview,
    required this.onTap,
  });

  final String title;
  final String? subtitle;
  final String? status;
  final bool isActive;
  final String reference;
  final List<String> preview;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isActive
        ? const Color(0xFF00807A)
        : const Color(0xFFA68568);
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
                  child: const Icon(Icons.medical_services_outlined, color: Colors.white, size: 23),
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
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 9,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isActive ? 'Active' : 'Inactive',
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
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
                Text('View profile', style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
                Icon(Icons.chevron_right_rounded, color: color, size: 19),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CaretakerEmpty extends StatelessWidget {
  const _CaretakerEmpty({required this.title, required this.message, required this.onRefresh});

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
            child: IgnorePointer(child: CustomPaint(painter: _CaretakerWaves())),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 20),
            child: Column(
              children: [
                const SizedBox(width: double.infinity, height: 124, child: _CaretakerArt()),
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
                _GradientButton(label: 'Refresh Caretakers', icon: Icons.refresh_rounded, onTap: onRefresh),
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
// PREMIUM FLOATING SERVER SEARCH DIALOG
// =====================================================

class _ServerSearchDialog extends StatefulWidget {
  const _ServerSearchDialog();

  @override
  State<_ServerSearchDialog> createState() => _ServerSearchDialogState();
}

class _ServerSearchDialogState extends State<_ServerSearchDialog> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _apply() {
    if (!_formKey.currentState!.validate()) return;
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
                                Text('Find caretaker profiles', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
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
                            borderSide: const BorderSide(color: Color(0xFF7FCFCA)),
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
                                side: const BorderSide(color: Color(0xFF7FCFCA)),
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


class _LocationFilterDialog extends StatefulWidget {
  const _LocationFilterDialog({required this.fields});

  final List<FormFieldSpec> fields;

  @override
  State<_LocationFilterDialog> createState() =>
      _LocationFilterDialogState();
}

class _LocationFilterDialogState extends State<_LocationFilterDialog> {
  final Map<String, dynamic> _values = {};
  final Map<String, Future<List<Option>>> _options = {};

  static const _icons = [
    Icons.map_outlined,
    Icons.location_city_outlined,
    Icons.location_on_outlined,
    Icons.home_outlined,
  ];

  @override
  void initState() {
    super.initState();
    if (widget.fields.isNotEmpty) {
      _load(widget.fields.first);
    }
  }

  void _load(FormFieldSpec field) {
    final loader = field.loadOptions;
    final values = Map<String, dynamic>.of(_values);
    _options[field.name] = loader == null
        ? Future.value(field.options ?? const <Option>[])
        : Future<List<Option>>.sync(() => loader(values));
  }

  void _select(int index, Object? value) {
    setState(() {
      final field = widget.fields[index];
      if (value == null) {
        _values.remove(field.name);
      } else {
        _values[field.name] = value;
      }

      for (final next in widget.fields.skip(index + 1)) {
        _values.remove(next.name);
        _options.remove(next.name);
      }

      if (value != null && index + 1 < widget.fields.length) {
        _load(widget.fields[index + 1]);
      }
    });
  }

  Widget _dropdown(int index) {
    final field = widget.fields[index];
    final enabled = field.dependsOn == null ||
        _values[field.dependsOn] != null;

    return FutureBuilder<List<Option>>(
      key: ValueKey(field.name),
      future: enabled ? _options[field.name] : null,
      builder: (context, snapshot) {
        final loading = enabled &&
            snapshot.connectionState == ConnectionState.waiting;
        final failed = enabled && snapshot.hasError;
        final options = enabled && !loading && !failed
            ? snapshot.data ?? const <Option>[]
            : const <Option>[];
        final selected = _values[field.name];
        final usable = enabled && !loading && !failed;
        final radius = BorderRadius.circular(12);

        return DropdownButtonFormField<Object>(
          key: ValueKey('${field.name}:${_values[field.dependsOn]}:$selected'),
          value: options.any((option) => option.value == selected)
              ? selected as Object?
              : null,
          isExpanded: true,
          dropdownColor: Colors.white,
          icon: const Icon(Icons.expand_more_rounded, color: _purple),
          items: [
            for (final option in options)
              DropdownMenuItem<Object>(
                value: option.value,
                child: Text(option.label, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: usable && options.isNotEmpty
              ? (value) => _select(index, value)
              : null,
          decoration: InputDecoration(
            hintText: loading
                ? 'Loading ${field.label.toLowerCase()}…'
                : field.label,
            errorText: failed ? 'Could not load ${field.label.toLowerCase()}' : null,
            prefixIcon: Icon(
              _icons[index % _icons.length],
              color: enabled ? _purple : const Color(0xFF618B94),
              size: 20,
            ),
            suffixIcon: failed
                ? IconButton(
              tooltip: 'Retry',
              onPressed: () => setState(() => _load(field)),
              icon: const Icon(Icons.refresh_rounded, color: _purple),
            )
                : null,
            filled: true,
            fillColor: enabled ? Colors.white : const Color(0xFFECF1F3),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(borderRadius: radius),
            enabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(color: Color(0xFF7FCFCA)),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(color: Color(0xFFBFD1D6)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(color: _purple, width: 1.5),
            ),
          ),
        );
      },
    );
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
                            Icons.location_on_outlined,
                            color: Colors.white,
                            size: 25,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Filter by location',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.text,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Find caretakers in your area',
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
                    for (var i = 0; i < widget.fields.length; i++) ...[
                      _dropdown(i),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 8),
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
                              gradient: _gradient,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: FilledButton(
                              onPressed: _values.isEmpty
                                  ? null
                                  : () => Navigator.of(context).pop(
                                Map<String, dynamic>.of(_values),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(0, 44),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(11),
                                ),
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
    );
  }
}

Future<bool> _showAddCaretakerProfile(BuildContext context) async {
  final api = context.services.caretakers;
  final lookup = context.lookup;
  final messenger = ScaffoldMessenger.of(context);
  final message = await Navigator.push<String>(
    context,
    MaterialPageRoute<String>(
      fullscreenDialog: true,
      builder: (_) => _AddCaretakerProfileForm(
        fields: [
          const FormFieldSpec(
            'user',
            'Caretaker user ID',
            type: FieldType.integer,
            required: true,
            helper: 'ID of an existing CARETAKER user. Users are created in Django admin.',
          ),
          const FormFieldSpec('employee_code', 'Employee code', required: true),
          ...caretakerProfileFields(lookup, null),
        ],
        onSubmit: (values, photo) => api.create(
          CaretakerCreateRequest.fromForm(values),
          photo,
        ),
      ),
    ),
  );
  if (message == null) return false;
  if (message.isNotEmpty) showSnack(messenger, message);
  return true;
}

class _AddCaretakerProfileForm extends StatefulWidget {
  const _AddCaretakerProfileForm({
    required this.fields,
    required this.onSubmit,
  });

  final List<FormFieldSpec> fields;
  final FormSubmit onSubmit;

  @override
  State<_AddCaretakerProfileForm> createState() => _AddCaretakerProfileFormState();
}

class _AddCaretakerProfileFormState extends State<_AddCaretakerProfileForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _text = {};
  final Json _values = <String, dynamic>{};
  final Map<String, List<Option>> _options = {};
  final Map<String, String> _optionErrors = {};
  final Map<String, int> _generation = {};
  Map<String, String> _serverErrors = {};
  String? _error;
  UploadFile? _file;
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    for (final field in widget.fields) {
      final initial = field.initial;
      switch (field.type) {
        case FieldType.dropdown:
          _values[field.name] = initial;
          break;
        case FieldType.toggle:
          _values[field.name] = initial == true;
          break;
        case FieldType.file:
        case FieldType.image:
          break;
        default:
          _values[field.name] = initial;
          _text[field.name] =
              TextEditingController(text: _display(field.type, initial));
      }
    }
    for (final field in widget.fields) {
      if (field.loadOptions != null) _loadOptions(field);
    }
  }

  @override
  void dispose() {
    for (final controller in _text.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String _display(FieldType type, Object? value) {
    if (value == null) return '';
    if (value is List) return value.join('\n');
    final text = '$value';
    if (type == FieldType.time) return Fmt.time(text) ?? '';
    if (type == FieldType.dateTime) return Fmt.dateTime(text) ?? '';
    return text;
  }

  Future<void> _loadOptions(FormFieldSpec field) async {
    setState(() {
      _options.remove(field.name);
      _optionErrors.remove(field.name);
    });
    final parent = field.dependsOn;
    final parentValue = parent == null ? null : _values[parent];
    if (parent != null && parentValue == null) {
      setState(() => _options[field.name] = <Option>[]);
      return;
    }
    try {
      final options = await field.loadOptions!(Map<String, dynamic>.of(_values));
      // Ignore a late answer for an older parent value.
      if (!mounted || (parent != null && _values[parent] != parentValue)) return;
      setState(() => _options[field.name] = options);
    } catch (error) {
      if (!mounted || (parent != null && _values[parent] != parentValue)) return;
      setState(() {
        _options[field.name] = <Option>[];
        _optionErrors[field.name] =
        error is ApiException ? error.message : 'Could not load the list.';
      });
    }
  }

  void _select(String name, Object? value) {
    setState(() => _values[name] = value);
    _reloadChildren(name);
  }

  void _reloadChildren(String parent) {
    for (final child in widget.fields.where((f) => f.dependsOn == parent)) {
      setState(() {
        _values[child.name] = null;
        _generation[child.name] = (_generation[child.name] ?? 0) + 1;
      });
      _loadOptions(child);
      _reloadChildren(child.name);
    }
  }

  Json _collect() {
    final result = <String, dynamic>{};
    for (final field in widget.fields) {
      final name = field.name;
      switch (field.type) {
        case FieldType.file:
        case FieldType.image:
          break;
        case FieldType.dropdown:
          if (_values[name] != null) result[name] = _values[name];
          break;
        case FieldType.toggle:
          result[name] = _values[name] == true;
          break;
        case FieldType.date:
        case FieldType.time:
          final text = _text[name]!.text.trim();
          if (text.isNotEmpty) {
            result[name] = field.type == FieldType.time ? '$text:00' : text;
          }
          break;
        case FieldType.dateTime:
        // Holds the API value; the controller only shows it.
          if (_values[name] != null && _text[name]!.text.isNotEmpty) {
            result[name] = _values[name];
          }
          break;
        case FieldType.integer:
          final number = int.tryParse(_text[name]!.text.trim());
          if (number != null) result[name] = number;
          break;
        case FieldType.tags:
          final lines = _text[name]!
              .text
              .split('\n')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();
          if (lines.isNotEmpty || field.initial != null) result[name] = lines;
          break;
        case FieldType.password:
          if (_text[name]!.text.isNotEmpty) result[name] = _text[name]!.text;
          break;
        case FieldType.text:
        case FieldType.multiline:
          final text = _text[name]!.text.trim();
          // An emptied optional text is sent as "" so it can be cleared.
          final hadValue = field.initial != null && '${field.initial}'.isNotEmpty;
          if (text.isNotEmpty || hadValue) result[name] = text;
          break;
        case FieldType.email:
        case FieldType.phone:
        case FieldType.decimal:
          final text = _text[name]!.text.trim();
          if (text.isNotEmpty) result[name] = text;
          break;
      }
    }
    return result;
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _serverErrors = {};
      _error = null;
    });
    if (!_formKey.currentState!.validate()) return;
    final needsFile = widget.fields.any((f) =>
    (f.type == FieldType.file || f.type == FieldType.image) && f.required);
    if (needsFile && _file == null) {
      setState(() => _error = 'Please choose a file.');
      return;
    }
    setState(() => _busy = true);
    try {
      final values = _collect();
      final message = await widget.onSubmit(values, _file);
      if (!mounted) return;
      Navigator.pop(context, message);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _serverErrors = error.fieldErrors;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Something went wrong.';
      });
    }
  }

  String? _validate(FormFieldSpec field, String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) {
      return field.required ? '${field.label} is required' : null;
    }
    if (field.validator != null) return field.validator!(value);
    switch (field.type) {
      case FieldType.email:
        return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)
            ? null
            : 'Enter a valid email';
      case FieldType.integer:
        return int.tryParse(value) == null ? 'Enter a whole number' : null;
      case FieldType.decimal:
        return double.tryParse(value) == null ? 'Enter a number' : null;
      default:
        return null;
    }
  }

  Future<void> _pickDate(FormFieldSpec field) async {
    final current = DateTime.tryParse(_text[field.name]!.text);
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => _ProfileDateDialog(
        initialDate: current,
        firstDate: DateTime(1900),
        lastDate: DateTime(2100),
      ),
    );
    if (picked != null && mounted) {
      _text[field.name]!.text = Fmt.apiDate(picked);
    }
  }

  Future<void> _pickTime(FormFieldSpec field) async {
    final parts = _text[field.name]!.text.split(':');
    final initial = parts.length >= 2
        ? TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 9,
        minute: int.tryParse(parts[1]) ?? 0)
        : const TimeOfDay(hour: 9, minute: 0);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      _text[field.name]!.text = '${Fmt.two(picked.hour)}:${Fmt.two(picked.minute)}';
    }
  }

  Future<void> _pickDateTime(FormFieldSpec field) async {
    final current =
        DateTime.tryParse('${_values[field.name] ?? ''}')?.toLocal() ??
            DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(current));
    if (time == null) return;
    // UTC keeps the moment correct whatever the server time zone is.
    final value =
    DateTime(date.year, date.month, date.day, time.hour, time.minute)
        .toUtc()
        .toIso8601String();
    _values[field.name] = value;
    _text[field.name]!.text = Fmt.dateTime(value) ?? '';
  }

  InputDecoration _decoration(FormFieldSpec field, {Widget? suffix}) =>
      InputDecoration(
        labelText: '${field.label}${field.required ? ' *' : ''}',
        filled: true,
        fillColor: const Color(0xFFF3F7F8),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFB1C7CC)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFB1C7CC)),
        ),
        helperText: field.helper,
        helperMaxLines: 4,
        errorText: _serverErrors[field.name],
        errorMaxLines: 4,
        suffixIcon: suffix,
      );

  Widget _build(FormFieldSpec field) {
    switch (field.type) {
      case FieldType.toggle:
        return SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(field.label),
          subtitle: field.helper == null ? null : Text(field.helper!),
          value: _values[field.name] == true,
          onChanged: (v) => setState(() => _values[field.name] = v),
        );
      case FieldType.file:
      case FieldType.image:
        return OutlinedButton.icon(
          icon: const Icon(Icons.upload_file),
          label: Text(
            _file?.toString() ??
                '${field.label}${field.required ? ' *' : ''} (max 2.5 MB)',
            overflow: TextOverflow.ellipsis,
          ),
          onPressed: () async {
            final file = await pickUpload(context,
                imageOnly: field.type == FieldType.image);
            if (file != null && mounted) setState(() => _file = file);
          },
        );
      case FieldType.dropdown:
        return _dropdown(field);
      case FieldType.date:
      case FieldType.time:
      case FieldType.dateTime:
        return TextFormField(
          controller: _text[field.name],
          readOnly: true,
          decoration: _decoration(
            field,
            suffix: Icon(field.type == FieldType.time
                ? Icons.schedule
                : Icons.calendar_today_outlined),
          ),
          validator: (v) => field.required && (v ?? '').isEmpty
              ? '${field.label} is required'
              : null,
          onTap: () {
            if (field.type == FieldType.date) {
              _pickDate(field);
            } else if (field.type == FieldType.time) {
              _pickTime(field);
            } else {
              _pickDateTime(field);
            }
          },
        );
      default:
        final multi = field.type == FieldType.multiline ||
            field.type == FieldType.tags;
        return TextFormField(
          controller: _text[field.name],
          obscureText: field.type == FieldType.password,
          minLines: multi ? 3 : 1,
          maxLines: multi ? 6 : 1,
          keyboardType: switch (field.type) {
            FieldType.email => TextInputType.emailAddress,
            FieldType.phone => TextInputType.phone,
            FieldType.integer => TextInputType.number,
            FieldType.decimal =>
            const TextInputType.numberWithOptions(decimal: true),
            FieldType.multiline || FieldType.tags => TextInputType.multiline,
            _ => TextInputType.text,
          },
          decoration: _decoration(field),
          validator: (v) => _validate(field, v),
        );
    }
  }

  Widget _dropdown(FormFieldSpec field) {
    final loaded = field.loadOptions == null
        ? (field.options ?? <Option>[])
        : _options[field.name];
    if (loaded == null) {
      return InputDecorator(
        decoration: _decoration(field),
        child: const Text('Loading...'),
      );
    }
    final value = _values[field.name];
    final items = <Option>[
      ...loaded,
      if (value != null && !loaded.any((o) => o.value == value))
        Option(value, '#$value'),
    ];
    return DropdownButtonFormField<Object>(
      key: ValueKey<String>(
          '${field.name}-${_generation[field.name] ?? 0}-${items.length}'),
      initialValue: value,
      isExpanded: true,
      decoration: _decoration(
        field,
        suffix: !field.required && value != null
            ? IconButton(
          icon: const Icon(Icons.clear, size: 18),
          onPressed: () {
            _generation[field.name] =
                (_generation[field.name] ?? 0) + 1;
            _select(field.name, null);
          },
        )
            : null,
      ).copyWith(
          errorText: _serverErrors[field.name] ?? _optionErrors[field.name]),
      items: [
        for (final option in items)
          DropdownMenuItem<Object>(
            value: option.value,
            child: Text(option.label, overflow: TextOverflow.ellipsis),
          ),
      ],
      validator: (v) =>
      field.required && v == null ? '${field.label} is required' : null,
      onChanged: _busy ||
          (field.dependsOn != null && _values[field.dependsOn] == null)
          ? null
          : (v) => _select(field.name, v),
    );
  }

  FormFieldSpec _field(String name) =>
      widget.fields.firstWhere((field) => field.name == name);

  Widget _pair(String first, String second) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 280 ||
            MediaQuery.textScalerOf(context).scale(14) > 18) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _build(_field(first)),
              const SizedBox(height: 12),
              _build(_field(second)),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _build(_field(first))),
            const SizedBox(width: 10),
            Expanded(child: _build(_field(second))),
          ],
        );
      },
    );
  }

  Widget _section(String title, String number, IconData icon, List<Widget> fields) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF9DB8BE),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Color(0x19254752), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF9DB8BE)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _lavender,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: _purple, size: 21),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(title, style: const TextStyle(
                    color: _dark, fontSize: 15, fontWeight: FontWeight.w700,
                  )),
                ),
                Text(number, style: const TextStyle(color: Color(0xFF009C95))),
              ],
            ),
            const Divider(height: 24, color: Color(0xFFCCDBDE)),
            for (int i = 0; i < fields.length; i++) ...[
              if (i != 0) const SizedBox(height: 14),
              fields[i],
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _pickPhoto() async {
    if (_busy) return;
    final file = await pickUpload(context, imageOnly: true);
    if (file != null && mounted) setState(() => _file = file);
  }

  Widget _photoBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(
        color: _dark,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(
          color: Color(0x4000807A), blurRadius: 12, offset: Offset(0, 5),
        )],
      ),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          gradient: _gradient,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFA0BAC0)),
        ),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xCCFFFFFF)),
          ),
          child: Row(
            children: [
              Semantics(
                button: true,
                label: 'Upload profile photo',
                child: InkWell(
                  onTap: _busy ? null : _pickPhoto,
                  borderRadius: BorderRadius.circular(18),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 78,
                        height: 78,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0E8EB),
                          border: Border.all(color: Colors.white, width: 2),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: _file == null
                            ? const Icon(Icons.person_rounded, size: 50, color: Color(0xFF4D7C86))
                            : Image.memory(
                          _file!.bytes,
                          fit: BoxFit.cover,
                          errorBuilder: (_, error, stack) => const Icon(
                            Icons.person_rounded, size: 50, color: _purple,
                          ),
                        ),
                      ),
                      Positioned(
                        right: -5,
                        bottom: -3,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: _purple,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(Icons.camera_alt_outlined, color: Colors.white, size: 15),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('PROFILE REGISTRATION', style: TextStyle(
                      color: Color(0xFFC8D8DD), fontSize: 10, letterSpacing: 1,
                    )),
                    const SizedBox(height: 5),
                    const Text('New caretaker', style: TextStyle(
                      color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800,
                    )),
                    const Text('Create a professional profile', style: TextStyle(
                      color: Color(0xFFDBE5E8), fontSize: 12,
                    )),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _busy ? null : _pickPhoto,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: const Color(0x22FFFFFF),
                        side: const BorderSide(color: Color(0x88FFFFFF)),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                        minimumSize: const Size(0, 36),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                      ),
                      child: Row(
                        children: [
                          Expanded(child: Text(
                            _file == null ? 'Upload photo' : 'Change photo',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                          )),
                          const SizedBox(width: 4),
                          const Text('Max 2.5 MB', style: TextStyle(fontSize: 10)),
                        ],
                      ),
                    ),
                    if (_file != null)
                      Text(_file!.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 11)),
                  ],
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
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: const Color(0xFFE8EEF0),
        appBar: PageAppBar('Add caretaker profile'),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: AbsorbPointer(
                          absorbing: _busy,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _photoBanner(),
                              _section('Account information', '01', Icons.badge_outlined, [
                                _build(_field('user')),
                                _build(_field('employee_code')),
                              ]),
                              _section('Personal information', '02', Icons.person_outline, [
                                _pair('date_of_birth', 'gender'),
                              ]),
                              _section('Professional information', '03', Icons.medical_services_outlined, [
                                _pair('qualification', 'experience_years'),
                                _build(_field('skills')),
                                _build(_field('languages')),
                              ]),
                              _section('Address & location', '04', Icons.location_on_outlined, [
                                _build(_field('address')),
                                _pair('state', 'district'),
                                _pair('taluka', 'village'),
                                _build(_field('pincode')),
                              ]),
                              _section('Emergency & joining details', '05', Icons.phone_outlined, [
                                _build(_field('emergency_contact_name')),
                                _build(_field('emergency_contact_number')),
                                _build(_field('joining_date')),
                              ]),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_error != null) ...[
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 90),
                          child: SingleChildScrollView(
                            child: Text(_error!, style: const TextStyle(color: AppColors.danger)),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      _ProfileActionButton(
                        label: _busy ? 'Saving...' : 'Save Profile',
                        busy: _busy,
                        onTap: _submit,
                      ),
                    ],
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

class _ProfileActionButton extends StatelessWidget {
  const _ProfileActionButton({
    required this.label,
    required this.onTap,
    this.icon,
    this.busy = false,
    this.compact = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool busy;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: _dark,
        borderRadius: BorderRadius.circular(13),
        boxShadow: const [BoxShadow(
          color: Color(0x3300807A), blurRadius: 9, offset: Offset(0, 4),
        )],
      ),
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          gradient: _gradient,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: Colors.white, width: 1.5),
        ),
        child: Material(
          color: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(9),
            side: const BorderSide(color: Color(0x99FFFFFF)),
          ),
          child: InkWell(
            onTap: busy ? null : onTap,
            borderRadius: BorderRadius.circular(9),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 9 : 12,
                vertical: compact ? 6 : 9,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (busy) ...[
                    const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white,
                    )),
                    const SizedBox(width: 8),
                  ] else if (icon != null) ...[
                    Container(
                      padding: EdgeInsets.all(compact ? 3 : 4),
                      decoration: BoxDecoration(
                        color: const Color(0x33FFFFFF),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Icon(icon, color: Colors.white, size: compact ? 15 : 16),
                    ),
                    SizedBox(width: compact ? 6 : 8),
                  ],
                  Text(label, style: const TextStyle(
                    color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700,
                  )),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileDateDialog extends StatefulWidget {
  const _ProfileDateDialog({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
  });

  final DateTime? initialDate;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  State<_ProfileDateDialog> createState() =>
      _ProfileDateDialogState();
}

class _ProfileDateDialogState
    extends State<_ProfileDateDialog> {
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

  Future<void> _pickYear() async {
    final year = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select year'),
        content: SizedBox(
          width: 300,
          height: 300,
          child: YearPicker(
            firstDate: widget.firstDate,
            lastDate: widget.lastDate,
            selectedDate: _month,
            onChanged: (date) => Navigator.pop(context, date.year),
          ),
        ),
      ),
    );
    if (!mounted || year == null) return;
    final next = DateTime(year, _month.month);
    setState(() => _month = _monthAllowed(next)
        ? next
        : DateTime(year, widget.lastDate.month));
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
                child: TextButton(
                  onPressed: _pickYear,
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
                                'Choose a profile date',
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
