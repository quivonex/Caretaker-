// GENERATED from the backend URL configuration. Base URL + every endpoint path.
import '../config/app_config.dart';

class ApiUrl {
  ApiUrl._();
  static const String baseUrl = AppConfig.baseUrl;
  static const String apiPrefix = '/api';
  static const String apiBase = '$baseUrl$apiPrefix';
}

/// /api/accounts/
class AccountsUrls {
  AccountsUrls._();
  static const String register = '/accounts/register/';
  static const String login = '/accounts/login/';
  static const String profile = '/accounts/profile/';
  static const String updateProfile = '/accounts/update-profile/';
  static const String sendOtp = '/accounts/send-otp/';
  static const String verifyOtp = '/accounts/verify-otp/';
  static const String resetPassword = '/accounts/reset-password/';
  static const String changePassword = '/accounts/change-password/';
  static const String tokenRefresh = '/accounts/token/refresh/';
  static const String logout = '/accounts/logout/';
  static const String checkEmail = '/accounts/check-email/';
  static const String checkPhone = '/accounts/check-phone/';
}

/// /api/customers/
class CustomersUrls {
  CustomersUrls._();
  static const String addressAdd = '/customers/address/add/';
  static const String addressList = '/customers/address/list/';
  static const String addressDetail = '/customers/address/detail/';
  static const String addressUpdate = '/customers/address/update/';
  static const String addressDelete = '/customers/address/delete/';
  static const String addressSetDefault = '/customers/address/set-default/';
  // Administrators: every customer with contact details, and one customer in full.
  static const String adminList = '/customers/admin/list/';
  static const String adminDetail = '/customers/admin/detail/';
}

/// /api/patients/
class PatientsUrls {
  PatientsUrls._();
  static const String add = '/patients/add/';
  static const String list = '/patients/list/';
  static const String detail = '/patients/detail/';
  static const String update = '/patients/update/';
  static const String delete = '/patients/delete/';
  static const String setPrimary = '/patients/set-primary/';
  static const String primary = '/patients/primary/';
}

/// /api/services/
class ServicesUrls {
  ServicesUrls._();
  static const String categoryCreate = '/services/category/create/';
  static const String categoryList = '/services/category/list/';
  static const String create = '/services/create/';
  static const String list = '/services/list/';
  static const String detail = '/services/detail/';
  static const String update = '/services/update/';
  static const String delete = '/services/delete/';
  static const String byCategory = '/services/by-category/';
}

/// /api/locations/
class LocationsUrls {
  LocationsUrls._();
  static const String stateCreate = '/locations/state/create/';
  static const String stateList = '/locations/state/list/';
  static const String stateDetail = '/locations/state/detail/';
  static const String stateUpdate = '/locations/state/update/';
  static const String stateDelete = '/locations/state/delete/';
  static const String districtCreate = '/locations/district/create/';
  static const String districtList = '/locations/district/list/';
  static const String districtDetail = '/locations/district/detail/';
  static const String districtUpdate = '/locations/district/update/';
  static const String districtDelete = '/locations/district/delete/';
  static const String talukaCreate = '/locations/taluka/create/';
  static const String talukaList = '/locations/taluka/list/';
  static const String talukaDetail = '/locations/taluka/detail/';
  static const String talukaUpdate = '/locations/taluka/update/';
  static const String talukaDelete = '/locations/taluka/delete/';
  static const String villageCreate = '/locations/village/create/';
  static const String villageList = '/locations/village/list/';
  static const String villageDetail = '/locations/village/detail/';
  static const String villageUpdate = '/locations/village/update/';
  static const String villageDelete = '/locations/village/delete/';
  static const String pincodeLookup = '/locations/pincode/lookup/';
}

/// /api/administrators/
class AdministratorsUrls {
  AdministratorsUrls._();
  static const String create = '/administrators/create/';
  static const String list = '/administrators/list/';
  static const String detail = '/administrators/detail/';
  static const String update = '/administrators/update/';
  static const String delete = '/administrators/delete/';
  static const String assignRegion = '/administrators/assign-region/';
  static const String updateRegion = '/administrators/update-region/';
  static const String myRegion = '/administrators/my-region/';
  static const String filterLocation = '/administrators/filter-location/';
  static const String changeStatus = '/administrators/change-status/';
}

