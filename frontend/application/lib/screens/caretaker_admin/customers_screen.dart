import 'package:flutter/material.dart';
import '../../widgets/common/filter_pill.dart';

import '../../api/api_exception.dart';
import '../../models/customer/customer_summary.dart';
import '../../utils/app_colors.dart';
import '../../widgets/loaders/state_views.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_detail.dart';
import '../shared/customer_resources.dart';

const _purple = Color(0xFF00807A);
const _dark = Color(0xFF0B4F4B);
const _lavender = Color(0xFFC4E8E5);
const _gradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF009C95), _purple, _dark],
);

class AdminCustomersScreen extends StatefulWidget {
  const AdminCustomersScreen({super.key});

  @override
  State<AdminCustomersScreen> createState() =>
      _AdminCustomersScreenState();
}

class _AdminCustomersScreenState extends State<AdminCustomersScreen> {
  static const int _pageSize = 100;

  late final ResourceConfig<CustomerSummary> _config;
  final TextEditingController _search = TextEditingController();

  List<CustomerSummary>? _items;
  String? _error;
  int _visible = _pageSize;
  int _request = 0;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _config = customerSummaryConfig(context);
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
      final items = await _config.load();
      if (!mounted || request != _request) return;
      setState(() {
        _items = items;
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

  List<CustomerSummary>? get _filtered {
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

  Future<void> _open(CustomerSummary item) async {
    var changed = false;
    try {
      changed = await _config.onOpen?.call(item) ?? false;
    } catch (_) {
      // The detail screen can still be opened.
    }
    if (!mounted) return;

    final acted = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ResourceDetailScreen<CustomerSummary>(
          config: _config,
          item: item,
        ),
      ),
    );

    if (mounted && (changed || acted == true)) {
      await _reload();
    }
  }

  Widget _header(int? count) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CustomerHero(total: _items?.length),
        const SizedBox(height: 14),
        const _ViewOnlyNotice(),
        const SizedBox(height: 12),
        SearchFilterBar(
          controller: _search, hintText: 'Search customers…',
          onChanged: (_) => setState(() => _visible = _pageSize), onRefresh: _reload,
          options: [
          ],
        ),
        const SizedBox(height: 13),
        _CustomerSection(
          title: _search.text.trim().isEmpty
              ? 'Customers'
              : 'Matching Customers',
          count: count,
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = _filtered;
    final shown = all?.take(_visible).toList() ?? <CustomerSummary>[];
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
      state = _CustomerEmpty(
        title: searching ? 'No matching customers.' : _config.emptyMessage,
        message: searching
            ? 'Try changing your search text.'
            : 'Customer activity will appear here.',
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
              child: _CustomerRecord(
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
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFDCE6E8),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFA7BFC5)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: _purple, size: 20),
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
                SizedBox(height: 3),
                Text(
                  'Only customers with care requests, subscriptions or payments are shown. A complete customer list is not available.',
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

class _CustomerHero extends StatelessWidget {
  const _CustomerHero({required this.total});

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
                child: CustomPaint(painter: _CustomerWaves()),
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
                          'CUSTOMER MANAGEMENT',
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
                        'Customers',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'View customer profiles and care activity.',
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
                                Icons.people_outline,
                                color: Colors.white,
                                size: 17,
                              ),
                              const SizedBox(width: 5),
                              const Text(
                                'Total Customers',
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
                    child: _CustomerArt(),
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

class _CustomerWaves extends CustomPainter {
  const _CustomerWaves();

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
  bool shouldRepaint(covariant _CustomerWaves oldDelegate) => false;
}

class _CustomerArt extends StatelessWidget {
  const _CustomerArt();

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 128,
          height: 140,
          child: CustomPaint(painter: _CustomerArtPainter()),
        ),
      ),
    );
  }
}

class _CustomerArtPainter extends CustomPainter {
  const _CustomerArtPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;

