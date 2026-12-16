import 'package:flutter/material.dart';

import '../../api/api_exception.dart';
import '../../models/payments/payment_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../utils/constants.dart';
import '../../widgets/loaders/state_views.dart';
import '../../widgets/tables/resource_config.dart';
import '../shared/payment_resources.dart';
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

class AdminPaymentsScreen extends StatefulWidget {
  const AdminPaymentsScreen({super.key});

  @override
  State<AdminPaymentsScreen> createState() =>
      _AdminPaymentsScreenState();
}

class _AdminPaymentsScreenState extends State<AdminPaymentsScreen> {
  static const int _pageSize = 100;

  late final ResourceConfig<PaymentModel> _config;
  final TextEditingController _search = TextEditingController();

  late Loader<PaymentModel> _loader;
  String? _filter;
  DateTime? _selectedDate;
  String? _selectedStatus;
  int? _total;
  List<PaymentModel>? _items;
  String? _error;
  int _visible = _pageSize;
  int _request = 0;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _config = paymentConfig(context);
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

  List<PaymentModel>? get _filtered {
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

  Future<void> _open(PaymentModel item) async {
    var changed = false;
    try {
      changed = await _config.onOpen?.call(item) ?? false;
    } catch (_) {
      // The detail screen can still be opened.
    }
    if (!mounted) return;

    final acted = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ResourceDetailScreen<PaymentModel>(config: _config, item: item),
      ),
    );

    if (mounted && (changed || acted == true)) {
      await _reload();
    }
  }

  Future<void> _applyFilter(ListFilter<PaymentModel> filter) async {
    final api = context.services.payments;
    Loader<PaymentModel>? loader;
    DateTime? selectedDate;
    String? selectedStatus;
    if (filter.label == 'Payment date') {
      final date = await showDialog<DateTime>(
        context: context,
        builder: (_) => _PaymentDateDialog(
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
        builder: (_) => _PaymentStatusDialog(selected: _selectedStatus),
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
    if (label == 'Payment date' && _selectedDate != null) {
      return Fmt.date(_selectedDate!.toIso8601String()) ?? label;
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
        _PaymentHero(total: _total),
        const SizedBox(height: 12),
        SearchFilterBar(
          controller: _search, hintText: 'Search payments…',
          onChanged: (_) => setState(() => _visible = _pageSize), onRefresh: _reload,
          options: [
          if (_config.filters.isNotEmpty) SearchFilterOption(label: 'All', selected: _filter == null, onTap: _clearFilter),
          for (final filter in _config.filters)
            SearchFilterOption(label: filter.label, activeLabel: _filterLabel(context, filter.label), selected: _filter == filter.label, onTap: () => _applyFilter(filter)),
          ],
        ),
        const SizedBox(height: 12),
        _PaymentSection(
          title: _search.text.trim().isEmpty
              ? 'Payments'
              : 'Matching Payments',
          count: count,
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = _filtered;
    final shown = all?.take(_visible).toList() ?? <PaymentModel>[];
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
      state = _PaymentEmpty(
        title: searching ? 'No matching payments.' : _config.emptyMessage,
        message: searching
            ? 'Try changing your search text.'
            : 'Payment records will appear here.',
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
              child: _PaymentRecord(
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

class _PaymentSection extends StatelessWidget {
  const _PaymentSection({required this.title, required this.count});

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
                    Icons.payments_outlined,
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

class _PaymentFilter extends StatelessWidget {
  const _PaymentFilter({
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
    final button = FilterPill(
      label: label,
      icon: icon,
      selected: selected,
      onTap: onTap,
      margin: EdgeInsets.zero,
    );
    return button;
  }
}




// K2 glossy payment banner. The count remains linked to the existing loader.
class _PaymentHero extends StatelessWidget {
  const _PaymentHero({required this.total});
  final int? total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(2, 2, 2, 6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF86A7AE), Color(0xFF2E5A66), _dark],
        ),
        borderRadius: BorderRadius.circular(21),
        boxShadow: const [
          BoxShadow(color: Color(0x500B4F4B), blurRadius: 13, offset: Offset(0, 6)),
        ],
      ),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, Color(0xFFD1DEE2), Color(0xFFA8C0C6), Color(0xFF638C95)],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: Stack(
          children: [
            const Positioned.fill(child: CustomPaint(painter: _K2ReflectionPainter())),
            Padding(
              padding: const EdgeInsets.all(12),
              child: LayoutBuilder(
                builder: (context, constraints) => Row(
                  children: [
                    SizedBox(
                      width: (constraints.maxWidth * .32).clamp(64.0, 112.0).toDouble(),
                      height: 128,
                      child: const CustomPaint(painter: _K2CardsPainter()),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'SMART TRANSACTIONS',
                            style: TextStyle(color: Color(0xFF31606C), fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1),
                          ),
                          const SizedBox(height: 7),
                          const FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text('Payments', style: TextStyle(color: _dark, fontSize: 25, fontWeight: FontWeight.w800)),
                          ),
                          const SizedBox(height: 5),
                          const Text('Monitor payment records', style: TextStyle(color: Color(0xFF2F5C68), fontSize: 12)),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.fromLTRB(9, 5, 5, 5),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFF87A7AF), Color(0xFF356773), Color(0xFF254752), Color(0xFF1B333B)],
                              ),
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(color: Colors.white, width: 1.5),
                              boxShadow: const [BoxShadow(color: Color(0x400B4F4B), blurRadius: 4, offset: Offset(0, 3))],
                            ),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text('Total Payments', maxLines: 1, style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Container(
                                  constraints: const BoxConstraints(minWidth: 28, maxWidth: 64),
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(7)),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(total?.toString() ?? '—', style: const TextStyle(color: _dark, fontSize: 23, fontWeight: FontWeight.w800)),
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
            ),
          ],
        ),
      ),
    );
  }
}

class _K2ReflectionPainter extends CustomPainter {
  const _K2ReflectionPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final reflection = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * .17)
      ..quadraticBezierTo(size.width * .55, -5, 0, size.height * .62)
      ..close();
    canvas.drawPath(reflection, Paint()..shader = const LinearGradient(colors: [Color(0xCFFFFFFF), Color(0x00FFFFFF)], begin: Alignment.topLeft, end: Alignment.bottomRight).createShader(Offset.zero & size));
    final stripe = Path()
      ..moveTo(size.width * .59, 0)
      ..lineTo(size.width * .77, 0)
      ..lineTo(size.width, size.height * .65)
      ..lineTo(size.width, size.height * .9)
      ..close();
    canvas.drawPath(stripe, Paint()..color = const Color(0x38FFFFFF));
  }

  @override
  bool shouldRepaint(covariant _K2ReflectionPainter oldDelegate) => false;
}