/// /api/caretakers/
class CaretakersUrls {
  CaretakersUrls._();
  static const String create = '/caretakers/create/';
  static const String createAccount = '/caretakers/create-account/';
  static const String list = '/caretakers/list/';
  static const String detail = '/caretakers/detail/';
  static const String update = '/caretakers/update/';
  static const String delete = '/caretakers/delete/';
  static const String myProfile = '/caretakers/my-profile/';
  static const String myProfileUpdate = '/caretakers/my-profile/update/';
  static const String search = '/caretakers/search/';
  static const String filterLocation = '/caretakers/filter-location/';
  static const String verification = '/caretakers/verification/';
  static const String payoutsMy = '/caretakers/payouts/my/';
  static const String payoutsAll = '/caretakers/payouts/all/';
  static const String payoutsCreate = '/caretakers/payouts/create/';
  static const String payoutsUpdate = '/caretakers/payouts/update/';
  static const String payoutsRequest = '/caretakers/payouts/request/';
  static const String payoutsByCaretaker = '/caretakers/payouts/by-caretaker/';
  static const String payoutsRazorpayXPay = '/caretakers/payouts/razorpayx-pay/';
  static const String payoutsRazorpayXStatus =
      '/caretakers/payouts/razorpayx-status/';
}

/// /api/care-requests/
class CareRequestsUrls {
  CareRequestsUrls._();
  static const String create = '/care-requests/create/';
  static const String myList = '/care-requests/my-list/';
  static const String detail = '/care-requests/detail/';
  static const String allList = '/care-requests/all-list/';
  static const String update = '/care-requests/update/';
  static const String cancel = '/care-requests/cancel/';
  static const String updateStatus = '/care-requests/update-status/';
  static const String filterStatus = '/care-requests/filter-status/';
  static const String filterDate = '/care-requests/filter-date/';
  static const String search = '/care-requests/search/';
}

/// /api/availability/
class AvailabilityUrls {
  AvailabilityUrls._();
  static const String create = '/availability/create/';
  static const String myList = '/availability/my-list/';
  static const String allList = '/availability/all-list/';
  static const String update = '/availability/update/';
  static const String delete = '/availability/delete/';
  static const String changeStatus = '/availability/change-status/';
  static const String filterCaretaker = '/availability/filter-caretaker/';
  static const String filterDay = '/availability/filter-day/';
}

/// /api/assignments/
class AssignmentsUrls {
  AssignmentsUrls._();
  static const String create = '/assignments/create/';
  static const String allList = '/assignments/all-list/';
  static const String detail = '/assignments/detail/';
  static const String update = '/assignments/update/';
  static const String delete = '/assignments/delete/';
  static const String myList = '/assignments/my-list/';
  static const String customerList = '/assignments/customer-list/';
  static const String accept = '/assignments/accept/';
  static const String reject = '/assignments/reject/';
  static const String filterCaretaker = '/assignments/filter-caretaker/';
  static const String filterStatus = '/assignments/filter-status/';
  static const String caretakerCandidates = '/assignments/caretaker-candidates/';
}

/// /api/attendance/
class AttendanceUrls {
  AttendanceUrls._();
  static const String checkIn = '/attendance/check-in/';
  static const String checkOut = '/attendance/check-out/';
  static const String myList = '/attendance/my-list/';
  static const String allList = '/attendance/all-list/';
  static const String detail = '/attendance/detail/';
  static const String update = '/attendance/update/';
  static const String delete = '/attendance/delete/';
  static const String filterDate = '/attendance/filter-date/';
  static const String monthly = '/attendance/monthly/';
  static const String filterCaretaker = '/attendance/filter-caretaker/';
}

/// /api/service-tracking/
class ServiceTrackingUrls {
  ServiceTrackingUrls._();
  static const String start = '/service-tracking/start/';
  static const String myList = '/service-tracking/my-list/';
  static const String allList = '/service-tracking/all-list/';
  static const String detail = '/service-tracking/detail/';
  static const String update = '/service-tracking/update/';
  static const String complete = '/service-tracking/complete/';
  static const String cancel = '/service-tracking/cancel/';
  static const String filterStatus = '/service-tracking/filter-status/';
  static const String filterDate = '/service-tracking/filter-date/';
  static const String delete = '/service-tracking/delete/';
}

/// /api/subscriptions/
class SubscriptionsUrls {
  SubscriptionsUrls._();
  static const String plansCreate = '/subscriptions/plans/create/';
  static const String plansList = '/subscriptions/plans/list/';
  static const String plansUpdate = '/subscriptions/plans/update/';
  static const String plansDelete = '/subscriptions/plans/delete/';
  static const String subscribe = '/subscriptions/subscribe/';
  static const String myList = '/subscriptions/my-list/';
  static const String allList = '/subscriptions/all-list/';
  static const String detail = '/subscriptions/detail/';
  static const String cancel = '/subscriptions/cancel/';
  static const String filterStatus = '/subscriptions/filter-status/';
}

