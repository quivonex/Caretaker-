import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../models/assignments/assignment_model.dart';
import '../../services/app_services.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/app_bars/section_header.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/assignment_resources.dart';
import '../shared/context_ext.dart';

class CaretakerAssignmentsScreen extends StatefulWidget {
  const CaretakerAssignmentsScreen({super.key});

  @override
  State<CaretakerAssignmentsScreen> createState() => _CaretakerAssignmentsScreenState();
}

class _CaretakerAssignmentsScreenState extends State<CaretakerAssignmentsScreen> {
  Set<int> _activeIds = const {};
  Object? _trackingError;
  int _loadNumber = 0;

  Future<List<AssignmentModel>> _loadAssignments(AppServices services) async {
    final loadNumber = ++_loadNumber;
    final items = await services.assignments.mine();
    final activeIds = <int>{};
    Object? trackingError;
    if (items.isNotEmpty) {
      try {
        final sessions = await services.tracking.mine();
        activeIds.addAll(sessions
            .where((session) => session.status == 'IN_PROGRESS')
            .map((session) => session.assignmentId));
      } catch (error) {
        trackingError = error;
      }
    }
    if (mounted && loadNumber == _loadNumber) {
      _activeIds = activeIds;
      _trackingError = trackingError;
    }
    return items;
  }

  bool _isInProgress(AssignmentModel assignment) =>
      assignment.status == 'IN_PROGRESS' ||
          (assignment.status == 'ACCEPTED' && _activeIds.contains(assignment.id));

  @override
  Widget build(BuildContext context) {
    final services = context.services;

    return ResourcePage<AssignmentModel>(
      config: assignmentConfig(context, load: () => _loadAssignments(services)),
      inlineFilters: {
        'Assigned': (items) =>
            items.where((item) => item.status == 'ASSIGNED').toList(),
        'In progress': (items) {
          if (_trackingError case final error?) throw error;
          return items.where(_isInProgress).toList();
        },
        'Completed': (items) =>
            items.where((item) => item.status == 'COMPLETED').toList(),
      },
      recordBuilder: (_, assignment, onOpen) => _AssignmentListCard(
        assignment: assignment,
        status: _isInProgress(assignment)
            ? 'IN_PROGRESS'
            : assignment.status,
        onOpen: onOpen,
      ),
      inlineFiltersBuilder: (_, labels, selected, onSelected) =>
          CaretakerFilterMenu(
            label: 'Assignment status',
            options: labels,
            selected: selected,
            onSelected: onSelected,
            displayLabels: const {'All': 'All assignments'},
            optionIcons: const {
              'All': Icons.format_list_bulleted_rounded,
              'Assigned': Icons.assignment_outlined,
              'In progress': Icons.schedule_rounded,
              'Completed': Icons.check_circle_outline_rounded,
            },
          ),
      headerBuilder: (
          context,
          searchController,
          onSearchChanged,
          onRefresh,
          totalCount,
          visibleCount,
          filters,
          ) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _AssignmentsSummary(totalCount: totalCount),
            const SizedBox(height: 12),
            CaretakerSearchToolbar(
              filter: filters,
              controller: searchController,
              searchHint: 'Search assignments...',
              onSearchChanged: onSearchChanged,
              refreshLabel: 'Refresh assignments',
              onRefresh: onRefresh,
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                return SectionHeader(
                  'Assignment list',
                  trailing: visibleCount == null
                      ? null
                      : ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth * 0.44,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _AssignmentRecordsBadge(count: visibleCount),
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
      emptyBuilder: (_, query, filter, totalCount) {
        if (query.isNotEmpty) {
          return const _AssignmentsEmpty(
            title: 'No matching assignments',
            message: 'Try a different search term.',
            icon: Icons.search_off_rounded,
          );
        }
        if (totalCount > 0 && filter != null) {
          return _AssignmentsEmpty(
            title: switch (filter) {
              'In progress' => 'No assignments in progress',
              'Completed' => 'No completed assignments',
              _ => 'No assigned jobs',
            },
            message: 'Choose All to see your other assignments.',
          );
        }
        return const _AssignmentsEmpty(
          title: 'No assignments yet',
          message: 'Your assigned jobs will appear here.',
        );
      },
    );
  }
}

class _AssignmentRecordsBadge extends StatelessWidget {
  const _AssignmentRecordsBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final label = count == 1 ? 'Record' : 'Records';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF6F3FA), Color(0xFFE8E0EF)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2DBEA)),
        boxShadow: const [
          BoxShadow(color: Color(0x182BAE9F), blurRadius: 5, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.event_available_outlined,
              size: 13, color: AppColors.primaryDark),
          const SizedBox(width: 4),
          Text('$count $label', style: const TextStyle(
            color: AppColors.primaryDark,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          )),
        ],
      ),
    );
  }
}

