import 'package:flutter/material.dart';

import '../../models/assignments/assignment_model.dart';
import '../../models/care_requests/care_request_model.dart';
import '../../models/caretakers/caretaker_model.dart';
import '../../models/complaints/complaint_model.dart';
import '../../models/payments/payment_model.dart';
import '../../models/response/dashboard_responses.dart';
import '../../models/subscriptions/subscription_models.dart';
import '../../services/app_services.dart';
import '../../utils/helpers.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_bars/section_header.dart';
import '../../widgets/cards/dashboard_view.dart';
import '../../widgets/cards/stat_card.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/navigation/nav_item.dart';

/// Statistics for administrators, computed from backend lists.
/// Paths that the current role has no page for are passed as null.
Future<DashboardData> loadAdminStatistics(AppServices services) async {
  final results = await Future.wait<dynamic>([
    services.careRequests.all(),
    services.caretakers.caretakers(),
    services.assignments.all(),
    services.payments.all(),
    services.complaints.all(),
    services.subscriptions.all(),
    services.performance.dashboard(),
    services.notifications.dashboard(),
  ]);
  final requests = results[0] as List<CareRequestModel>;
  final caretakers = results[1] as List<CaretakerModel>;
  final assignments = results[2] as List<AssignmentModel>;
  final payments = results[3] as List<PaymentModel>;
  final complaints = results[4] as List<ComplaintModel>;
  final subscriptions = results[5] as List<SubscriptionModel>;
  final performance = results[6] as PerformanceDashboard;
  final notifications = results[7] as NotificationDashboard;

  final paid = payments
      .where((p) => p.status == 'SUCCESS')
      .fold<double>(0, (sum, p) => sum + (double.tryParse(p.amount) ?? 0));

  return DashboardData(
    highlight: Stat(
        'Requests awaiting review',
        '${requests.where((r) => r.status == 'PENDING' || r.status == 'REVIEWING').length} waiting for your action',
        Icons.pending_actions,
        path: '/care-requests'),
    stats: [
      Stat('Care requests', '${requests.length}', Icons.assignment_outlined,
          path: '/care-requests'),
      Stat(
          'Active caretakers',
          '${caretakers.where((c) => c.isActive).length}',
          Icons.medical_services_outlined,
          path: '/caretakers'),
      Stat('Assignments', '${assignments.length}', Icons.badge_outlined,
          path: '/assignments'),
      Stat(
          'Active subscriptions',
          '${subscriptions.where((s) => s.status == 'ACTIVE').length}',
          Icons.card_membership_outlined,
          path: '/subscriptions'),
      Stat('Verified payments', '₹ ${paid.toStringAsFixed(2)}',
          Icons.payments_outlined,
          path: '/payments'),
      Stat(
          'Open complaints',
          '${complaints.where((c) => c.status != 'RESOLVED' && c.status != 'CLOSED' && c.status != 'REJECTED').length}',
          Icons.report_problem_outlined,
          path: '/complaints'),
      Stat('Average performance', performance.averageScore ?? '-',
          Icons.insights_outlined,
          path: '/performance'),
      Stat('Unread notifications (all users)', '${notifications.unread}',
          Icons.mark_email_unread_outlined,
          path: '/notifications'),
    ],
    extra: [
      SectionHeader('Recent care requests',
          icon: Icons.assignment_outlined,
          trailing: requests.isEmpty
              ? null
              : TonalPill('${requests.length} total')),
      if (requests.isEmpty)
        const _RecentRequestsEmpty(),
      for (var i = 0; i < requests.length && i < 3; i++)
        Builder(
          builder: (context) => _RecentRequestCard(
            request: requests[i],
            onTap: () => goTo(context, '/care-requests'),
          ),
        ),
    ],
    breakdowns: [
      BreakdownCard(
          title: 'Care requests by status',
          counts: Fmt.countBy(requests, (r) => r.status)),
      BreakdownCard(
          title: 'Assignments by status',
          counts: Fmt.countBy(assignments, (a) => a.status)),
      BreakdownCard(
          title: 'Payments by status',
          counts: Fmt.countBy(payments, (p) => p.status)),
      BreakdownCard(
          title: 'Complaints by status',
          counts: Fmt.countBy(complaints, (c) => c.status)),
      BreakdownCard(title: 'Performance', counts: {
        'EXCELLENT': performance.excellentCount,
        'GOOD': performance.goodCount,
        'AVERAGE': performance.averageCount,
        'POOR': performance.poorCount,
      }),
      BreakdownCard(
          title: 'Notifications by type', counts: notifications.byType),
    ],
  );
}