/// /api/payments/
class PaymentsUrls {
  PaymentsUrls._();
  static const String create = '/payments/create/';
  static const String myList = '/payments/my-list/';
  static const String allList = '/payments/all-list/';
  static const String detail = '/payments/detail/';
  static const String verify = '/payments/verify/';
  static const String refund = '/payments/refund/';
  static const String refundComplete = '/payments/refund-complete/';
  static const String update = '/payments/update/';
  static const String delete = '/payments/delete/';
  static const String filterStatus = '/payments/filter-status/';
  static const String filterDate = '/payments/filter-date/';
  static const String razorpayCreateOrder = '/payments/razorpay/create-order/';
  static const String razorpayVerify = '/payments/razorpay/verify/';
}

/// /api/invoices/
class InvoicesUrls {
  InvoicesUrls._();
  static const String create = '/invoices/create/';
  static const String myList = '/invoices/my-list/';
  static const String allList = '/invoices/all-list/';
  static const String detail = '/invoices/detail/';
  static const String update = '/invoices/update/';
  static const String cancel = '/invoices/cancel/';
  static const String filterStatus = '/invoices/filter-status/';
  static const String filterDate = '/invoices/filter-date/';
  static const String customerList = '/invoices/customer-list/';
  static const String regenerate = '/invoices/regenerate/';
  static const String downloadLink = '/invoices/download-link/';
}

/// /api/ratings/
class RatingsUrls {
  RatingsUrls._();
  static const String create = '/ratings/create/';
  static const String myList = '/ratings/my-list/';
  static const String allList = '/ratings/all-list/';
  static const String detail = '/ratings/detail/';
  static const String update = '/ratings/update/';
  static const String delete = '/ratings/delete/';
  static const String approve = '/ratings/approve/';
  static const String reject = '/ratings/reject/';
  static const String caretakerList = '/ratings/caretaker-list/';
  static const String caretakerSummary = '/ratings/caretaker-summary/';
}

/// /api/performance/
class PerformanceUrls {
  PerformanceUrls._();
  static const String generate = '/performance/generate/';
  static const String myList = '/performance/my-list/';
  static const String allList = '/performance/all-list/';
  static const String detail = '/performance/detail/';
  static const String update = '/performance/update/';
  static const String delete = '/performance/delete/';
  static const String filterStatus = '/performance/filter-status/';
  static const String filterDate = '/performance/filter-date/';
  static const String caretakerList = '/performance/caretaker-list/';
  static const String dashboard = '/performance/dashboard/';
}

/// /api/complaints/
class ComplaintsUrls {
  ComplaintsUrls._();
  static const String create = '/complaints/create/';
  static const String myList = '/complaints/my-list/';
  static const String allList = '/complaints/all-list/';
  static const String detail = '/complaints/detail/';
  static const String assign = '/complaints/assign/';
  static const String updateStatus = '/complaints/update-status/';
  static const String update = '/complaints/update/';
  static const String delete = '/complaints/delete/';
  static const String filterStatus = '/complaints/filter-status/';
  static const String filterPriority = '/complaints/filter-priority/';
}

/// /api/notifications/
class NotificationsUrls {
  NotificationsUrls._();
  static const String send = '/notifications/send/';
  static const String myList = '/notifications/my-list/';
  static const String detail = '/notifications/detail/';
  static const String markRead = '/notifications/mark-read/';
  static const String markAllRead = '/notifications/mark-all-read/';
  static const String unread = '/notifications/unread/';
  static const String delete = '/notifications/delete/';
  static const String deleteAll = '/notifications/delete-all/';
  static const String filterType = '/notifications/filter-type/';
  static const String dashboard = '/notifications/dashboard/';
  static const String deviceRegister = '/notifications/device/register/';
  static const String deviceUnregister = '/notifications/device/unregister/';
}

/// /api/documents/
class DocumentsUrls {
  DocumentsUrls._();
  static const String upload = '/documents/upload/';
  static const String myList = '/documents/my-list/';
  static const String allList = '/documents/all-list/';
  static const String detail = '/documents/detail/';
  static const String update = '/documents/update/';
  static const String delete = '/documents/delete/';
  static const String approve = '/documents/approve/';
  static const String reject = '/documents/reject/';
  static const String filterType = '/documents/filter-type/';
  static const String filterStatus = '/documents/filter-status/';
}

