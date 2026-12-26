// HTTP method + path for every backend call.
import 'api_url.dart';

enum HttpMethod { get, post, patch, delete }

class ApiEndpoint {
  const ApiEndpoint(this.method, this.path, {this.requiresAuth = true});
  final HttpMethod method;
  final String path;
  final bool requiresAuth;
}

class Endpoints {
  Endpoints._();

  // accounts
  static const ApiEndpoint accountsRegister =
      ApiEndpoint(HttpMethod.post, AccountsUrls.register, requiresAuth: false);
  static const ApiEndpoint accountsLogin =
      ApiEndpoint(HttpMethod.post, AccountsUrls.login, requiresAuth: false);
  static const ApiEndpoint accountsProfile =
      ApiEndpoint(HttpMethod.post, AccountsUrls.profile);
  static const ApiEndpoint accountsUpdateProfile =
      ApiEndpoint(HttpMethod.post, AccountsUrls.updateProfile);
  static const ApiEndpoint accountsSendOtp =
      ApiEndpoint(HttpMethod.post, AccountsUrls.sendOtp, requiresAuth: false);
  static const ApiEndpoint accountsVerifyOtp =
      ApiEndpoint(HttpMethod.post, AccountsUrls.verifyOtp, requiresAuth: false);
  static const ApiEndpoint accountsResetPassword =
      ApiEndpoint(HttpMethod.post, AccountsUrls.resetPassword, requiresAuth: false);
  static const ApiEndpoint accountsChangePassword =
      ApiEndpoint(HttpMethod.post, AccountsUrls.changePassword);
  static const ApiEndpoint accountsTokenRefresh =
      ApiEndpoint(HttpMethod.post, AccountsUrls.tokenRefresh, requiresAuth: false);
  static const ApiEndpoint accountsLogout =
      ApiEndpoint(HttpMethod.post, AccountsUrls.logout, requiresAuth: false);
  static const ApiEndpoint accountsCheckEmail =
      ApiEndpoint(HttpMethod.post, AccountsUrls.checkEmail, requiresAuth: false);
  static const ApiEndpoint accountsCheckPhone =
      ApiEndpoint(HttpMethod.post, AccountsUrls.checkPhone, requiresAuth: false);

  // customers
  static const ApiEndpoint customersAddressAdd =
      ApiEndpoint(HttpMethod.post, CustomersUrls.addressAdd);
  static const ApiEndpoint customersAddressList =
      ApiEndpoint(HttpMethod.post, CustomersUrls.addressList);
  static const ApiEndpoint customersAddressDetail =
      ApiEndpoint(HttpMethod.post, CustomersUrls.addressDetail);
  static const ApiEndpoint customersAddressUpdate =
      ApiEndpoint(HttpMethod.post, CustomersUrls.addressUpdate);
  static const ApiEndpoint customersAddressDelete =
      ApiEndpoint(HttpMethod.post, CustomersUrls.addressDelete);
  static const ApiEndpoint customersAddressSetDefault =
      ApiEndpoint(HttpMethod.post, CustomersUrls.addressSetDefault);
  static const ApiEndpoint customersAdminList =
      ApiEndpoint(HttpMethod.post, CustomersUrls.adminList);
  static const ApiEndpoint customersAdminDetail =
      ApiEndpoint(HttpMethod.post, CustomersUrls.adminDetail);

  // patients
  static const ApiEndpoint patientsAdd =
      ApiEndpoint(HttpMethod.post, PatientsUrls.add);
  static const ApiEndpoint patientsList =
      ApiEndpoint(HttpMethod.post, PatientsUrls.list);
  static const ApiEndpoint patientsDetail =
      ApiEndpoint(HttpMethod.post, PatientsUrls.detail);
  static const ApiEndpoint patientsUpdate =
      ApiEndpoint(HttpMethod.post, PatientsUrls.update);
  static const ApiEndpoint patientsDelete =
      ApiEndpoint(HttpMethod.post, PatientsUrls.delete);
  static const ApiEndpoint patientsSetPrimary =
      ApiEndpoint(HttpMethod.post, PatientsUrls.setPrimary);
  static const ApiEndpoint patientsPrimary =
      ApiEndpoint(HttpMethod.post, PatientsUrls.primary);

  // services
  static const ApiEndpoint servicesCategoryCreate =
      ApiEndpoint(HttpMethod.post, ServicesUrls.categoryCreate);
  static const ApiEndpoint servicesCategoryList =
      ApiEndpoint(HttpMethod.post, ServicesUrls.categoryList);
  static const ApiEndpoint servicesCreate =
      ApiEndpoint(HttpMethod.post, ServicesUrls.create);
  static const ApiEndpoint servicesList =
      ApiEndpoint(HttpMethod.post, ServicesUrls.list);
  static const ApiEndpoint servicesDetail =
      ApiEndpoint(HttpMethod.post, ServicesUrls.detail);
  static const ApiEndpoint servicesUpdate =
      ApiEndpoint(HttpMethod.post, ServicesUrls.update);
  static const ApiEndpoint servicesDelete =
      ApiEndpoint(HttpMethod.post, ServicesUrls.delete);
  static const ApiEndpoint servicesByCategory =
      ApiEndpoint(HttpMethod.post, ServicesUrls.byCategory);

