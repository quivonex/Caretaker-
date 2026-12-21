import 'package:flutter/material.dart';

import '../screens/caretaker/caretaker_admin_theme_screens.dart';
import '../screens/caretaker/dashboard_screen.dart';
import '../screens/caretaker_admin/availability_screen.dart';
import '../screens/caretaker_admin/complaints_screen.dart';
import '../screens/caretaker_admin/customers_screen.dart';
import '../screens/caretaker_admin/equipment_screen.dart';
import '../screens/caretaker_admin/payouts_screen.dart';
import '../screens/caretaker_admin/team/attendance_screen.dart';
import '../screens/caretaker_admin/team/center_screen.dart';
import '../screens/caretaker_admin/team/home_screen.dart';
import '../screens/caretaker_admin/team/payments_screen.dart';
import '../screens/caretaker_admin/team/profile_screen.dart';
import '../screens/caretaker_admin/team/requests_screen.dart';
import '../screens/caretaker_admin/team/team_screen.dart';
import '../screens/caretaker_admin/team/work_screen.dart';
import '../screens/caretaker_admin/invoices_screen.dart';
import '../screens/caretaker_admin/performance_screen.dart';
import '../screens/caretaker_admin/ratings_screen.dart';
import '../screens/caretaker_admin/reports_screen.dart';
import '../screens/caretaker_admin/service_tracking_screen.dart';
import '../screens/caretaker_admin/subscriptions_screen.dart';
import '../screens/common/documents_screen.dart';
import '../screens/common/notifications_screen.dart';
import '../screens/customer/care_requests_screen.dart';
import '../screens/customer/centers_screen.dart';
import '../screens/customer/complaints_screen.dart';
import '../screens/customer/dashboard_screen.dart';
import '../screens/caretaker/attendance_live_screen.dart';
import '../screens/caretaker/jobs_screen.dart';
import '../screens/caretaker/my_profile_screen.dart';
import '../screens/caretaker/payouts_screen.dart';
import '../screens/customer/equipment_screen.dart';
import '../screens/customer/invoices_screen.dart';
import '../screens/customer/patients_screen.dart';
import '../screens/customer/payments_screen.dart';
import '../screens/customer/profile_screen.dart';
import '../screens/customer/ratings_screen.dart';
import '../screens/customer/services_screen.dart';
import '../screens/customer/subscriptions_screen.dart';
import '../utils/constants.dart';
import '../widgets/navigation/nav_item.dart';

/// Route names. "/" is the dashboard of the signed in role.
class AppRoutes {
  AppRoutes._();

  static const String dashboard = '/';
  static const String profile = '/profile';
  static const String patients = '/patients';
  static const String services = '/services';
  static const String careRequests = '/care-requests';
  static const String customers = '/customers';
  static const String caretakers = '/caretakers';
  static const String assignments = '/assignments';
  static const String availability = '/availability';
  static const String attendance = '/attendance';
  static const String serviceTracking = '/service-tracking';
  static const String subscriptions = '/subscriptions';
  static const String payments = '/payments';
  static const String invoices = '/invoices';
  static const String ratings = '/ratings';
  static const String performance = '/performance';
  static const String complaints = '/complaints';
  static const String equipment = '/equipment';
  static const String payouts = '/payouts';
  static const String notifications = '/notifications';
  static const String documents = '/documents';
  static const String reports = '/reports';
  static const String centers = '/centers';
  static const String myCenter = '/my-center';

