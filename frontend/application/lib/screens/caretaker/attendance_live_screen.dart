import 'package:flutter/material.dart' hide Text;
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../config/app_config.dart';
import '../../models/assignments/assignment_model.dart';
import '../../models/attendance/attendance_model.dart';
import '../../services/live_location.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/simple/simple_design.dart'
    show IconTile, SimpleCard, SimpleSectionTitle;
import '../../widgets/simple/motion.dart';
import '../shared/context_ext.dart';

class _Data {
  const _Data(this.jobs, this.records);
  final List<AssignmentModel> jobs;
  final List<AttendanceModel> records;
}

/// Caretaker attendance at the patient's home.
///
/// Check in = current GPS location (mock locations refused) + a live
/// camera photo. Check out = current GPS location. Below: own history.
class CaretakerAttendanceScreen extends StatelessWidget {
  const CaretakerAttendanceScreen({super.key});

  static String _today() {
    final n = DateTime.now();
    return '${n.year.toString().padLeft(4, '0')}-'
        '${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  Future<_Data> _load(BuildContext context) async {
    final s = context.services;
    final results = await Future.wait<dynamic>([
      s.assignments.mine(),
      s.attendance.mine(),
    ]);
    return _Data(
      (results[0] as List<AssignmentModel>)
          .where((a) => a.status == 'ACCEPTED')
          .toList(),
      results[1] as List<AttendanceModel>,
    );
  }

  static bool _acting = false;

  Future<void> _checkIn(BuildContext context, AssignmentModel job) async {
    if (_acting) return;
    _acting = true;
    final api = context.services.attendance;
    final messenger = ScaffoldMessenger.of(context);
    try {
      // 1. Location first, so a fake location is refused before the photo.
      showSnack(messenger, 'Getting your current location...');
      final fix = await LiveCapture.location();
      // 2. Live photo from the camera.
      if (!context.mounted) return;
      final photo = await LiveCapture.photo();
      if (photo == null) {
        showSnack(messenger, 'A live photo is required.', error: true);
        return;
      }
      if (!context.mounted) return;
      await runAction(
        context,
        () => api.checkInLive(<String, dynamic>{
          'assignment': job.id,
          ...fix.fields('check_in'),
        }, photo),
      );
    } on ApiException catch (e) {
      showSnack(messenger, e.message, error: true);
    } catch (_) {
      showSnack(messenger, 'Could not mark attendance. Please try again.',
          error: true);
    } finally {
      _acting = false;
    }
  }