  // locations
  static const ApiEndpoint locationsStateCreate =
      ApiEndpoint(HttpMethod.post, LocationsUrls.stateCreate);
  static const ApiEndpoint locationsStateList =
      ApiEndpoint(HttpMethod.post, LocationsUrls.stateList);
  static const ApiEndpoint locationsStateDetail =
      ApiEndpoint(HttpMethod.post, LocationsUrls.stateDetail);
  static const ApiEndpoint locationsStateUpdate =
      ApiEndpoint(HttpMethod.post, LocationsUrls.stateUpdate);
  static const ApiEndpoint locationsStateDelete =
      ApiEndpoint(HttpMethod.post, LocationsUrls.stateDelete);
  static const ApiEndpoint locationsDistrictCreate =
      ApiEndpoint(HttpMethod.post, LocationsUrls.districtCreate);
  static const ApiEndpoint locationsDistrictList =
      ApiEndpoint(HttpMethod.post, LocationsUrls.districtList);
  static const ApiEndpoint locationsDistrictDetail =
      ApiEndpoint(HttpMethod.post, LocationsUrls.districtDetail);
  static const ApiEndpoint locationsDistrictUpdate =
      ApiEndpoint(HttpMethod.post, LocationsUrls.districtUpdate);
  static const ApiEndpoint locationsDistrictDelete =
      ApiEndpoint(HttpMethod.post, LocationsUrls.districtDelete);
  static const ApiEndpoint locationsTalukaCreate =
      ApiEndpoint(HttpMethod.post, LocationsUrls.talukaCreate);
  static const ApiEndpoint locationsTalukaList =
      ApiEndpoint(HttpMethod.post, LocationsUrls.talukaList);
  static const ApiEndpoint locationsTalukaDetail =
      ApiEndpoint(HttpMethod.post, LocationsUrls.talukaDetail);
  static const ApiEndpoint locationsTalukaUpdate =
      ApiEndpoint(HttpMethod.post, LocationsUrls.talukaUpdate);
  static const ApiEndpoint locationsTalukaDelete =
      ApiEndpoint(HttpMethod.post, LocationsUrls.talukaDelete);
  static const ApiEndpoint locationsVillageCreate =
      ApiEndpoint(HttpMethod.post, LocationsUrls.villageCreate);
  static const ApiEndpoint locationsVillageList =
      ApiEndpoint(HttpMethod.post, LocationsUrls.villageList);
  static const ApiEndpoint locationsVillageDetail =
      ApiEndpoint(HttpMethod.post, LocationsUrls.villageDetail);
  static const ApiEndpoint locationsVillageUpdate =
      ApiEndpoint(HttpMethod.post, LocationsUrls.villageUpdate);
  static const ApiEndpoint locationsVillageDelete =
      ApiEndpoint(HttpMethod.post, LocationsUrls.villageDelete);
  static const ApiEndpoint locationsPincodeLookup =
      ApiEndpoint(HttpMethod.post, LocationsUrls.pincodeLookup);

  // administrators
  static const ApiEndpoint administratorsCreate =
      ApiEndpoint(HttpMethod.post, AdministratorsUrls.create);
  static const ApiEndpoint administratorsList =
      ApiEndpoint(HttpMethod.post, AdministratorsUrls.list);
  static const ApiEndpoint administratorsDetail =
      ApiEndpoint(HttpMethod.post, AdministratorsUrls.detail);
  static const ApiEndpoint administratorsUpdate =
      ApiEndpoint(HttpMethod.post, AdministratorsUrls.update);
  static const ApiEndpoint administratorsDelete =
      ApiEndpoint(HttpMethod.post, AdministratorsUrls.delete);
  static const ApiEndpoint administratorsAssignRegion =
      ApiEndpoint(HttpMethod.post, AdministratorsUrls.assignRegion);
  static const ApiEndpoint administratorsUpdateRegion =
      ApiEndpoint(HttpMethod.post, AdministratorsUrls.updateRegion);
  static const ApiEndpoint administratorsMyRegion =
      ApiEndpoint(HttpMethod.post, AdministratorsUrls.myRegion);
  static const ApiEndpoint administratorsFilterLocation =
      ApiEndpoint(HttpMethod.post, AdministratorsUrls.filterLocation);
  static const ApiEndpoint administratorsChangeStatus =
      ApiEndpoint(HttpMethod.post, AdministratorsUrls.changeStatus);