  /// The sections each role may open. Anything else is refused.
  static final Map<String, List<NavItem>> byRole = {
    Roles.customer: [
      // Bottom bar
      NavItem(dashboard, 'Home', Icons.home_outlined,
          (_) => const CustomerDashboardScreen(), primary: true,
          selectedIcon: Icons.home_rounded),
      NavItem(careRequests, 'Requests', Icons.assignment_outlined,
          (_) => const CustomerCareRequestsScreen(), primary: true,
          tabLabel: 'Requests', selectedIcon: Icons.assignment_rounded),
      NavItem(subscriptions, 'Plans', Icons.workspace_premium_outlined,
          (_) => const CustomerSubscriptionsScreen(), primary: true,
          selectedIcon: Icons.workspace_premium_rounded),
      NavItem(payments, 'Payments', Icons.payments_outlined,
          (_) => const CustomerPaymentsScreen(), primary: true,
          selectedIcon: Icons.payments_rounded),
      NavItem(profile, 'Profile', Icons.account_circle_outlined,
          (_) => const CustomerProfileScreen(), primary: true,
          selectedIcon: Icons.account_circle_rounded, inMenu: false),
      // Menu
      NavItem(equipment, 'Instruments (buy / rent)', Icons.medical_services_outlined,
          (_) => const CustomerEquipmentScreen()),
      NavItem(centers, 'Care Centers', Icons.home_work_outlined,
          (_) => const CustomerCentersScreen()),
      NavItem(invoices, 'Invoices', Icons.receipt_long_outlined,
          (_) => const CustomerInvoicesScreen()),
      NavItem(ratings, 'Rate Caretaker', Icons.star_outline,
          (_) => const CustomerRatingsScreen()),
      NavItem(complaints, 'Complaints', Icons.report_problem_outlined,
          (_) => const CustomerComplaintsScreen()),
      NavItem(services, 'Services', Icons.volunteer_activism_outlined,
          (_) => const CustomerServicesScreen()),
      NavItem(patients, 'Patients', Icons.personal_injury_outlined,
          (_) => const CustomerPatientsScreen()),
      NavItem(notifications, 'Notifications', Icons.notifications_outlined,
          (_) => const NotificationsScreen()),
      NavItem(documents, 'Documents', Icons.description_outlined,
          (_) => const DocumentsScreen(), inMenu: false),
    ],
    Roles.caretaker: [
      // Bottom bar
      NavItem(dashboard, 'Home', Icons.home_outlined,
          (_) => const CaretakerDashboardScreen(), primary: true,
          selectedIcon: Icons.home_rounded),
      NavItem(assignments, 'My Jobs', Icons.badge_outlined,
          (_) => const CaretakerJobsScreen(), primary: true,
          selectedIcon: Icons.badge_rounded, tabLabel: 'Jobs'),
      NavItem(attendance, 'Attendance', Icons.event_available_outlined,
          (_) => const CaretakerAttendanceScreen(), primary: true,
          selectedIcon: Icons.event_available_rounded),
      NavItem(payouts, 'My Payments', Icons.account_balance_wallet_outlined,
          (_) => const CaretakerPayoutsScreen(), primary: true,
          selectedIcon: Icons.account_balance_wallet_rounded,
          tabLabel: 'Payments'),
      NavItem(profile, 'Profile', Icons.account_circle_outlined,
          (_) => const CaretakerMyProfileScreen(), primary: true,
          selectedIcon: Icons.account_circle_rounded, inMenu: false),
      // Menu
      NavItem(ratings, 'My Ratings', Icons.star_outline,
          (_) => const CaretakerRatingsThemedScreen()),
      NavItem(complaints, 'Complaints', Icons.report_problem_outlined,
          (_) => const CustomerComplaintsScreen()),
      NavItem(serviceTracking, 'Service Tracking', Icons.timeline,
          (_) => const CaretakerServiceTrackingThemedScreen()),
      NavItem(availability, 'Availability', Icons.schedule,
          (_) => const CaretakerAvailabilityThemedScreen()),
      NavItem(performance, 'Performance', Icons.insights_outlined,
          (_) => const CaretakerPerformanceThemedScreen()),
      NavItem(notifications, 'Notifications', Icons.notifications_outlined,
          (_) => const NotificationsScreen()),
      NavItem(documents, 'Documents', Icons.description_outlined,
          (_) => const DocumentsScreen(), inMenu: false),
    ],
    Roles.caretakerAdmin: [
      // Bottom bar
      NavItem(dashboard, 'Home', Icons.home_outlined,
          (_) => const TeamHomeScreen(), primary: true,
          selectedIcon: Icons.home_rounded),
      NavItem(careRequests, 'Customer Requests', Icons.assignment_outlined,
          (_) => const TeamRequestsScreen(), primary: true,
          tabLabel: 'Requests', selectedIcon: Icons.assignment_rounded),
      NavItem(caretakers, 'My Team', Icons.groups_outlined,
          (_) => const TeamScreen(), primary: true,
          tabLabel: 'Team', selectedIcon: Icons.groups_rounded,
          inMenu: false),
      NavItem(payments, 'Payments', Icons.payments_outlined,
          (_) => const TeamPaymentsScreen(), primary: true,
          selectedIcon: Icons.payments_rounded),
      NavItem(profile, 'Profile', Icons.account_circle_outlined,
          (_) => const TeamAdminProfileScreen(), primary: true,
          selectedIcon: Icons.account_circle_rounded, inMenu: false),
      // Menu
      NavItem(assignments, 'Team Work Status', Icons.timeline,
          (_) => const TeamWorkScreen()),
      NavItem(attendance, 'Team Attendance', Icons.event_available_outlined,
          (_) => const TeamAttendanceScreen()),
      NavItem(subscriptions, 'Subscriptions', Icons.card_membership_outlined,
          (_) => const AdminSubscriptionsScreen()),
      NavItem(myCenter, 'My Care Center', Icons.home_work_outlined,
          (_) => const CareCenterScreen()),
      NavItem(equipment, 'Instruments', Icons.medical_services_outlined,
          (_) => const AdminEquipmentScreen()),
      NavItem(complaints, 'Complaints', Icons.report_problem_outlined,
          (_) => const AdminComplaintsScreen()),
      // Caretaker payouts are in Payments > To caretakers.
      NavItem(payouts, 'Caretaker Payouts', Icons.account_balance_wallet_outlined,
          (_) => const AdminPayoutsScreen(), inMenu: false),
      NavItem(customers, 'Customers', Icons.people_outline,
          (_) => const AdminCustomersScreen()),
      NavItem(ratings, 'Ratings', Icons.star_outline,
          (_) => const AdminRatingsScreen()),
      NavItem(invoices, 'Invoices', Icons.receipt_long_outlined,
          (_) => const AdminInvoicesScreen()),
      NavItem(availability, 'Availability', Icons.schedule,
          (_) => const AdminAvailabilityScreen()),
      NavItem(serviceTracking, 'Service Tracking', Icons.route_outlined,
          (_) => const AdminServiceTrackingScreen()),
      NavItem(performance, 'Performance', Icons.insights_outlined,
          (_) => const AdminPerformanceScreen()),
      NavItem(notifications, 'Notifications', Icons.notifications_outlined,
          (_) => const NotificationsScreen()),
      NavItem(documents, 'Documents', Icons.description_outlined,
          (_) => const DocumentsScreen(), inMenu: false),
      NavItem(reports, 'Reports', Icons.bar_chart,
          (_) => const AdminReportsScreen()),
    ],
  };
}