class _AssignmentsSummary extends StatelessWidget {
  const _AssignmentsSummary({required this.totalCount});

  final int? totalCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final count = totalCount;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(19),
        gradient: const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [Color(0xFF604782), Color(0xFF69518B), Color(0xFF725997)],
          stops: [0, 0.57, 1],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 350;
          final artWidth =
          (constraints.maxWidth * 0.23).clamp(52.0, 78.0).toDouble();

          return Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 12 : 14,
              vertical: 10,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'My Assignments',
                        style: theme.headlineSmall?.copyWith(
                          fontSize: compact ? 18 : 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Manage and track your assigned jobs.',
                        style: theme.bodySmall?.copyWith(
                          color: const Color(0xFFF7F3FA),
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (count != null)
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: const Color(0xFFEBE5F3),
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            child: Text(
                              count == 1 ? '1 Assignment' : '$count Assignments',
                              style: theme.labelMedium?.copyWith(
                                color: const Color(0xFF412E50),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        )
                      else
                        const SizedBox(height: 26),
                    ],
                  ),
                ),
                const SizedBox(width: 9),
                ExcludeSemantics(
                  child: SizedBox(
                    width: artWidth,
                    height: artWidth * 0.85,
                    child: const CustomPaint(
                      painter: _AssignmentQueueIllustration(),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AssignmentQueueIllustration extends CustomPainter {
  const _AssignmentQueueIllustration();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 112, size.height / 95);

    final shadow = Paint()
      ..color = const Color(0x70291B3D)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawOval(const Rect.fromLTWH(12, 73, 94, 15), shadow);

    final opening = Path()
      ..moveTo(6, 56)
      ..lineTo(32, 33)
      ..quadraticBezierTo(35, 30, 39, 31)
      ..lineTo(107, 42)
      ..quadraticBezierTo(111, 43, 109, 47)
      ..lineTo(81, 70)
      ..close();
    _paintGlass(
      canvas,
      opening,
      const Rect.fromLTWH(6, 29, 104, 42),
      const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF8269A2), Color(0xFFD3C2E3), Color(0xFF8F74AE)],
      ),
      const Color(0xFFEEE7F4),
    );

    _paintSlip(canvas, const Offset(67, 29), rear: true);
    _paintSlip(canvas, const Offset(52, 43), rear: false);