  // caretakers
  static const ApiEndpoint caretakersCreate =
      ApiEndpoint(HttpMethod.post, CaretakersUrls.create);
  static const ApiEndpoint caretakersCreateAccount =
      ApiEndpoint(HttpMethod.post, CaretakersUrls.createAccount);
  static const ApiEndpoint caretakersList =
      ApiEndpoint(HttpMethod.post, CaretakersUrls.list);
  static const ApiEndpoint caretakersDetail =
      ApiEndpoint(HttpMethod.post, CaretakersUrls.detail);
  static const ApiEndpoint caretakersUpdate =
      ApiEndpoint(HttpMethod.post, CaretakersUrls.update);
  static const ApiEndpoint caretakersDelete =
      ApiEndpoint(HttpMethod.post, CaretakersUrls.delete);
  static const ApiEndpoint caretakersMyProfile =
      ApiEndpoint(HttpMethod.post, CaretakersUrls.myProfile);
  static const ApiEndpoint caretakersMyProfileUpdate =
      ApiEndpoint(HttpMethod.post, CaretakersUrls.myProfileUpdate);
  static const ApiEndpoint caretakersSearch =
      ApiEndpoint(HttpMethod.post, CaretakersUrls.search);
  static const ApiEndpoint caretakersFilterLocation =
      ApiEndpoint(HttpMethod.post, CaretakersUrls.filterLocation);
  static const ApiEndpoint caretakersVerification =
      ApiEndpoint(HttpMethod.post, CaretakersUrls.verification);
  static const ApiEndpoint payoutsMy =
      ApiEndpoint(HttpMethod.post, CaretakersUrls.payoutsMy);
  static const ApiEndpoint payoutsAll =
      ApiEndpoint(HttpMethod.post, CaretakersUrls.payoutsAll);
  static const ApiEndpoint payoutsCreate =
      ApiEndpoint(HttpMethod.post, CaretakersUrls.payoutsCreate);
  static const ApiEndpoint payoutsUpdate =
      ApiEndpoint(HttpMethod.post, CaretakersUrls.payoutsUpdate);
  static const ApiEndpoint payoutsRequest =
      ApiEndpoint(HttpMethod.post, CaretakersUrls.payoutsRequest);
  static const ApiEndpoint payoutsByCaretaker =
      ApiEndpoint(HttpMethod.post, CaretakersUrls.payoutsByCaretaker);
  static const ApiEndpoint payoutsRazorpayXPay =
      ApiEndpoint(HttpMethod.post, CaretakersUrls.payoutsRazorpayXPay);
  static const ApiEndpoint payoutsRazorpayXStatus =
      ApiEndpoint(HttpMethod.post, CaretakersUrls.payoutsRazorpayXStatus);

  // care-requests
  static const ApiEndpoint careRequestsCreate =
      ApiEndpoint(HttpMethod.post, CareRequestsUrls.create);
  static const ApiEndpoint careRequestsMyList =
      ApiEndpoint(HttpMethod.post, CareRequestsUrls.myList);
  static const ApiEndpoint careRequestsDetail =
      ApiEndpoint(HttpMethod.post, CareRequestsUrls.detail);
  static const ApiEndpoint careRequestsAllList =
      ApiEndpoint(HttpMethod.post, CareRequestsUrls.allList);
  static const ApiEndpoint careRequestsUpdate =
      ApiEndpoint(HttpMethod.post, CareRequestsUrls.update);
  static const ApiEndpoint careRequestsCancel =
      ApiEndpoint(HttpMethod.post, CareRequestsUrls.cancel);
  static const ApiEndpoint careRequestsUpdateStatus =
      ApiEndpoint(HttpMethod.post, CareRequestsUrls.updateStatus);
  static const ApiEndpoint careRequestsFilterStatus =
      ApiEndpoint(HttpMethod.post, CareRequestsUrls.filterStatus);
  static const ApiEndpoint careRequestsFilterDate =
      ApiEndpoint(HttpMethod.post, CareRequestsUrls.filterDate);
  static const ApiEndpoint careRequestsSearch =
      ApiEndpoint(HttpMethod.post, CareRequestsUrls.search);

  // availability
  static const ApiEndpoint availabilityCreate =
      ApiEndpoint(HttpMethod.post, AvailabilityUrls.create);
  static const ApiEndpoint availabilityMyList =
      ApiEndpoint(HttpMethod.post, AvailabilityUrls.myList);
  static const ApiEndpoint availabilityAllList =
      ApiEndpoint(HttpMethod.post, AvailabilityUrls.allList);
  static const ApiEndpoint availabilityUpdate =
      ApiEndpoint(HttpMethod.post, AvailabilityUrls.update);
  static const ApiEndpoint availabilityDelete =
      ApiEndpoint(HttpMethod.post, AvailabilityUrls.delete);
  static const ApiEndpoint availabilityChangeStatus =
      ApiEndpoint(HttpMethod.post, AvailabilityUrls.changeStatus);
  static const ApiEndpoint availabilityFilterCaretaker =
      ApiEndpoint(HttpMethod.post, AvailabilityUrls.filterCaretaker);
  static const ApiEndpoint availabilityFilterDay =
      ApiEndpoint(HttpMethod.post, AvailabilityUrls.filterDay);