class _K2CardsPainter extends CustomPainter {
  const _K2CardsPainter();
  static const _metal = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Colors.white, Color(0xFF99B5BB), Color(0xFFF0FAF8), Color(0xFF3B6D78), Color(0xFFBDD0D4)],
  );
  static const _crystal = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF87A7AF), Color(0xFF356773), Color(0xFF254752), Color(0xFF1B333B)],
  );

  @override
  void paint(Canvas canvas, Size size) {
    final scale = (size.width / 116 < size.height / 140) ? size.width / 116 : size.height / 140;
    canvas.save();
    canvas.translate((size.width - 116 * scale) / 2, (size.height - 140 * scale) / 2);
    canvas.scale(scale);
    final base = const Rect.fromLTWH(5, 119, 101, 19);
    canvas.drawOval(base.shift(const Offset(0, 4)), Paint()..color = const Color(0xFF00807A));
    canvas.drawOval(base, Paint()..shader = _metal.createShader(base));
    for (var i = 0; i < 3; i++) {
      canvas.save();
      canvas.translate(10.0 + i * 5, 16.0 + i * 15);
      canvas.translate(42, 32);
      canvas.rotate(-.27 + i * .18);
      canvas.translate(-42, -32);
      final card = RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 84, 65), const Radius.circular(11));
      canvas.drawRRect(card.shift(const Offset(0, 4)), Paint()..color = _dark);
      canvas.drawRRect(card, Paint()..shader = (i == 2 ? _crystal : _metal).createShader(card.outerRect));
      canvas.drawRRect(card, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.5);
      final inner = card.deflate(4);
      canvas.drawRRect(inner, Paint()..color = const Color(0x99FFFFFF)..style = PaintingStyle.stroke..strokeWidth = .8);
      final shine = Path()..moveTo(5, 8)..lineTo(79, 8)..lineTo(79, 20)..quadraticBezierTo(39, 35, 5, 24)..close();
      canvas.drawPath(shine, Paint()..shader = const LinearGradient(colors: [Color(0xBFFFFFFF), Color(0x00FFFFFF)], begin: Alignment.topCenter, end: Alignment.bottomCenter).createShader(card.outerRect));
      final chip = RRect.fromRectAndRadius(const Rect.fromLTWH(11, 15, 20, 15), const Radius.circular(4));
      canvas.drawRRect(chip, Paint()..shader = _metal.createShader(chip.outerRect));
      final chipLine = Paint()..color = const Color(0xFF40717C)..strokeWidth = .8;
      canvas.drawLine(const Offset(11, 22), const Offset(31, 22), chipLine);
      canvas.drawLine(const Offset(21, 15), const Offset(21, 30), chipLine);
      final line = Paint()..color = const Color(0xDDFFFFFF)..strokeWidth = 3..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(11, 42), const Offset(69, 42), line);
      canvas.drawLine(const Offset(11, 51), const Offset(47, 51), line);
      canvas.restore();
    }
    const center = Offset(84, 105);
    canvas.drawCircle(center.translate(0, 4), 24, Paint()..color = _dark);
    canvas.drawCircle(center, 24, Paint()..shader = _metal.createShader(Rect.fromCircle(center: center, radius: 24)));
    canvas.drawCircle(center, 24, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.6);
    canvas.drawCircle(center, 18, Paint()..shader = _crystal.createShader(Rect.fromCircle(center: center, radius: 18)));
    final rupee = TextPainter(text: const TextSpan(text: '₹', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)), textDirection: TextDirection.ltr)..layout();
    rupee.paint(canvas, center - Offset(rupee.width / 2, rupee.height / 2));
    for (final point in const [Offset(8, 21), Offset(103, 17), Offset(110, 75)]) {
      final spark = Path()..moveTo(point.dx, point.dy - 6)..quadraticBezierTo(point.dx + 1, point.dy - 1, point.dx + 6, point.dy)..quadraticBezierTo(point.dx + 1, point.dy + 1, point.dx, point.dy + 6)..quadraticBezierTo(point.dx - 1, point.dy + 1, point.dx - 6, point.dy)..quadraticBezierTo(point.dx - 1, point.dy - 1, point.dx, point.dy - 6)..close();
      canvas.drawPath(spark, Paint()..color = Colors.white);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _K2CardsPainter oldDelegate) => false;
}