class _RecentRequestsEmpty extends StatelessWidget {
  const _RecentRequestsEmpty();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF5D8891),
            Color(0xFF326370),
            Color(0xFF22414B),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.30),
            blurRadius: 20,
            spreadRadius: 1,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Container(
        constraints: const BoxConstraints(minHeight: 150),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white,
              Color(0xFFEBF0F1),
              Color(0xFFC9D9DD),
            ],
          ),
          border: Border.all(
            color: const Color(0xFF96B3BA),
            width: 1.5,
          ),
        ),
        child: Stack(
          children: [
            const Positioned.fill(
              child: CustomPaint(
                painter: _PremiumRequestWavePainter(),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  margin: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.80),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 20,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(30),
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFFEBF0F1),
                                Color(0xFFB8CCD1),
                              ],
                            ),
                            border: Border.all(
                              color: Colors.white,
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.16),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 7),
                              const Flexible(
                                child: Text(
                                  '0 Requests',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 15),
                        const Text(
                          'No care requests yet',
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            height: 1.25,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 7),
                        const Text(
                          'New customer requests appear here.',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  const SizedBox(
                    width: 82,
                    height: 100,
                    child: CustomPaint(
                      painter: _ClipboardPainter(),
                    ),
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

class _RecentRequestCard extends StatelessWidget {
  const _RecentRequestCard({
    required this.request,
    required this.onTap,
  });

  final CareRequestModel request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final words = request.patientName.trim().split(RegExp(r'\s+'));

    final initials = words
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => String.fromCharCode(w.runes.first).toUpperCase())
        .join();

    return _RequestSurface(
      compact: true,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF264852),
                      Color(0xFF30666B),
                    ],
                  ),
                  border: Border.all(
                    color: const Color(0xFF94BABE),
                    width: 1.2,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x332A5A5F),
                      blurRadius: 7,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: initials.isEmpty
                    ? const Icon(
                  Icons.assignment_ind_rounded,
                  color: Colors.white,
                  size: 23,
                )
                    : Text(
                  initials,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),

              const SizedBox(width: 11),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.serviceName,
                      style: const TextStyle(
                        color: Color(0xFF1E3439),
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      request.patientName,
                      style: const TextStyle(
                        color: Color(0xFF627175),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 6),

              ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 100,
                ),
                child: StatusChip(request.status),
              ),
            ],
          ),

          const SizedBox(height: 12),

          const Divider(
            height: 1,
            thickness: 1,
            color: Color(0xFFC6D4D6),
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              const Icon(
                Icons.mail_outline_rounded,
                size: 17,
                color: Color(0xFF627175),
              ),

              const SizedBox(width: 7),

              Expanded(
                child: Text(
                  request.customerEmail,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF58676A),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

              const SizedBox(width: 6),

              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF2D5E64),
                size: 25,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RequestSurface extends StatelessWidget {
  const _RequestSurface({
    required this.child,
    this.compact = false,
    this.onTap,
  });

  final Widget child;
  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(1.5, 1.5, 1.5, 4),

      // Outer 3D border
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFCCDDDE),
            Color(0xFF799DA1),
            Color(0xFF2D5E64),
          ],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x262A5A5F),
            blurRadius: 12,
            spreadRadius: 0.5,
            offset: Offset(0, 5),
          ),
        ],
      ),

      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,

        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),

            // Premium glass background
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              stops: [0.0, 0.48, 1.0],
              colors: [
                Color(0xFFFFFFFF),
                Color(0xFFF2F6F7),
                Color(0xFFCEDDDE),
              ],
            ),

            border: Border.all(
              color: Colors.white,
              width: 1.5,
            ),
          ),

          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            splashColor: const Color(0x2230666B),
            highlightColor: const Color(0x1130666B),

            child: Container(
              constraints: BoxConstraints(
                minHeight: compact ? 96 : 145,
              ),
              padding: EdgeInsets.all(
                compact ? 13 : 16,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _RequestWavePainter extends CustomPainter {
  const _RequestWavePainter(this.compact);
  final bool compact;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    void wave(double start, double depth, Color color) {
      final x = w * start;
      final path = Path()..moveTo(x, 0)
        ..cubicTo(x-depth, h*.32, x+depth, h*.60, x-depth*.4, h)
        ..lineTo(w, h)..lineTo(w, 0)..close();
      canvas.drawPath(path, Paint()..color = color);
    }
    wave(compact ? .91 : .70, compact ? 12 : 25,
        compact ? const Color(0xFFDAE4E7) : const Color(0xFFA1BBC1));
    wave(compact ? .97 : .81, compact ? 8 : 22,
        compact ? const Color(0xFFB8CCD1) : const Color(0xFF7B9FA7));
  }
  @override
  bool shouldRepaint(covariant _RequestWavePainter oldDelegate) => oldDelegate.compact != compact;
}

class _ClipboardPainter extends CustomPainter {
  const _ClipboardPainter();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 82, size.height / 100);
    void rect(double x, double y, double w, double h, double r, Color c) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x,y,w,h), Radius.circular(r)), Paint()..color=c);
    }
    rect(24, 23, 43, 62, 8, const Color(0xFF487882));
    rect(17, 18, 43, 62, 7, const Color(0xFF29565A));
    rect(19, 20, 39, 58, 6, Colors.white);
    rect(29, 13, 19, 11, 4, AppColors.primary);
    final line = Paint()..color=const Color(0xFF81A3AB)..strokeWidth=3..strokeCap=StrokeCap.round;
    for (final y in [36.0, 46.0, 56.0]) {
      canvas.drawLine(Offset(26,y), Offset(y == 56 ? 43 : 51,y), line);
    }
    canvas.drawCircle(const Offset(62,72), 14, Paint()..color=Colors.white);
    canvas.drawCircle(const Offset(62,72), 11, Paint()..color=AppColors.primary);
    canvas.drawPath(Path()..moveTo(57,72)..lineTo(61,76)..lineTo(68,68),
        Paint()..color=Colors.white..style=PaintingStyle.stroke..strokeWidth=2..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round);
    canvas.drawLine(const Offset(8,24), const Offset(8,34), line);
    canvas.drawLine(const Offset(3,29), const Offset(13,29), line);
    canvas.restore();
  }
  @override
  bool shouldRepaint(covariant _ClipboardPainter oldDelegate) => false;
}