  // assignments
  static const ApiEndpoint assignmentsCreate =
      ApiEndpoint(HttpMethod.post, AssignmentsUrls.create);
  static const ApiEndpoint assignmentsAllList =
      ApiEndpoint(HttpMethod.post, AssignmentsUrls.allList);
  static const ApiEndpoint assignmentsDetail =
      ApiEndpoint(HttpMethod.post, AssignmentsUrls.detail);
  static const ApiEndpoint assignmentsUpdate =
      ApiEndpoint(HttpMethod.post, AssignmentsUrls.update);
  static const ApiEndpoint assignmentsDelete =
      ApiEndpoint(HttpMethod.post, AssignmentsUrls.delete);
  static const ApiEndpoint assignmentsMyList =
      ApiEndpoint(HttpMethod.post, AssignmentsUrls.myList);
  static const ApiEndpoint assignmentsCustomerList =
      ApiEndpoint(HttpMethod.post, AssignmentsUrls.customerList);
  static const ApiEndpoint assignmentsAccept =
      ApiEndpoint(HttpMethod.post, AssignmentsUrls.accept);
  static const ApiEndpoint assignmentsReject =
      ApiEndpoint(HttpMethod.post, AssignmentsUrls.reject);
  static const ApiEndpoint assignmentsFilterCaretaker =
      ApiEndpoint(HttpMethod.post, AssignmentsUrls.filterCaretaker);
  static const ApiEndpoint assignmentsFilterStatus =
      ApiEndpoint(HttpMethod.post, AssignmentsUrls.filterStatus);
  static const ApiEndpoint assignmentsCaretakerCandidates =
      ApiEndpoint(HttpMethod.post, AssignmentsUrls.caretakerCandidates);

  // attendance
  static const ApiEndpoint attendanceCheckIn =
      ApiEndpoint(HttpMethod.post, AttendanceUrls.checkIn);
  static const ApiEndpoint attendanceCheckOut =
      ApiEndpoint(HttpMethod.post, AttendanceUrls.checkOut);
  static const ApiEndpoint attendanceMyList =
      ApiEndpoint(HttpMethod.post, AttendanceUrls.myList);
  static const ApiEndpoint attendanceAllList =
      ApiEndpoint(HttpMethod.post, AttendanceUrls.allList);
  static const ApiEndpoint attendanceDetail =
      ApiEndpoint(HttpMethod.post, AttendanceUrls.detail);
  static const ApiEndpoint attendanceUpdate =
      ApiEndpoint(HttpMethod.post, AttendanceUrls.update);
  static const ApiEndpoint attendanceDelete =
      ApiEndpoint(HttpMethod.post, AttendanceUrls.delete);
  static const ApiEndpoint attendanceFilterDate =
      ApiEndpoint(HttpMethod.post, AttendanceUrls.filterDate);
  static const ApiEndpoint attendanceMonthly =
      ApiEndpoint(HttpMethod.post, AttendanceUrls.monthly);
  static const ApiEndpoint attendanceFilterCaretaker =
      ApiEndpoint(HttpMethod.post, AttendanceUrls.filterCaretaker);

  // service-tracking
  static const ApiEndpoint serviceTrackingStart =
      ApiEndpoint(HttpMethod.post, ServiceTrackingUrls.start);
  static const ApiEndpoint serviceTrackingMyList =
      ApiEndpoint(HttpMethod.post, ServiceTrackingUrls.myList);
  static const ApiEndpoint serviceTrackingAllList =
      ApiEndpoint(HttpMethod.post, ServiceTrackingUrls.allList);
  static const ApiEndpoint serviceTrackingDetail =
      ApiEndpoint(HttpMethod.post, ServiceTrackingUrls.detail);
  static const ApiEndpoint serviceTrackingUpdate =
      ApiEndpoint(HttpMethod.post, ServiceTrackingUrls.update);
  static const ApiEndpoint serviceTrackingComplete =
      ApiEndpoint(HttpMethod.post, ServiceTrackingUrls.complete);
  static const ApiEndpoint serviceTrackingCancel =
      ApiEndpoint(HttpMethod.post, ServiceTrackingUrls.cancel);
  static const ApiEndpoint serviceTrackingFilterStatus =
      ApiEndpoint(HttpMethod.post, ServiceTrackingUrls.filterStatus);
  static const ApiEndpoint serviceTrackingFilterDate =
      ApiEndpoint(HttpMethod.post, ServiceTrackingUrls.filterDate);
  static const ApiEndpoint serviceTrackingDelete =
      ApiEndpoint(HttpMethod.post, ServiceTrackingUrls.delete);

  // subscriptions
  static const ApiEndpoint subscriptionsPlansCreate =
      ApiEndpoint(HttpMethod.post, SubscriptionsUrls.plansCreate);
  static const ApiEndpoint subscriptionsPlansList =
      ApiEndpoint(HttpMethod.post, SubscriptionsUrls.plansList);
  static const ApiEndpoint subscriptionsPlansUpdate =
      ApiEndpoint(HttpMethod.post, SubscriptionsUrls.plansUpdate);
  static const ApiEndpoint subscriptionsPlansDelete =
      ApiEndpoint(HttpMethod.post, SubscriptionsUrls.plansDelete);
  static const ApiEndpoint subscriptionsSubscribe =
      ApiEndpoint(HttpMethod.post, SubscriptionsUrls.subscribe);
  static const ApiEndpoint subscriptionsMyList =
      ApiEndpoint(HttpMethod.post, SubscriptionsUrls.myList);
  static const ApiEndpoint subscriptionsAllList =
      ApiEndpoint(HttpMethod.post, SubscriptionsUrls.allList);
  static const ApiEndpoint subscriptionsDetail =
      ApiEndpoint(HttpMethod.post, SubscriptionsUrls.detail);
  static const ApiEndpoint subscriptionsCancel =
      ApiEndpoint(HttpMethod.post, SubscriptionsUrls.cancel);
  static const ApiEndpoint subscriptionsFilterStatus =
      ApiEndpoint(HttpMethod.post, SubscriptionsUrls.filterStatus);