/// /api/reports/
class ReportsUrls {
  ReportsUrls._();
  static const String generate = '/reports/generate/';
  static const String allList = '/reports/all-list/';
  static const String myList = '/reports/my-list/';
  static const String detail = '/reports/detail/';
  static const String update = '/reports/update/';
  static const String delete = '/reports/delete/';
  static const String filterType = '/reports/filter-type/';
  static const String filterDate = '/reports/filter-date/';
  static const String dashboard = '/reports/dashboard/';
  static const String regenerate = '/reports/regenerate/';
}

/// /api/audit-logs/
class AuditLogsUrls {
  AuditLogsUrls._();
  static const String create = '/audit-logs/create/';
  static const String allList = '/audit-logs/all-list/';
  static const String myList = '/audit-logs/my-list/';
  static const String detail = '/audit-logs/detail/';
  static const String filterModule = '/audit-logs/filter-module/';
  static const String filterAction = '/audit-logs/filter-action/';
  static const String filterDate = '/audit-logs/filter-date/';
  static const String filterUser = '/audit-logs/filter-user/';
  static const String dashboard = '/audit-logs/dashboard/';
  static const String search = '/audit-logs/search/';
}

/// /api/ai-assistant/
class AiAssistantUrls {
  AiAssistantUrls._();
  static const String createSession = '/ai-assistant/create-session/';
  static const String sendMessage = '/ai-assistant/send-message/';
  static const String mySessions = '/ai-assistant/my-sessions/';
  static const String chatHistory = '/ai-assistant/chat-history/';
  static const String sessionDetail = '/ai-assistant/session-detail/';
  static const String renameSession = '/ai-assistant/rename-session/';
  static const String closeSession = '/ai-assistant/close-session/';
  static const String feedback = '/ai-assistant/feedback/';
  static const String deleteSession = '/ai-assistant/delete-session/';
  static const String dashboard = '/ai-assistant/dashboard/';
  // Floating help chat (customer / caretaker / admin).
  static const String ask = '/ai-assistant/ask/';
  static const String welcome = '/ai-assistant/welcome/';
}

/// /api/equipment/  (instrument requests)
class EquipmentUrls {
  EquipmentUrls._();
  static const String create = '/equipment/create/';
  static const String myList = '/equipment/my-list/';
  static const String allList = '/equipment/all-list/';
  static const String detail = '/equipment/detail/';
  static const String cancel = '/equipment/cancel/';
  static const String updateStatus = '/equipment/update-status/';
}

/// Caretaker admin (team) endpoints.
class TeamAdminUrls {
  TeamAdminUrls._();
  static const String team = '/caretakers/team/';
  static const String registrationOtp = '/caretakers/registration/send-otp/';
  static const String registrationVerify =
      '/caretakers/registration/verify-otp/';
  static const String requestAccept = '/care-requests/admin-accept/';
  static const String requestReject = '/care-requests/admin-reject/';
  static const String teamWork = '/assignments/team/';
  static const String workStatus = '/assignments/update-work-status/';
  static const String teamAttendance = '/attendance/team/';
  static const String paymentsOverview = '/payments/overview/';
  static const String myProfile = '/administrators/my-profile/';
  static const String myProfileUpdate = '/administrators/my-profile/update/';
  static const String loginSendOtp = '/accounts/login/send-otp/';
  static const String loginVerifyOtp = '/accounts/login/verify-otp/';
}

/// Care centers, instrument catalog, commission and UPI payments.
/// Agreed in project-files contracts/frontend-api-contract.md.
class CareCenterUrls {
  CareCenterUrls._();
  static const String my = '/centers/my/';
  static const String save = '/centers/save/';
  static const String list = '/centers/list/';
}

class InstrumentItemUrls {
  InstrumentItemUrls._();
  static const String list = '/equipment/items/list/';
  static const String create = '/equipment/items/create/';
  static const String update = '/equipment/items/update/';
  static const String delete = '/equipment/items/delete/';
}

class CommissionUrls {
  CommissionUrls._();
  static const String settings = '/payments/commission/settings/';
  static const String settingsUpdate = '/payments/commission/settings/update/';
  static const String due = '/payments/commission/due/';
  static const String all = '/payments/commission/all/';
  static const String razorpayCreateOrder =
      '/payments/commission/razorpay/create-order/';
  static const String razorpayVerify = '/payments/commission/razorpay/verify/';
  static const String mark = '/payments/commission/mark/';
}

class UpiPaymentUrls {
  UpiPaymentUrls._();
  static const String payee = '/payments/payee/';
  static const String submit = '/payments/upi/submit/';
  static const String received = '/payments/received/';
  static const String customerResponse = '/care-requests/customer-response/';
  static const String attendanceByAssignment = '/attendance/by-assignment/';
}
