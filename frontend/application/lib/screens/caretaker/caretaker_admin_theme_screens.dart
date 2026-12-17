import 'package:flutter/material.dart';

import '../../models/assignments/assignment_model.dart';
import '../../models/attendance/attendance_model.dart';
import '../../models/availability/availability_model.dart';
import '../../models/performance/performance_model.dart';
import '../../models/ratings/rating_model.dart';
import '../../models/service_tracking/service_tracking_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../common/profile_screen.dart';
import '../shared/assignment_resources.dart';
import '../shared/attendance_resources.dart';
import '../shared/availability_resources.dart';
import '../shared/performance_resources.dart';
import '../shared/rating_resources.dart';
import '../shared/simple_cards.dart';
import '../shared/tracking_resources.dart';

/// Caretaker screens drawn with the same (admin) theme as the other roles.

class CaretakerAssignmentsThemedScreen extends StatelessWidget {
  const CaretakerAssignmentsThemedScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      ResourcePage<AssignmentModel>(config: assignmentConfig(context));
}

class CaretakerAttendanceThemedScreen extends StatelessWidget {
  const CaretakerAttendanceThemedScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      ResourcePage<AttendanceModel>(config: attendanceConfig(context));
}

class CaretakerAvailabilityThemedScreen extends StatelessWidget {
  const CaretakerAvailabilityThemedScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      ResourcePage<AvailabilityModel>(
        config: availabilityConfig(context),
        recordBuilder: (c, a, open) =>
            SimpleCards.availability(c, a, open, showCaretaker: false),
      );
}

class CaretakerServiceTrackingThemedScreen extends StatelessWidget {
  const CaretakerServiceTrackingThemedScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      ResourcePage<ServiceTrackingModel>(
        config: trackingConfig(context),
        recordBuilder: (c, s, open) =>
            SimpleCards.tracking(c, s, open, showCaretaker: false),
      );
}

class CaretakerPerformanceThemedScreen extends StatelessWidget {
  const CaretakerPerformanceThemedScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      ResourcePage<PerformanceModel>(
        config: performanceConfig(context),
        recordBuilder: SimpleCards.performance,
      );
}

class CaretakerRatingsThemedScreen extends StatelessWidget {
  const CaretakerRatingsThemedScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      ResourcePage<RatingModel>(
        config: ratingConfig(context),
        recordBuilder: (c, r, open) =>
            SimpleCards.rating(c, r, open, showCaretaker: false),
      );
}

class CaretakerProfileThemedScreen extends ProfileScreen {
  const CaretakerProfileThemedScreen({super.key});
}