  // payments
  static const ApiEndpoint paymentsCreate =
      ApiEndpoint(HttpMethod.post, PaymentsUrls.create);
  static const ApiEndpoint paymentsMyList =
      ApiEndpoint(HttpMethod.post, PaymentsUrls.myList);
  static const ApiEndpoint paymentsAllList =
      ApiEndpoint(HttpMethod.post, PaymentsUrls.allList);
  static const ApiEndpoint paymentsDetail =
      ApiEndpoint(HttpMethod.post, PaymentsUrls.detail);
  static const ApiEndpoint paymentsVerify =
      ApiEndpoint(HttpMethod.post, PaymentsUrls.verify);
  static const ApiEndpoint paymentsRefund =
      ApiEndpoint(HttpMethod.post, PaymentsUrls.refund);
  static const ApiEndpoint paymentsRefundComplete =
      ApiEndpoint(HttpMethod.post, PaymentsUrls.refundComplete);
  static const ApiEndpoint paymentsUpdate =
      ApiEndpoint(HttpMethod.post, PaymentsUrls.update);
  static const ApiEndpoint paymentsDelete =
      ApiEndpoint(HttpMethod.post, PaymentsUrls.delete);
  static const ApiEndpoint paymentsFilterStatus =
      ApiEndpoint(HttpMethod.post, PaymentsUrls.filterStatus);
  static const ApiEndpoint paymentsFilterDate =
      ApiEndpoint(HttpMethod.post, PaymentsUrls.filterDate);
  static const ApiEndpoint paymentsRazorpayCreateOrder =
      ApiEndpoint(HttpMethod.post, PaymentsUrls.razorpayCreateOrder);
  static const ApiEndpoint paymentsRazorpayVerify =
      ApiEndpoint(HttpMethod.post, PaymentsUrls.razorpayVerify);

  // invoices
  static const ApiEndpoint invoicesCreate =
      ApiEndpoint(HttpMethod.post, InvoicesUrls.create);
  static const ApiEndpoint invoicesMyList =
      ApiEndpoint(HttpMethod.get, InvoicesUrls.myList);
  static const ApiEndpoint invoicesAllList =
      ApiEndpoint(HttpMethod.get, InvoicesUrls.allList);
  static const ApiEndpoint invoicesDetail =
      ApiEndpoint(HttpMethod.get, InvoicesUrls.detail);
  static const ApiEndpoint invoicesUpdate =
      ApiEndpoint(HttpMethod.post, InvoicesUrls.update);
  static const ApiEndpoint invoicesCancel =
      ApiEndpoint(HttpMethod.post, InvoicesUrls.cancel);
  static const ApiEndpoint invoicesFilterStatus =
      ApiEndpoint(HttpMethod.get, InvoicesUrls.filterStatus);
  static const ApiEndpoint invoicesFilterDate =
      ApiEndpoint(HttpMethod.get, InvoicesUrls.filterDate);
  static const ApiEndpoint invoicesCustomerList =
      ApiEndpoint(HttpMethod.get, InvoicesUrls.customerList);
  static const ApiEndpoint invoicesRegenerate =
      ApiEndpoint(HttpMethod.post, InvoicesUrls.regenerate);
  static const ApiEndpoint invoicesDownloadLink =
      ApiEndpoint(HttpMethod.post, InvoicesUrls.downloadLink);

  // ratings
  static const ApiEndpoint ratingsCreate =
      ApiEndpoint(HttpMethod.post, RatingsUrls.create);
  static const ApiEndpoint ratingsMyList =
      ApiEndpoint(HttpMethod.get, RatingsUrls.myList);
  static const ApiEndpoint ratingsAllList =
      ApiEndpoint(HttpMethod.get, RatingsUrls.allList);
  static const ApiEndpoint ratingsDetail =
      ApiEndpoint(HttpMethod.get, RatingsUrls.detail);
  static const ApiEndpoint ratingsUpdate =
      ApiEndpoint(HttpMethod.post, RatingsUrls.update);
  static const ApiEndpoint ratingsDelete =
      ApiEndpoint(HttpMethod.post, RatingsUrls.delete);
  static const ApiEndpoint ratingsApprove =
      ApiEndpoint(HttpMethod.post, RatingsUrls.approve);
  static const ApiEndpoint ratingsReject =
      ApiEndpoint(HttpMethod.post, RatingsUrls.reject);
  static const ApiEndpoint ratingsCaretakerList =
      ApiEndpoint(HttpMethod.get, RatingsUrls.caretakerList);
  static const ApiEndpoint ratingsCaretakerSummary =
      ApiEndpoint(HttpMethod.get, RatingsUrls.caretakerSummary);

