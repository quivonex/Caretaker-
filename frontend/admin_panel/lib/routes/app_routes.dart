import 'package:flutter/material.dart';

import '../screens/ai_assistant/ai_assistant_screen.dart';
import '../screens/assignments/assignments_screen.dart';
import '../screens/attendance/attendance_screen.dart';
import '../screens/audit_logs/audit_logs_screen.dart';
import '../screens/availability/availability_screen.dart';
import '../screens/care_requests/care_requests_screen.dart';
import '../screens/caretaker_admins/caretaker_admins_screen.dart';
import '../screens/caretakers/caretakers_screen.dart';
import '../screens/complaints/complaints_screen.dart';
import '../screens/equipment/equipment_screen.dart';
import '../screens/payouts/payouts_screen.dart';
import '../screens/customer_subscriptions/customer_subscriptions_screen.dart';
import '../screens/customers/customers_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/dashboard/statistics_screen.dart';
import '../screens/documents/documents_screen.dart';
import '../screens/invoices/invoices_screen.dart';
import '../screens/locations/locations_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/payments/payments_screen.dart';
import '../screens/commission/commission_screen.dart';
import '../screens/performance/performance_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/ratings/ratings_screen.dart';
import '../screens/reports/reports_screen.dart';
import '../screens/service_categories/service_categories_screen.dart';
import '../screens/service_tracking/service_tracking_screen.dart';
import '../screens/services/services_screen.dart';
import '../screens/subscription_plans/subscription_plans_screen.dart';
import '../utils/constants.dart';
import '../widgets/navigation/nav_item.dart';

/// Route names of the super admin panel (visible in the browser URL).
class AppRoutes {
  AppRoutes._();

  static const String dashboard = '/';
  static const String statistics = '/statistics';
  static const String caretakerAdmins = '/caretaker-admins';
  static const String customers = '/customers';
  static const String caretakers = '/caretakers';
  static const String services = '/services';
  static const String serviceCategories = '/service-categories';
  static const String locations = '/locations';
  static const String careRequests = '/care-requests';
  static const String assignments = '/assignments';
  static const String availability = '/availability';
  static const String attendance = '/attendance';
  static const String serviceTracking = '/service-tracking';
  static const String subscriptionPlans = '/subscription-plans';
  static const String subscriptions = '/subscriptions';
  static const String payments = '/payments';
  static const String commission = '/commission';
  static const String invoices = '/invoices';
  static const String ratings = '/ratings';
  static const String performance = '/performance';
  static const String complaints = '/complaints';
  static const String equipment = '/equipment';
  static const String payouts = '/payouts';
  static const String notifications = '/notifications';
  static const String documents = '/documents';
  static const String reports = '/reports';
  static const String auditLogs = '/audit-logs';
  static const String aiAssistant = '/ai-assistant';
  static const String profile = '/profile';

