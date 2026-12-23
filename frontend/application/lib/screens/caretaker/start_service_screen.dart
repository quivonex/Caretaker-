import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../models/assignments/assignment_model.dart';
import '../../models/request/service_tracking_requests.dart';
import '../../models/service_tracking/service_tracking_model.dart';
import '../../services/live_location.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/simple/motion.dart';
import '../../widgets/simple/simple_design.dart' show IconTile, SimpleCard;
import '../../widgets/simple/simple_list.dart';
import '../shared/context_ext.dart';

/// Caretaker: start the service for an accepted job (with location), or
/// finish the service that is running.
class StartServicePage extends StatefulWidget {
  const StartServicePage({super.key, this.assignmentId});

  /// Job chosen beforehand (from the job card).
  final int? assignmentId;

  static Future<bool> open(BuildContext context, {int? assignmentId}) async =>
      await Navigator.push<bool>(
        context,
        MaterialPageRoute<bool>(
            builder: (_) => StartServicePage(assignmentId: assignmentId)),
      ) ??
      false;

  @override
  State<StartServicePage> createState() => _StartServicePageState();
}

class _StartServicePageState extends State<StartServicePage> {
  late int? _job = widget.assignmentId;
  final _location = TextEditingController();
  final _notes = TextEditingController();
  bool _busy = false;
  bool _locating = false;
  bool _changed = false;
  int _version = 0;

  @override
  void dispose() {
    _location.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _snack(String text) => ScaffoldMessenger.maybeOf(context)
      ?.showSnackBar(SnackBar(content: Text(text)));

  Future<void> _locate() async {
    setState(() => _locating = true);
    try {
      final fix = await LiveCapture.location();
      _location.text =
          '${fix.latitude.toStringAsFixed(6)}, ${fix.longitude.toStringAsFixed(6)}';
    } on ApiException catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _run(Future<String> Function() action) async {
    setState(() => _busy = true);
    try {
      final msg = await action();
      if (!mounted) return;
      _snack(msg);
      _changed = true;
      _notes.clear();
      setState(() => _version++);
    } on ApiException catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<(List<AssignmentModel>, ServiceTrackingModel?)> _load() async {
    final s = context.services;
    final jobs = (await s.assignments.mine())
        .where((a) => a.status == 'ACCEPTED')
        .toList();
    final running = (await s.tracking.mine())
        .where((t) => t.status == 'IN_PROGRESS' || t.status == 'STARTED')
        .firstOrNull;
    return (jobs, running);
  }

  Widget _section(String title, IconData icon, List<Widget> children) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SimpleCard(
        hover: false,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              IconTile(icon, size: 28, color: Accents.of(icon)),
              const SizedBox(width: 8),
              Text(title,
                  style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final api = context.services.tracking;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Start service')),
        body: AsyncView<(List<AssignmentModel>, ServiceTrackingModel?)>(
          key: ValueKey(_version),
          load: _load,
          builder: (context, data, reload) {
            final (jobs, running) = data;
            if (_job != null && !jobs.any((j) => j.id == _job)) _job = null;
            _job ??= jobs.length == 1 ? jobs.first.id : null;

            if (running != null) {
              final started = DateTime.tryParse(running.startedAt ?? '')?.toLocal();
              final mins = started == null
                  ? 0
                  : DateTime.now().difference(started).inMinutes;
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        colors: [AppColors.primaryDeep, AppColors.primary],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Service running',
                            style: t.bodySmall?.copyWith(color: Colors.white70)),
                        const SizedBox(height: 4),
                        Text('${mins ~/ 60}h ${mins % 60}m',
                            style: t.headlineMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800)),
                        Text(
                            'Started ${Fmt.dateTime(running.startedAt) ?? ''}',
                            style: t.bodySmall?.copyWith(color: Colors.white)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _section('Finish service', Icons.flag_outlined, [
                    TextField(
                      controller: _location,
                      decoration: InputDecoration(
                        labelText: tr('End location'),
                        isDense: true,
                      prefixIcon: const Icon(Icons.location_on_outlined, color: Accents.pink),
                        suffixIcon: IconButton(
                          tooltip: tr('Use my location'),
                          icon: _locating
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.my_location_rounded),
                          onPressed: _locating ? null : _locate,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _notes,
                      maxLines: 3,
                      decoration: InputDecoration(
                          labelText: tr('What was done (notes)'),
                          isDense: true,
                        prefixIcon: Icon(Icons.notes_rounded, color: Accents.blue)),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _run(() => api.complete(TrackingCompleteRequest(
                                trackingId: running.id,
                                endLocation: _location.text.trim().isEmpty
                                    ? null
                                    : _location.text.trim(),
                                notes: _notes.text.trim().isEmpty
                                    ? null
                                    : _notes.text.trim(),
                              ))),
                      icon: const Icon(Icons.stop_circle_outlined),
                      label: const Text('Complete service'),
                    ),
                  ]),
                ],
              );
            }

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                    'Check in for today first, then choose the job and start. '
                    'Your admin sees the start time and place.',
                    style: t.bodySmall),
                const SizedBox(height: 10),
                _section('Choose the job', Icons.badge_outlined, [
                  if (jobs.isEmpty)
                    const EmptyCard('No accepted jobs. Accept a job first.',
                        icon: Icons.work_off_outlined),
                  for (final j in jobs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: _job == j.id ? AppColors.tonal : AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                              color: _job == j.id
                                  ? AppColors.primary
                                  : AppColors.border),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => setState(() => _job = j.id),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                            child: Row(
                              children: [
                                Icon(
                                    _job == j.id
                                        ? Icons.radio_button_checked
                                        : Icons.radio_button_off,
                                    color: AppColors.primary),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                          '${j.serviceName ?? 'Care'} - ${j.patientName ?? ''}',
                                          style: t.bodyMedium?.copyWith(
                                              fontWeight: FontWeight.w600)),
                                      if ((j.visitAddress ?? '').isNotEmpty)
                                        Text(j.visitAddress!,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: t.bodySmall),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ]),
                _section('Location and notes', Icons.location_on_outlined, [
                  TextField(
                    controller: _location,
                    decoration: InputDecoration(
                      labelText: tr('Start location'),
                      isDense: true,
                      prefixIcon: const Icon(Icons.location_on_outlined, color: Accents.pink),
                      suffixIcon: IconButton(
                        tooltip: tr('Use my location'),
                        icon: _locating
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.my_location_rounded),
                        onPressed: _locating ? null : _locate,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _notes,
                    maxLines: 2,
                    decoration: InputDecoration(
                        labelText: tr('Notes (optional)'),
                        isDense: true,
                        prefixIcon: Icon(Icons.notes_rounded, color: Accents.blue)),
                  ),
                ]),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50)),
                  onPressed: _busy || _job == null
                      ? null
                      : () => _run(() => api.start(TrackingStartRequest(
                            assignmentId: _job!,
                            startLocation: _location.text.trim().isEmpty
                                ? null
                                : _location.text.trim(),
                            notes: _notes.text.trim().isEmpty
                                ? null
                                : _notes.text.trim(),
                          ))),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Start service'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