  Future<void> _checkOut(BuildContext context, AttendanceModel record) async {
    if (_acting) return;
    _acting = true;
    final api = context.services.attendance;
    final messenger = ScaffoldMessenger.of(context);
    try {
      showSnack(messenger, 'Getting your current location...');
      final fix = await LiveCapture.location();
      if (!context.mounted) return;
      await runAction(
        context,
        () => api.checkOutLive(<String, dynamic>{
          'attendance_id': record.id,
          ...fix.fields('check_out'),
        }),
      );
    } on ApiException catch (e) {
      showSnack(messenger, e.message, error: true);
    } finally {
      _acting = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AsyncView<_Data>(
      load: () => _load(context),
      builder: (context, data, reload) {
        final today = _today();
        final t = Theme.of(context).textTheme;
        AttendanceModel? todayFor(AssignmentModel j) => data.records
            .where((r) => r.attendanceDate == today && r.assignment == j.id)
            .firstOrNull;
        final present = data.records.where((r) => r.status == 'PRESENT').length;
        final hours = data.records.fold<double>(
            0, (sum, r) => sum + (double.tryParse(r.workingHours) ?? 0));

        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              StatTiles([
                StatTileData('Days present', '$present',
                    icon: Icons.event_available_rounded, color: Accents.green),
                StatTileData('Hours', hours.toStringAsFixed(1),
                    icon: Icons.timer_outlined, color: Accents.blue),
                StatTileData('Jobs today', '${data.jobs.length}',
                    icon: Icons.work_outline_rounded, color: Accents.violet),
              ]),
              const SizedBox(height: 10),
              SimpleCard(
                color: AppColors.tonal,
                hover: false,
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const IconTile(Icons.verified_user_outlined,
                        size: 34, color: Accents.teal),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Mark attendance at the patient\'s home. Your current '
                        'location and a live photo are saved. Fake / mock '
                        'locations are not accepted.',
                        style: t.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
              const SimpleSectionTitle('Today'),
              if (data.jobs.isEmpty)
                const SimpleCard(
                  child: Text('No accepted request. Accept a request in Jobs '
                      'to mark attendance.'),
                ),
              for (final j in data.jobs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Builder(builder: (context) {
                    final rec = todayFor(j);
                    final checkedIn = rec != null && rec.checkIn != null;
                    final checkedOut = rec != null && rec.checkOut != null;
                    return SimpleCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(children: [
                            IconTile(Icons.personal_injury_outlined,
                                size: 38,
                                color: checkedOut
                                    ? Accents.green
                                    : checkedIn
                                        ? Accents.blue
                                        : Accents.orange),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                  '${j.serviceName ?? 'Request #${j.careRequestId}'} - ${j.patientName ?? ''}',
                                  style: t.titleSmall),
                            ),
                          ]),
                          if (j.visitAddress != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.place_outlined,
                                      size: 16, color: Accents.pink),
                                  const SizedBox(width: 6),
                                  Expanded(
                                      child: Text(j.visitAddress!,
                                          style: t.bodySmall)),
                                ],
                              ),
                            ),
                          const SizedBox(height: 10),
                          if (!checkedIn)
                            PulseGlow(
                              color: AppColors.success,
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.success),
                                onPressed: () async {
                                  await _checkIn(context, j);
                                  await reload();
                                },
                                icon: const Icon(Icons.photo_camera_outlined),
                                label:
                                    const Text('Check in (location + photo)'),
                              ),
                            )
                          else if (!checkedOut && rec != null) ...[
                            Text(
                                'Checked in at ${Fmt.dateTime(rec.checkIn) ?? '-'}',
                                style: t.bodySmall),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: () async {
                                await _checkOut(context, rec);
                                await reload();
                              },
                              icon: const Icon(Icons.logout_rounded),
                              label: const Text('Check out'),
                            ),
                          ] else if (rec != null)
                            Text(
                                'Done today: ${Fmt.dateTime(rec.checkIn) ?? '-'} to '
                                '${Fmt.dateTime(rec.checkOut) ?? '-'} (${rec.workingHours} h)',
                                style: t.bodySmall),
                        ],
                      ),
                    );
                  }),
                ),
              SimpleSectionTitle('My attendance',
                  trailing: Text('$present days - ${hours.toStringAsFixed(1)} h',
                      style: t.bodySmall)),
              if (data.records.isEmpty)
                const SimpleCard(child: Text('No attendance yet.')),
              for (final r in data.records)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _RecordTile(record: r),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _RecordTile extends StatelessWidget {
  const _RecordTile({required this.record});

  final AttendanceModel record;

  @override
  Widget build(BuildContext context) {
    final r = record;
    final t = Theme.of(context).textTheme;
    final photo = r.checkInPhoto;
    return SimpleCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 52,
              height: 52,
              child: photo == null
                  ? const ColoredBox(
                      color: AppColors.fieldFill,
                      child: Icon(Icons.person_outline,
                          color: AppColors.textMuted))
                  : Image.network(
                      photo.startsWith('http') ? photo : AppConfig.mediaUrl(photo),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const ColoredBox(
                          color: AppColors.fieldFill,
                          child: Icon(Icons.image_not_supported_outlined,
                              color: AppColors.textMuted)),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(Fmt.date(r.attendanceDate) ?? r.attendanceDate,
                    style: t.titleSmall),
                const SizedBox(height: 2),
                Wrap(spacing: 10, runSpacing: 2, children: [
                  if ((r.patientName ?? '').isNotEmpty)
                    _meta(t, Icons.personal_injury_outlined, Accents.violet,
                        r.patientName!),
                  _meta(t, Icons.login_rounded, Accents.green,
                      Fmt.time(_clock(r.checkIn)) ?? '-'),
                  _meta(t, Icons.logout_rounded, Accents.orange,
                      Fmt.time(_clock(r.checkOut)) ?? '-'),
                  _meta(t, Icons.timer_outlined, Accents.blue,
                      '${r.workingHours} h'),
                ]),
              ],
            ),
          ),
          if (r.checkInMapUrl != null)
            IconButton(
              tooltip: tr('Check-in location'),
              icon: const Icon(Icons.location_on_outlined),
              onPressed: () => launchUrl(Uri.parse(r.checkInMapUrl!),
                  mode: LaunchMode.externalApplication),
            ),
        ],
      ),
    );
  }

  static Widget _meta(TextTheme t, IconData icon, Color color, String text) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 3),
        Text(text, style: t.bodySmall),
      ]);

  /// "2026-12-13T10:05:00+05:30" -> "10:05:00" (local clock in the string).
  static String? _clock(String? iso) {
    if (iso == null) return null;
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return null;
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:00';
  }
}