    final rightSide = Path()
      ..moveTo(109, 46)
      ..lineTo(81, 69)
      ..lineTo(80, 89)
      ..lineTo(106, 65)
      ..quadraticBezierTo(110, 62, 110, 58)
      ..lineTo(110, 47)
      ..close();
    _paintGlass(
      canvas,
      rightSide,
      const Rect.fromLTWH(80, 45, 31, 44),
      const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFA388BE), Color(0xB3D6C5E5), Color(0xFFD6C7E3)],
      ),
      const Color(0xDDF0E9F5),
    );

    final front = Path()
      ..moveTo(6, 56)
      ..lineTo(25, 59)
      ..quadraticBezierTo(29, 59, 31, 65)
      ..quadraticBezierTo(32, 67, 35, 67)
      ..lineTo(55, 71)
      ..quadraticBezierTo(59, 72, 61, 68)
      ..quadraticBezierTo(63, 66, 66, 67)
      ..lineTo(81, 69)
      ..lineTo(81, 85)
      ..quadraticBezierTo(81, 90, 75, 89)
      ..lineTo(10, 77)
      ..quadraticBezierTo(6, 76, 6, 72)
      ..close();
    _paintGlass(
      canvas,
      front,
      const Rect.fromLTWH(5, 56, 77, 34),
      const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xCBD1BFDF), Color(0xDFA891C1), Color(0xF2DFD1EA)],
      ),
      const Color(0xEBF1E9F5),
    );

    canvas.restore();
  }

  void _paintSlip(Canvas canvas, Offset center, {required bool rear}) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(0.16);

    final bounds = Rect.fromCenter(
      center: Offset.zero,
      width: rear ? 47 : 54,
      height: rear ? 48 : 46,
    );
    final slip = Path()
      ..addRRect(RRect.fromRectAndRadius(bounds, const Radius.circular(5)));
    canvas.drawShadow(slip, const Color(0x99342842), 3, false);
    _paintGlass(
      canvas,
      slip,
      bounds,
      const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFCFAFD), Color(0xFFEFE9F5), Color(0xFFCBB8DF)],
      ),
      const Color(0xFFF4EFF8),
    );

    final line = Paint()
      ..color = const Color(0xFFCFC3DD)
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(-17, -10), const Offset(4, -10), line);
    canvas.drawLine(const Offset(-17, -2), const Offset(1, -2), line);

    canvas.drawPath(
      Path()
        ..moveTo(12, -10)
        ..lineTo(15, -7)
        ..lineTo(20, -13),
      Paint()
        ..color = const Color(0xFF7C619B)
        ..strokeWidth = 2.3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
    canvas.restore();
  }

  void _paintGlass(
      Canvas canvas,
      Path shape,
      Rect bounds,
      LinearGradient gradient,
      Color edge,
      ) {
    canvas.drawPath(shape, Paint()..shader = gradient.createShader(bounds));
    canvas.drawPath(
      shape,
      Paint()
        ..color = edge
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 1.45,
    );
  }

  @override
  bool shouldRepaint(_AssignmentQueueIllustration oldDelegate) => false;
}

class _AssignmentsEmpty extends StatelessWidget {
  const _AssignmentsEmpty({
    required this.title,
    required this.message,
    this.icon = Icons.work_outline_rounded,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 23),
          padding: const EdgeInsets.fromLTRB(16, 39, 16, 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.tonalBorder),
            boxShadow: const [
              BoxShadow(color: AppColors.primary, offset: Offset(0, 3)),
              ...AppColors.cardShadow,
            ],
          ),
          child: Column(
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(
                  color: AppColors.text,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                message,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
        ),
        ExcludeSemantics(
          child: Container(
            width: 60,
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.headerGradient,
              border: Border.all(color: AppColors.surface, width: 2),
              boxShadow: AppColors.cardShadow,
            ),
            child: Icon(icon, color: Colors.white, size: 29),
          ),
        ),
      ],
    );
  }
}

class _AssignmentListCard extends StatelessWidget {
  const _AssignmentListCard({
    required this.assignment,
    required this.status,
    required this.onOpen,
  });