    void rounded(
        double x,
        double y,
        double width,
        double height,
        double radius,
        Color color,
        ) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, width, height),
          Radius.circular(radius),
        ),
        paint..color = color,
      );
    }

    canvas.drawCircle(
      const Offset(64, 70),
      58,
      paint..color = const Color(0x66AEC5CB),
    );

    // Rear customer profile card.
    canvas.save();
    canvas.translate(46, 70);
    canvas.rotate(-0.22);
    canvas.translate(-46, -70);
    rounded(9, 24, 77, 98, 12, const Color(0xFF3C6E79));
    rounded(6, 20, 77, 98, 12, const Color(0xFF7297A0));
    canvas.drawCircle(
      const Offset(44, 47),
      13,
      paint..color = const Color(0xFF366874),
    );
    rounded(23, 62, 42, 21, 10, const Color(0xFF366874));
    canvas.restore();

    // Front customer profile card.
    canvas.save();
    canvas.translate(77, 67);
    canvas.rotate(0.12);
    canvas.translate(-77, -67);
    rounded(40, 19, 79, 105, 13, const Color(0xFF376A75));
    rounded(35, 13, 79, 105, 13, const Color(0xFF779BA3));
    rounded(38, 16, 73, 99, 11, const Color(0xFFFDFEFE));
    canvas.drawCircle(
      const Offset(74, 42),
      14,
      paint..color = const Color(0xFF009C95),
    );
    rounded(52, 59, 44, 22, 11, const Color(0xFF009C95));
    rounded(51, 91, 47, 5, 2.5, const Color(0xFF658E97));
    rounded(57, 101, 35, 4, 2, const Color(0xFF87A7AF));
    canvas.restore();

    // Decorative customer activity badge.
    canvas.drawCircle(const Offset(106, 119), 19, paint..color = Colors.white);
    canvas.drawCircle(const Offset(106, 119), 16, paint..color = _purple);
    final tick = Path()
      ..moveTo(99, 119)
      ..lineTo(104, 124)
      ..lineTo(113, 114);
    canvas.drawPath(
      tick,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _CustomerArtPainter oldDelegate) => false;
}

class _CustomerSection extends StatelessWidget {
  const _CustomerSection({required this.title, required this.count});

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
              child: const Icon(Icons.people_outline, color: _purple, size: 19),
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

class _CustomerRecord extends StatelessWidget {
  const _CustomerRecord({
    required this.item,
    required this.onTap,
  });

  final CustomerSummary item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final email = item.email.trim();
    final initial = email.isEmpty ? '?' : email[0].toUpperCase();

    return _RaisedSurface(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 45,
                  height: 45,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: _gradient,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        email.isEmpty ? 'Customer' : email,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: _purple),
              ],
            ),
            const Divider(height: 22, color: Color(0xFFC1D3D8)),
            LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 260 ||
                    MediaQuery.textScalerOf(context).scale(12) > 16;
                final metrics = <Widget>[
                  _ActivityMetric(
                    label: 'Requests',
                    value: item.careRequests,
                    color: _purple,
                  ),
                  _ActivityMetric(
                    label: 'Subscriptions',
                    value: item.subscriptions,
                    color: const Color(0xFF5CC4BE),
                  ),
                  _ActivityMetric(
                    label: 'Payments',
                    value: item.payments,
                    color: const Color(0xFF00807A),
                  ),
                ];
                if (compact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final metric in metrics)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: metric,
                        ),
                    ],
                  );
                }
                return Row(
                  children: [
                    for (var i = 0; i < metrics.length; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Expanded(child: metrics[i]),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityMetric extends StatelessWidget {
  const _ActivityMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
      decoration: BoxDecoration(
        color: Color.lerp(color, Colors.white, 0.88),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$value',
            style: TextStyle(
              color: color,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color.lerp(color, Colors.black, 0.2),
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomerEmpty extends StatelessWidget {
  const _CustomerEmpty({required this.title, required this.message, required this.onRefresh});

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
            child: IgnorePointer(child: CustomPaint(painter: _CustomerWaves())),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 20),
            child: Column(
              children: [
                const SizedBox(width: double.infinity, height: 124, child: _CustomerArt()),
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
                _GradientButton(label: 'Refresh Customers', icon: Icons.refresh_rounded, onTap: onRefresh),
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
