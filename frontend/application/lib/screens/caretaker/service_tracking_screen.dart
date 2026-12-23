import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../models/service_tracking/service_tracking_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/cards/service_banner.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/tracking_resources.dart';

class CaretakerServiceTrackingScreen extends StatefulWidget {
  const CaretakerServiceTrackingScreen({super.key});

  @override
  State<CaretakerServiceTrackingScreen> createState() =>
      _CaretakerServiceTrackingScreenState();
}

class _CaretakerServiceTrackingScreenState
    extends State<CaretakerServiceTrackingScreen> {
  Future<void> Function()? _refresh;
  bool _openingForm = false;

  Future<void> _start() async {
    if (_openingForm) return;
    setState(() => _openingForm = true);
    try {
      final started = await startServiceForm(context);
      if (started && mounted) await _refresh?.call();
    } finally {
      if (mounted) setState(() => _openingForm = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ResourcePage<ServiceTrackingModel>(
            config: trackingConfig(context, showStartAction: false),
            headerBuilder: (context, search, onSearch, refresh, _, visible, _) {
              _refresh = refresh;
              final theme = Theme.of(context).textTheme;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const ServiceBanner(
                    titlePrefix: 'Track Your',
                    message: 'Monitor your service activity from start to completion.',
                    artwork: ServiceBannerArt.tracking,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: search,
                          onChanged: (_) => onSearch(),
                          decoration: InputDecoration(
                            hintText: tr('Search assignment / service…'),
                            prefixIcon: Icon(Icons.search_rounded),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _TrackingRefreshButton(onRefresh: refresh),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      const Icon(Icons.layers_outlined, color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      Expanded(child: Text('Service Records', style: theme.titleMedium)),
                      if (visible != null)
                        TonalPill('$visible ${visible == 1 ? 'record' : 'records'}'),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
              );
            },
            recordBuilder: (_, record, onOpen) =>
                _ServiceRecordCard(record: record, onOpen: onOpen),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
          child: ServiceStartButton(
            label: 'Start Service',
            busy: _openingForm,
            onPressed: _start,
          ),
        ),
      ],
    );
  }
}

class _ServiceRecordCard extends StatelessWidget {
  const _ServiceRecordCard({required this.record, required this.onOpen});

  final ServiceTrackingModel record;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final started = _localTime(record.startedAt);
    final ended = _localTime(record.endedAt);
    final time = switch ((started, ended)) {
      (final String start, final String end) => '$start – $end',
      (final String start, _) => 'Started $start',
      (_, final String end) => 'Ended $end',
      _ => null,
    };
    final date = Fmt.date(record.serviceDate);
    const violet = Color(0xFF2BAE9F);
    final radius = BorderRadius.circular(18);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.only(left: 3, bottom: 2),
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFB296CA), Color(0xFF72599D)],
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x302BAE9F), blurRadius: 12,
              offset: Offset(0, 5)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: const Color(0xFFDBD4E6)),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white, Color(0xFFF5F2F8)],
            ),
          ),
          child: InkWell(
            onTap: onOpen,
            child: Stack(
              children: [
                Positioned(
                  top: -32, right: -18,
                  child: IgnorePointer(
                    child: Container(
                      width: 100, height: 58,
                      decoration: BoxDecoration(
                        color: const Color(0x222BAE9F),
                        borderRadius: BorderRadius.circular(50),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0, left: 48,
                  child: Container(
                    width: 78, height: 3,
                    decoration: const BoxDecoration(
                      color: Color(0xFFB195CA),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(5)),
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 100),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 42, height: 48,
                          child: CustomPaint(
                            painter: _ServiceHexagonPainter(),
                            child: const Center(
                              child: Icon(Icons.work_outline_rounded,
                                  color: violet, size: 23),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(width: 1, height: 48,
                            color: const Color(0xFFDED8E8)),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 6, runSpacing: 5,
                                children: [
                                  Text(Fmt.assignmentLabel(record.assignmentId),
                                      style: theme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.w800)),
                                  StatusChip(record.status),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 9, runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (date != null && date.isNotEmpty)
                                    _metadata(Icons.calendar_month_outlined, date, theme),
                                  if (time != null)
                                    _metadata(Icons.schedule_rounded, time, theme),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 5),
                        const CircleAvatar(
                          radius: 13,
                          backgroundColor: Color(0xFFEEEAF4),
                          child: Icon(Icons.chevron_right_rounded,
                              color: violet, size: 20),
                        ),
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

  Widget _metadata(IconData icon, String value, TextTheme theme) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: const Color(0xFF2BAE9F)),
        const SizedBox(width: 4),
        Flexible(child: Text(value, style: theme.bodySmall?.copyWith(
            color: AppColors.textMuted, fontWeight: FontWeight.w500))),
      ],
    );
  }

  String? _localTime(String? value) {
    if (value == null || value.isEmpty) return null;
    final date = DateTime.tryParse(value)?.toLocal();
    return date == null ? value : '${Fmt.two(date.hour)}:${Fmt.two(date.minute)}';
  }
}

class _ServiceHexagonPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * .5, 2)
      ..lineTo(w - 2, h * .25)
      ..lineTo(w - 2, h * .75)
      ..lineTo(w * .5, h - 2)
      ..lineTo(2, h * .75)
      ..lineTo(2, h * .25)
      ..close();
    canvas.drawShadow(path, const Color(0xFFA38EBF), 4, true);
    canvas.drawPath(path, Paint()..shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFF9F7FB), Color(0xFFE0D5EA)],
    ).createShader(Offset.zero & size));
    canvas.drawPath(path, Paint()
      ..color = const Color(0xFFE3DAEB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(covariant _ServiceHexagonPainter oldDelegate) => false;
}

class _TrackingRefreshButton extends StatefulWidget {
  const _TrackingRefreshButton({required this.onRefresh});

  final Future<void> Function() onRefresh;

  @override
  State<_TrackingRefreshButton> createState() => _TrackingRefreshButtonState();
}

class _TrackingRefreshButtonState extends State<_TrackingRefreshButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );
  bool _busy = false;
  bool _pressed = false;
  bool _hovered = false;

  Future<void> _refresh() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _pressed = false;
    });
    if (!MediaQuery.disableAnimationsOf(context)) _spin.repeat();
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) {
        _spin.reset();
        setState(() => _busy = false);
      }
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motionDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 130);
    const shape = CircleBorder();
    final label = _busy ? 'Refreshing services' : 'Refresh services';
    return Tooltip(
      message: tr(label),
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        enabled: !_busy,
        label: tr(label),
        child: AnimatedScale(
          scale: _pressed ? 0.91 : 1,
          duration: motionDuration,
          child: AnimatedContainer(
            duration: motionDuration,
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFBBA9D0), width: 1.2),
              boxShadow: [
                const BoxShadow(
                  color: Color(0xFFBFE2DD),
                  offset: Offset(0, 3),
                  spreadRadius: 0.5,
                ),
                BoxShadow(
                  color: _hovered ? const Color(0x332BAE9F) : const Color(0x142BAE9F),
                  blurRadius: _hovered ? 8 : 4,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Material(
              type: MaterialType.transparency,
              shape: shape,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                customBorder: shape,
                onTap: _busy ? null : _refresh,
                onHover: (value) {
                  if (_hovered != value) setState(() => _hovered = value);
                },
                onHighlightChanged: (value) {
                  if (_pressed != value) setState(() => _pressed = value);
                },
                overlayColor: const WidgetStatePropertyAll(Color(0x1A2BAE9F)),
                child: Center(
                  child: RotationTransition(
                    turns: _spin,
                    child: const Icon(
                      Icons.refresh_rounded,
                      size: 21,
                      color: Color(0xFF795FA2),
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