  final AssignmentModel assignment;
  final String status;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final isActive = status == 'IN_PROGRESS';
    final (labelColor, labelFill, statusIcon) = switch (status) {
      'COMPLETED' => (
      const Color(0xFF244742),
      const Color(0xFFD8E7E5),
      Icons.check_rounded,
      ),
      'IN_PROGRESS' => (
      const Color(0xFF5B492C),
      const Color(0xFFE4DEC3),
      Icons.schedule_rounded,
      ),
      'REJECTED' || 'CANCELLED' => (
      const Color(0xFF7B5256),
      const Color(0xFFF5EBED),
      Icons.close_rounded,
      ),
      _ => (AppColors.primaryDark, AppColors.tonal, Icons.work_outline_rounded),
    };
    final radius = BorderRadius.circular(16);
    final theme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 94),
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: const [
            BoxShadow(color: Color(0xFF937AB6), offset: Offset(0, 2)),
            BoxShadow(
              color: Color(0x382BAE9F),
              blurRadius: 12,
              offset: Offset(0, 5),
            ),
          ],
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: isActive ? const Color(0xFFCBB79C) : const Color(0xFFC0B0D5),
          ),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: ColoredBox(
            color: const Color(0xFFFAF9FB),
            child: CustomPaint(
              painter: _AssignmentCardPainter(isActive: isActive),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: onOpen,
                  borderRadius: radius,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                    child: Row(
                      children: [
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFFC8B2DA), Color(0xFF6C5295)],
                            ),
                            borderRadius: BorderRadius.all(Radius.circular(13)),
                          ),
                          child: SizedBox.square(
                            dimension: 47,
                            child: Icon(
                              Icons.medical_services_outlined,
                              size: 29,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 11),
                        Container(
                          height: 59,
                          width: 1,
                          color: const Color(0xFFD1C7DF),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Care request',
                                style: theme.titleSmall?.copyWith(
                                  color: AppColors.text,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.event_available_outlined,
                                    size: 14,
                                    color: AppColors.primaryDark,
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      Fmt.dateTime(assignment.assignedAt) ??
                                          '-',
                                      style: theme.bodySmall?.copyWith(
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              TonalPill(
                                Fmt.label(status),
                                icon: statusIcon,
                                background: labelFill,
                                foreground: labelColor,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Tooltip(
                          message: tr('View details'),
                          excludeFromSemantics: true,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Color(0xF2FBF9FC),
                              borderRadius: BorderRadius.all(
                                Radius.circular(10),
                              ),
                              border: Border.fromBorderSide(
                                BorderSide(color: Colors.white),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0x538873A2),
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: SizedBox.square(
                              dimension: 34,
                              child: Icon(
                                Icons.chevron_right_rounded,
                                size: 25,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                        ),
                      ],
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

class _AssignmentCardPainter extends CustomPainter {
  const _AssignmentCardPainter({required this.isActive});

  final bool isActive;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final wave = Path()
      ..moveTo(w * .86, 0)
      ..cubicTo(w * .80, h * .02, w * .82, h * .59, w * .69, h * .71)
      ..quadraticBezierTo(w * .61, h * .78, w * .51, h)
      ..lineTo(w, h)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(
      wave,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isActive
              ? const [Color(0xFFEFECDC), Color(0xFFCAB088)]
              : const [Color(0xFFF2EEF5), Color(0xFFB49CCC)],
        ).createShader(Rect.fromLTWH(w * .51, 0, w * .49, h)),
    );

    final highlight = Path()
      ..moveTo(w * .94, 0)
      ..cubicTo(w * .88, h * .04, w * .85, h * .60, w * .73, h * .78)
      ..quadraticBezierTo(w * .66, h * .87, w * .59, h)
      ..lineTo(w * .51, h)
      ..quadraticBezierTo(w * .61, h * .78, w * .69, h * .71)
      ..cubicTo(w * .82, h * .59, w * .80, h * .02, w * .86, 0)
      ..close();
    canvas.drawPath(highlight, Paint()..color = const Color(0x40FFFFFF));

    final ribbonColor = isActive
        ? const Color(0xFFAE8D59)
        : const Color(0xFF885EA3);
    final ribbonX = w - 40;
    final ribbon = Path()
      ..moveTo(ribbonX, 0)
      ..lineTo(ribbonX + 14, 0)
      ..lineTo(ribbonX + 14, 17)
      ..lineTo(ribbonX + 7, 12)
      ..lineTo(ribbonX, 17)
      ..close();
    canvas.drawPath(ribbon, Paint()..color = ribbonColor);
  }

  @override
  bool shouldRepaint(covariant _AssignmentCardPainter oldDelegate) =>
      oldDelegate.isActive != isActive;
}