class _PaymentEmpty extends StatelessWidget {
  const _PaymentEmpty({required this.title, required this.message, required this.onRefresh});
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
      Container(width: 38, height: 38, decoration: BoxDecoration(color: _lavender, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.payments_outlined, color: _purple, size: 22)),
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

class _PaymentRecord extends StatelessWidget {
  const _PaymentRecord({required this.item, required this.onTap});
  final PaymentModel item;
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
              Container(width: 40, height: 40, decoration: BoxDecoration(gradient: _gradient, borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.payments_outlined, color: Colors.white, size: 23)),
              const SizedBox(width: 10),
              Expanded(child: Text(Fmt.money(item.amount) ?? '—', style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 15))),
              if (status.isNotEmpty) StatusChip(status),
            ]),
            const SizedBox(height: 10),
            Text(paymentPurpose(item), style: const TextStyle(color: AppColors.text, fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 5),
            Text(item.customerEmail, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _PaymentValue(label: 'Payment method', value: Fmt.label(item.paymentMethod))),
              const SizedBox(width: 8),
              Expanded(child: _PaymentValue(label: 'Created date', value: Fmt.date(item.createdAt) ?? '—')),
            ]),
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Row(children: [
              const Spacer(),
              const Text('View details', style: TextStyle(color: _dark, fontWeight: FontWeight.w600, fontSize: 12)),
              const Icon(Icons.chevron_right_rounded, color: _purple, size: 18),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _PaymentValue extends StatelessWidget {
  const _PaymentValue({required this.label, required this.value});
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

class _PaymentDateDialog extends StatefulWidget {
  const _PaymentDateDialog({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
  });

  final DateTime? initialDate;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  State<_PaymentDateDialog> createState() =>
      _PaymentDateDialogState();
}

class _PaymentDateDialogState
    extends State<_PaymentDateDialog> {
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
                                'Filter payment records',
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


class _PaymentStatusDialog extends StatelessWidget {
  const _PaymentStatusDialog({required this.selected});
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
                Container(width: 40, height: 40, decoration: BoxDecoration(gradient: _gradient, borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.payments_outlined, color: Colors.white)),
                const SizedBox(width: 10),
                const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Select status', style: TextStyle(color: AppColors.text, fontSize: 18, fontWeight: FontWeight.w700)),
                  Text('Filter payment records', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                ])),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: _purple), tooltip: 'Close'),
              ]),
              const SizedBox(height: 12),
              for (final status in Choices.paymentStatus)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: selected == status ? _lavender : Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: selected == status ? _purple : const Color(0xFFC4E8E5))),
                    child: ListTile(
                      onTap: () => Navigator.pop(context, status),
                      leading: Icon(_paymentStatusIcon(status), color: AppColors.status(status)),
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

IconData _paymentStatusIcon(String status) {
  switch (status) {
    case 'SUCCESS':
      return Icons.check_circle_outline_rounded;
    case 'FAILED':
      return Icons.cancel_outlined;
    case 'REFUND_PENDING':
      return Icons.hourglass_empty_rounded;
    case 'REFUNDED':
      return Icons.undo_rounded;
    default:
      return Icons.schedule_rounded;
  }
}