  /// Only the super admin has any section, so no other role can sign in.
  static final Map<String, List<NavItem>> byRole = {
    Roles.superAdmin: [
      NavItem(dashboard, 'Dashboard', Icons.dashboard_outlined,
          (_) => const DashboardScreen(),
          group: 'Main menu',
          description: 'Platform overview'),
      NavItem(statistics, 'Statistics', Icons.analytics_outlined,
          (_) => const StatisticsScreen(),
          group: 'Main menu',
          description: 'System numbers from the dashboard services'),
      NavItem(caretakerAdmins, 'Caretaker Admins', Icons.admin_panel_settings_outlined,
          (_) => const CaretakerAdminsScreen(),
          group: 'People',
          description: 'Administrator accounts and their regions'),
      NavItem(customers, 'Customers', Icons.people_outline,
          (_) => const CustomersScreen(),
          group: 'People',
          description: 'Customer accounts, patients and addresses'),
      NavItem(caretakers, 'Caretakers', Icons.medical_services_outlined,
          (_) => const CaretakersScreen(),
          group: 'People',
          description: 'Caretaker profiles and verification'),
      NavItem(services, 'Services', Icons.volunteer_activism_outlined,
          (_) => const ServicesScreen(),
          group: 'Services',
          description: 'Care services offered on the platform'),
      NavItem(serviceCategories, 'Service Categories', Icons.category_outlined,
          (_) => const ServiceCategoriesScreen(),
          group: 'Services',
          description: 'Groups used to organise services'),
      NavItem(locations, 'Locations', Icons.map_outlined,
          (_) => const LocationsScreen(),
          group: 'Services',
          description: 'States, districts, talukas and villages'),
      NavItem(careRequests, 'Care Requests', Icons.assignment_outlined,
          (_) => const CareRequestsScreen(),
          group: 'Operations',
          description: 'Requests raised by customers'),
      NavItem(equipment, 'Instrument Requests', Icons.medical_services_outlined,
          (_) => const EquipmentScreen(),
          group: 'Operations',
          description: 'Instruments asked for by customers'),
      NavItem(assignments, 'Assignments', Icons.badge_outlined,
          (_) => const AssignmentsScreen(),
          group: 'Operations',
          description: 'Caretakers assigned to care requests'),
      NavItem(availability, 'Availability', Icons.schedule,
          (_) => const AvailabilityScreen(),
          group: 'Operations',
          description: 'Working hours and leave of caretakers'),
      NavItem(attendance, 'Attendance', Icons.event_available_outlined,
          (_) => const AttendanceScreen(),
          group: 'Operations',
          description: 'Daily check in and check out records'),
      NavItem(serviceTracking, 'Service Tracking', Icons.timeline,
          (_) => const ServiceTrackingScreen(),
          group: 'Operations',
          description: 'Progress of ongoing services'),
      NavItem(subscriptionPlans, 'Subscription Plans', Icons.workspace_premium_outlined,
          (_) => const SubscriptionPlansScreen(),
          group: 'Billing',
          description: 'Plans customers can subscribe to'),
      NavItem(subscriptions, 'Customer Subscriptions', Icons.card_membership_outlined,
          (_) => const CustomerSubscriptionsScreen(),
          group: 'Billing',
          description: 'Subscriptions bought by customers'),
      NavItem(payments, 'Payments', Icons.payments_outlined,
          (_) => const PaymentsScreen(),
          group: 'Billing',
          description: 'Payments and their verification'),
      NavItem(commission, 'Commission', Icons.percent_rounded,
          (_) => const CommissionScreen(),
          group: 'Billing',
          description: 'Commission % and what caretaker admins pay'),
      NavItem(invoices, 'Invoices', Icons.receipt_long_outlined,
          (_) => const InvoicesScreen(),
          group: 'Billing',
          description: 'Invoices generated for payments'),
      NavItem(payouts, 'Caretaker Payouts', Icons.account_balance_wallet_outlined,
          (_) => const PayoutsScreen(),
          group: 'Billing',
          description: 'Money owed / paid to caretakers'),
      NavItem(ratings, 'Ratings', Icons.star_outline,
          (_) => const RatingsScreen(),
          group: 'Quality',
          description: 'Feedback given by customers'),
      NavItem(performance, 'Performance', Icons.insights_outlined,
          (_) => const PerformanceScreen(),
          group: 'Quality',
          description: 'Performance reports of caretakers'),
      NavItem(complaints, 'Complaints', Icons.report_problem_outlined,
          (_) => const ComplaintsScreen(),
          group: 'Quality',
          description: 'Complaints and their resolution'),
      NavItem(notifications, 'Notifications', Icons.notifications_outlined,
          (_) => const NotificationsScreen(),
          group: 'System',
          description: 'Messages sent to users',
          // Opened from the bell in the top bar.
          inMenu: false),
      NavItem(documents, 'Documents', Icons.description_outlined,
          (_) => const DocumentsScreen(),
          group: 'System',
          description: 'Uploaded documents and their verification'),
      NavItem(reports, 'Reports', Icons.bar_chart,
          (_) => const ReportsScreen(),
          group: 'System',
          description: 'Generated reports'),
      NavItem(auditLogs, 'Audit Logs', Icons.history,
          (_) => const AuditLogsScreen(),
          group: 'System',
          description: 'Recorded administrative activity',
          inMenu: false),
      NavItem(aiAssistant, 'AI Assistant', Icons.smart_toy_outlined,
          (_) => const AiAssistantScreen(),
          group: 'System',
          description: 'Chat with the assistant'),
      NavItem(profile, 'Profile', Icons.person_outline,
          (_) => const ProfileScreen(),
          group: 'System',
          description: 'Your account'),
    ],
  };
}