  // performance
  static const ApiEndpoint performanceGenerate =
      ApiEndpoint(HttpMethod.post, PerformanceUrls.generate);
  static const ApiEndpoint performanceMyList =
      ApiEndpoint(HttpMethod.get, PerformanceUrls.myList);
  static const ApiEndpoint performanceAllList =
      ApiEndpoint(HttpMethod.get, PerformanceUrls.allList);
  static const ApiEndpoint performanceDetail =
      ApiEndpoint(HttpMethod.get, PerformanceUrls.detail);
  static const ApiEndpoint performanceUpdate =
      ApiEndpoint(HttpMethod.post, PerformanceUrls.update);
  static const ApiEndpoint performanceDelete =
      ApiEndpoint(HttpMethod.post, PerformanceUrls.delete);
  static const ApiEndpoint performanceFilterStatus =
      ApiEndpoint(HttpMethod.get, PerformanceUrls.filterStatus);
  static const ApiEndpoint performanceFilterDate =
      ApiEndpoint(HttpMethod.get, PerformanceUrls.filterDate);
  static const ApiEndpoint performanceCaretakerList =
      ApiEndpoint(HttpMethod.get, PerformanceUrls.caretakerList);
  static const ApiEndpoint performanceDashboard =
      ApiEndpoint(HttpMethod.get, PerformanceUrls.dashboard);

  // complaints
  static const ApiEndpoint complaintsCreate =
      ApiEndpoint(HttpMethod.post, ComplaintsUrls.create);
  static const ApiEndpoint complaintsMyList =
      ApiEndpoint(HttpMethod.get, ComplaintsUrls.myList);
  static const ApiEndpoint complaintsAllList =
      ApiEndpoint(HttpMethod.get, ComplaintsUrls.allList);
  static const ApiEndpoint complaintsDetail =
      ApiEndpoint(HttpMethod.get, ComplaintsUrls.detail);
  static const ApiEndpoint complaintsAssign =
      ApiEndpoint(HttpMethod.post, ComplaintsUrls.assign);
  static const ApiEndpoint complaintsUpdateStatus =
      ApiEndpoint(HttpMethod.post, ComplaintsUrls.updateStatus);
  static const ApiEndpoint complaintsUpdate =
      ApiEndpoint(HttpMethod.post, ComplaintsUrls.update);
  static const ApiEndpoint complaintsDelete =
      ApiEndpoint(HttpMethod.post, ComplaintsUrls.delete);
  static const ApiEndpoint complaintsFilterStatus =
      ApiEndpoint(HttpMethod.get, ComplaintsUrls.filterStatus);
  static const ApiEndpoint complaintsFilterPriority =
      ApiEndpoint(HttpMethod.get, ComplaintsUrls.filterPriority);

  // notifications
  static const ApiEndpoint notificationsDeviceRegister =
      ApiEndpoint(HttpMethod.post, NotificationsUrls.deviceRegister);
  static const ApiEndpoint notificationsDeviceUnregister =
      ApiEndpoint(HttpMethod.post, NotificationsUrls.deviceUnregister);
  static const ApiEndpoint notificationsSend =
      ApiEndpoint(HttpMethod.post, NotificationsUrls.send);
  static const ApiEndpoint notificationsMyList =
      ApiEndpoint(HttpMethod.get, NotificationsUrls.myList);
  static const ApiEndpoint notificationsDetail =
      ApiEndpoint(HttpMethod.get, NotificationsUrls.detail);
  static const ApiEndpoint notificationsMarkRead =
      ApiEndpoint(HttpMethod.post, NotificationsUrls.markRead);
  static const ApiEndpoint notificationsMarkAllRead =
      ApiEndpoint(HttpMethod.post, NotificationsUrls.markAllRead);
  static const ApiEndpoint notificationsUnread =
      ApiEndpoint(HttpMethod.get, NotificationsUrls.unread);
  static const ApiEndpoint notificationsDelete =
      ApiEndpoint(HttpMethod.post, NotificationsUrls.delete);
  static const ApiEndpoint notificationsDeleteAll =
      ApiEndpoint(HttpMethod.post, NotificationsUrls.deleteAll);
  static const ApiEndpoint notificationsFilterType =
      ApiEndpoint(HttpMethod.get, NotificationsUrls.filterType);
  static const ApiEndpoint notificationsDashboard =
      ApiEndpoint(HttpMethod.get, NotificationsUrls.dashboard);

  // documents
  static const ApiEndpoint documentsUpload =
      ApiEndpoint(HttpMethod.post, DocumentsUrls.upload);
  static const ApiEndpoint documentsMyList =
      ApiEndpoint(HttpMethod.get, DocumentsUrls.myList);
  static const ApiEndpoint documentsAllList =
      ApiEndpoint(HttpMethod.get, DocumentsUrls.allList);
  static const ApiEndpoint documentsDetail =
      ApiEndpoint(HttpMethod.get, DocumentsUrls.detail);
  static const ApiEndpoint documentsUpdate =
      ApiEndpoint(HttpMethod.patch, DocumentsUrls.update);
  static const ApiEndpoint documentsDelete =
      ApiEndpoint(HttpMethod.delete, DocumentsUrls.delete);
  static const ApiEndpoint documentsApprove =
      ApiEndpoint(HttpMethod.post, DocumentsUrls.approve);
  static const ApiEndpoint documentsReject =
      ApiEndpoint(HttpMethod.post, DocumentsUrls.reject);
  static const ApiEndpoint documentsFilterType =
      ApiEndpoint(HttpMethod.get, DocumentsUrls.filterType);
  static const ApiEndpoint documentsFilterStatus =
      ApiEndpoint(HttpMethod.get, DocumentsUrls.filterStatus);

