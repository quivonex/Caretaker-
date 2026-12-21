import '../api/api_service.dart';
import '../storage/local_storage.dart';
import '../storage/token_storage.dart';
import '../storage/user_storage.dart';
import 'customer_service.dart';
import 'patient_service.dart';
import 'service_catalog_service.dart';
import 'location_service.dart';
import 'administrator_service.dart';
import 'caretaker_service.dart';
import 'care_request_service.dart';
import 'availability_service.dart';
import 'assignment_service.dart';
import 'attendance_service.dart';
import 'service_tracking_service.dart';
import 'subscription_service.dart';
import 'payment_service.dart';
import 'invoice_service.dart';
import 'rating_service.dart';
import 'performance_service.dart';
import 'complaint_service.dart';
import 'equipment_service.dart';
import 'center_service.dart';
import 'commission_service.dart';
import 'payout_service.dart';
import 'team_admin_service.dart';
import 'notification_service.dart';
import 'document_service.dart';
import 'report_service.dart';
import 'audit_log_service.dart';
import 'ai_assistant_service.dart';
import 'auth_service.dart';

/// Creates every service once and shares one HTTP client.
class AppServices {
  AppServices._(this.api, this.auth)
      : customers = CustomerService(api),
        patients = PatientService(api),
        catalog = ServiceCatalogService(api),
        locations = LocationService(api),
        administrators = AdministratorService(api),
        caretakers = CaretakerService(api),
        careRequests = CareRequestService(api),
        availability = AvailabilityService(api),
        assignments = AssignmentService(api),
        attendance = AttendanceService(api),
        tracking = ServiceTrackingService(api),
        subscriptions = SubscriptionService(api),
        payments = PaymentService(api),
        invoices = InvoiceService(api),
        ratings = RatingService(api),
        performance = PerformanceService(api),
        complaints = ComplaintService(api),
        equipment = EquipmentService(api),
        centers = CenterService(api),
        commission = CommissionService(api),
        payouts = PayoutService(api),
        team = TeamAdminService(api),
        notifications = NotificationService(api),
        documents = DocumentService(api),
        reports = ReportService(api),
        auditLogs = AuditLogService(api),
        ai = AiAssistantService(api);

  factory AppServices.create() {
    final local = LocalStorage();
    final tokens = TokenStorage(local);
    final api = ApiService(tokenStore: tokens);
    return AppServices._(api, AuthService(api, tokens, UserStorage(local)));
  }

  final ApiService api;
  final AuthService auth;
  final CustomerService customers;
  final PatientService patients;
  final ServiceCatalogService catalog;
  final LocationService locations;
  final AdministratorService administrators;
  final CaretakerService caretakers;
  final CareRequestService careRequests;
  final AvailabilityService availability;
  final AssignmentService assignments;
  final AttendanceService attendance;
  final ServiceTrackingService tracking;
  final SubscriptionService subscriptions;
  final PaymentService payments;
  final InvoiceService invoices;
  final RatingService ratings;
  final PerformanceService performance;
  final ComplaintService complaints;
  final EquipmentService equipment;
  final CenterService centers;
  final CommissionService commission;
  final PayoutService payouts;
  final TeamAdminService team;
  final NotificationService notifications;
  final DocumentService documents;
  final ReportService reports;
  final AuditLogService auditLogs;
  final AiAssistantService ai;
}