// Premium curved background for the empty requests card only.
class _PremiumRequestWavePainter extends CustomPainter {
  const _PremiumRequestWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final w = size.width;
    final h = size.height;

    final mainPaint = Paint()
      ..isAntiAlias = true
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFBCCFD3),
          Color(0xFF5D8891),
          Color(0xFF326370),
        ],
      ).createShader(rect);

    final mainPath = Path()
      ..moveTo(w * 0.78, 0)
      ..cubicTo(w * 0.58, h * 0.36, w * 0.84, h * 0.78, w * 0.46, h)
      ..lineTo(w, h)
      ..lineTo(w, 0)
      ..close();

    canvas.drawPath(mainPath, mainPaint);

    final secondPaint = Paint()
      ..isAntiAlias = true
      ..color = const Color(0xFFAAC2C8).withValues(alpha: 0.58);

    final secondPath = Path()
      ..moveTo(w * 0.70, 0)
      ..cubicTo(w * 0.53, h * 0.38, w * 0.76, h * 0.76, w * 0.40, h)
      ..lineTo(w * 0.53, h)
      ..cubicTo(w * 0.86, h * 0.76, w * 0.64, h * 0.40, w * 0.86, 0)
      ..close();

    canvas.drawPath(secondPath, secondPaint);

    final bottomPaint = Paint()
      ..isAntiAlias = true
      ..shader = LinearGradient(
        colors: [
          const Color(0xFFC7D7DB).withValues(alpha: 0.70),
          const Color(0xFF477782).withValues(alpha: 0.38),
        ],
      ).createShader(rect);

    final bottomPath = Path()
      ..moveTo(0, h * 0.91)
      ..cubicTo(w * 0.24, h * 0.70, w * 0.38, h * 1.06, w * 0.66, h * 0.91)
      ..quadraticBezierTo(w * 0.88, h * 0.80, w, h * 0.65)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    canvas.drawPath(bottomPath, bottomPaint);

    final glowCenter = Offset(w * 0.86, h * 0.48);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.28),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(center: glowCenter, radius: 65),
      );

    canvas.drawCircle(glowCenter, 65, glowPaint);
  }

  @override
  bool shouldRepaint(covariant _PremiumRequestWavePainter oldDelegate) {
    return false;
  }
}