  // reports
  static const ApiEndpoint reportsGenerate =
      ApiEndpoint(HttpMethod.post, ReportsUrls.generate);
  static const ApiEndpoint reportsAllList =
      ApiEndpoint(HttpMethod.post, ReportsUrls.allList);
  static const ApiEndpoint reportsMyList =
      ApiEndpoint(HttpMethod.post, ReportsUrls.myList);
  static const ApiEndpoint reportsDetail =
      ApiEndpoint(HttpMethod.post, ReportsUrls.detail);
  static const ApiEndpoint reportsUpdate =
      ApiEndpoint(HttpMethod.post, ReportsUrls.update);
  static const ApiEndpoint reportsDelete =
      ApiEndpoint(HttpMethod.post, ReportsUrls.delete);
  static const ApiEndpoint reportsFilterType =
      ApiEndpoint(HttpMethod.post, ReportsUrls.filterType);
  static const ApiEndpoint reportsFilterDate =
      ApiEndpoint(HttpMethod.post, ReportsUrls.filterDate);
  static const ApiEndpoint reportsDashboard =
      ApiEndpoint(HttpMethod.post, ReportsUrls.dashboard);
  static const ApiEndpoint reportsRegenerate =
      ApiEndpoint(HttpMethod.post, ReportsUrls.regenerate);

  // audit-logs
  static const ApiEndpoint auditLogsCreate =
      ApiEndpoint(HttpMethod.post, AuditLogsUrls.create);
  static const ApiEndpoint auditLogsAllList =
      ApiEndpoint(HttpMethod.post, AuditLogsUrls.allList);
  static const ApiEndpoint auditLogsMyList =
      ApiEndpoint(HttpMethod.post, AuditLogsUrls.myList);
  static const ApiEndpoint auditLogsDetail =
      ApiEndpoint(HttpMethod.post, AuditLogsUrls.detail);
  static const ApiEndpoint auditLogsFilterModule =
      ApiEndpoint(HttpMethod.post, AuditLogsUrls.filterModule);
  static const ApiEndpoint auditLogsFilterAction =
      ApiEndpoint(HttpMethod.post, AuditLogsUrls.filterAction);
  static const ApiEndpoint auditLogsFilterDate =
      ApiEndpoint(HttpMethod.post, AuditLogsUrls.filterDate);
  static const ApiEndpoint auditLogsFilterUser =
      ApiEndpoint(HttpMethod.post, AuditLogsUrls.filterUser);
  static const ApiEndpoint auditLogsDashboard =
      ApiEndpoint(HttpMethod.post, AuditLogsUrls.dashboard);
  static const ApiEndpoint auditLogsSearch =
      ApiEndpoint(HttpMethod.post, AuditLogsUrls.search);

  // ai-assistant
  static const ApiEndpoint aiAssistantCreateSession =
      ApiEndpoint(HttpMethod.post, AiAssistantUrls.createSession);
  static const ApiEndpoint aiAssistantSendMessage =
      ApiEndpoint(HttpMethod.post, AiAssistantUrls.sendMessage);
  static const ApiEndpoint aiAssistantMySessions =
      ApiEndpoint(HttpMethod.post, AiAssistantUrls.mySessions);
  static const ApiEndpoint aiAssistantChatHistory =
      ApiEndpoint(HttpMethod.post, AiAssistantUrls.chatHistory);
  static const ApiEndpoint aiAssistantSessionDetail =
      ApiEndpoint(HttpMethod.post, AiAssistantUrls.sessionDetail);
  static const ApiEndpoint aiAssistantRenameSession =
      ApiEndpoint(HttpMethod.post, AiAssistantUrls.renameSession);
  static const ApiEndpoint aiAssistantCloseSession =
      ApiEndpoint(HttpMethod.post, AiAssistantUrls.closeSession);
  static const ApiEndpoint aiAssistantFeedback =
      ApiEndpoint(HttpMethod.post, AiAssistantUrls.feedback);
  static const ApiEndpoint aiAssistantDeleteSession =
      ApiEndpoint(HttpMethod.post, AiAssistantUrls.deleteSession);
  static const ApiEndpoint aiAssistantDashboard =
      ApiEndpoint(HttpMethod.post, AiAssistantUrls.dashboard);
  static const ApiEndpoint aiAssistantAsk =
      ApiEndpoint(HttpMethod.post, AiAssistantUrls.ask);
  static const ApiEndpoint aiAssistantWelcome =
      ApiEndpoint(HttpMethod.post, AiAssistantUrls.welcome);

  // equipment (instrument requests)
  static const ApiEndpoint equipmentCreate =
      ApiEndpoint(HttpMethod.post, EquipmentUrls.create);
  static const ApiEndpoint equipmentMyList =
      ApiEndpoint(HttpMethod.get, EquipmentUrls.myList);
  static const ApiEndpoint equipmentAllList =
      ApiEndpoint(HttpMethod.get, EquipmentUrls.allList);
  static const ApiEndpoint equipmentDetail =
      ApiEndpoint(HttpMethod.post, EquipmentUrls.detail);
  static const ApiEndpoint equipmentCancel =
      ApiEndpoint(HttpMethod.post, EquipmentUrls.cancel);
  static const ApiEndpoint equipmentUpdateStatus =
      ApiEndpoint(HttpMethod.post, EquipmentUrls.updateStatus);

  // caretaker admin (team)
  static const ApiEndpoint team =
      ApiEndpoint(HttpMethod.post, TeamAdminUrls.team);
  static const ApiEndpoint registrationOtp =
      ApiEndpoint(HttpMethod.post, TeamAdminUrls.registrationOtp);
  static const ApiEndpoint registrationVerify =
      ApiEndpoint(HttpMethod.post, TeamAdminUrls.registrationVerify);
  static const ApiEndpoint requestAccept =
      ApiEndpoint(HttpMethod.post, TeamAdminUrls.requestAccept);
  static const ApiEndpoint requestReject =
      ApiEndpoint(HttpMethod.post, TeamAdminUrls.requestReject);
  static const ApiEndpoint teamWork =
      ApiEndpoint(HttpMethod.post, TeamAdminUrls.teamWork);
  static const ApiEndpoint workStatus =
      ApiEndpoint(HttpMethod.post, TeamAdminUrls.workStatus);
  static const ApiEndpoint teamAttendance =
      ApiEndpoint(HttpMethod.post, TeamAdminUrls.teamAttendance);
  static const ApiEndpoint paymentsOverview =
      ApiEndpoint(HttpMethod.post, TeamAdminUrls.paymentsOverview);
  static const ApiEndpoint adminMyProfile =
      ApiEndpoint(HttpMethod.post, TeamAdminUrls.myProfile);
  static const ApiEndpoint adminMyProfileUpdate =
      ApiEndpoint(HttpMethod.post, TeamAdminUrls.myProfileUpdate);
  static const ApiEndpoint loginSendOtp = ApiEndpoint(
      HttpMethod.post, TeamAdminUrls.loginSendOtp, requiresAuth: false);
  static const ApiEndpoint loginVerifyOtp = ApiEndpoint(
      HttpMethod.post, TeamAdminUrls.loginVerifyOtp, requiresAuth: false);

  // care centers
  static const ApiEndpoint centerMy =
      ApiEndpoint(HttpMethod.post, CareCenterUrls.my);
  static const ApiEndpoint centerSave =
      ApiEndpoint(HttpMethod.post, CareCenterUrls.save);
  static const ApiEndpoint centerList =
      ApiEndpoint(HttpMethod.post, CareCenterUrls.list);

  // instrument catalog
  static const ApiEndpoint instrumentItemList =
      ApiEndpoint(HttpMethod.post, InstrumentItemUrls.list);
  static const ApiEndpoint instrumentItemCreate =
      ApiEndpoint(HttpMethod.post, InstrumentItemUrls.create);
  static const ApiEndpoint instrumentItemUpdate =
      ApiEndpoint(HttpMethod.post, InstrumentItemUrls.update);
  static const ApiEndpoint instrumentItemDelete =
      ApiEndpoint(HttpMethod.post, InstrumentItemUrls.delete);

  // commission to the super admin
  static const ApiEndpoint commissionSettings =
      ApiEndpoint(HttpMethod.post, CommissionUrls.settings);
  static const ApiEndpoint commissionSettingsUpdate =
      ApiEndpoint(HttpMethod.post, CommissionUrls.settingsUpdate);
  static const ApiEndpoint commissionDue =
      ApiEndpoint(HttpMethod.post, CommissionUrls.due);
  static const ApiEndpoint commissionAll =
      ApiEndpoint(HttpMethod.post, CommissionUrls.all);
  static const ApiEndpoint commissionRazorpayCreateOrder =
      ApiEndpoint(HttpMethod.post, CommissionUrls.razorpayCreateOrder);
  static const ApiEndpoint commissionRazorpayVerify =
      ApiEndpoint(HttpMethod.post, CommissionUrls.razorpayVerify);

  // customer pays the caretaker admin by UPI QR
  static const ApiEndpoint paymentsPayee =
      ApiEndpoint(HttpMethod.post, UpiPaymentUrls.payee);
  static const ApiEndpoint paymentsReceived =
      ApiEndpoint(HttpMethod.post, UpiPaymentUrls.received);
  static const ApiEndpoint commissionMark =
      ApiEndpoint(HttpMethod.post, CommissionUrls.mark);
  static const ApiEndpoint paymentsUpiSubmit =
      ApiEndpoint(HttpMethod.post, UpiPaymentUrls.submit);
  static const ApiEndpoint careRequestsCustomerResponse =
      ApiEndpoint(HttpMethod.post, UpiPaymentUrls.customerResponse);
  static const ApiEndpoint attendanceByAssignment =
      ApiEndpoint(HttpMethod.post, UpiPaymentUrls.attendanceByAssignment);
}
