/// Roles exactly as returned by the backend.
class Roles {
  Roles._();
  static const String superAdmin = 'SUPER_ADMIN';
  static const String caretakerAdmin = 'CARETAKER_ADMIN';
  static const String caretaker = 'CARETAKER';
  static const String customer = 'CUSTOMER';
  static const Set<String> all = {superAdmin, caretakerAdmin, caretaker, customer};
  static const Set<String> admins = {superAdmin, caretakerAdmin};
}

/// Enum values defined by the backend models.
class Choices {
  Choices._();
  static const List<String> gender = ['MALE', 'FEMALE', 'OTHER'];
  static const List<String> relationship = [
    'SELF', 'FATHER', 'MOTHER', 'HUSBAND', 'WIFE', 'SON', 'DAUGHTER',
    'GRANDFATHER', 'GRANDMOTHER', 'OTHER',
  ];
  static const List<String> bloodGroup = [
    'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-', 'UNKNOWN',
  ];
  static const List<String> addressType = ['HOME', 'WORK', 'OTHER'];
  static const List<String> days = [
    'MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY', 'SUNDAY',
  ];
  static const List<String> verification = ['PENDING', 'VERIFIED', 'REJECTED'];
  static const List<String> careRequestStatus = [
    'PENDING', 'REVIEWING', 'APPROVED', 'ASSIGNED', 'IN_PROGRESS',
    'COMPLETED', 'CANCELLED', 'REJECTED',
  ];
  static const List<String> assignmentStatus = [
    'ASSIGNED', 'ACCEPTED', 'REJECTED', 'COMPLETED', 'CANCELLED',
  ];
  static const List<String> attendanceStatus = ['PRESENT', 'ABSENT', 'HALF_DAY', 'LEAVE'];
  static const List<String> trackingStatus = ['IN_PROGRESS', 'COMPLETED', 'CANCELLED'];
  static const List<String> durationType = ['MONTHLY', 'QUARTERLY', 'HALF_YEARLY', 'YEARLY'];
  static const List<String> subscriptionStatus = ['PENDING', 'ACTIVE', 'EXPIRED', 'CANCELLED'];
  static const List<String> paymentStatus = [
    'PENDING', 'SUCCESS', 'FAILED', 'REFUND_PENDING', 'REFUNDED',
  ];
  static const List<String> paymentMethod = [
    'CASH', 'UPI', 'CARD', 'NET_BANKING', 'WALLET', 'OTHER',
  ];
  static const List<String> invoiceStatus = ['DRAFT', 'GENERATED', 'CANCELLED'];
  static const List<String> complaintCategory = [
    'SERVICE_QUALITY', 'CARETAKER_BEHAVIOUR', 'LATE_SERVICE', 'PAYMENT', 'SAFETY', 'EQUIPMENT', 'OTHER',
  ];
  static const List<String> caretakerComplaintCategory = [
    'CUSTOMER_BEHAVIOUR', 'WORKPLACE_SAFETY', 'SALARY', 'PAYMENT', 'EQUIPMENT', 'SAFETY', 'OTHER',
  ];
  static const List<String> priority = ['LOW', 'MEDIUM', 'HIGH', 'URGENT'];
  static const List<String> complaintStatus = [
    'OPEN', 'ASSIGNED', 'IN_PROGRESS', 'RESOLVED', 'REJECTED', 'CLOSED',
  ];
  static const List<String> documentType = [
    'AADHAAR', 'PAN', 'ADDRESS_PROOF', 'MEDICAL_REPORT', 'CERTIFICATE',
    'POLICE_VERIFICATION', 'OTHER',
  ];
  static const List<String> documentStatus = ['PENDING', 'APPROVED', 'REJECTED'];
  static const List<String> notificationType = [
    'CARE_REQUEST', 'ASSIGNMENT', 'ATTENDANCE', 'PAYMENT', 'SUBSCRIPTION',
    'COMPLAINT', 'RATING', 'SYSTEM', 'GENERAL',
  ];
  static const List<String> reportType = [
    'CUSTOMER', 'CARETAKER', 'CARE_REQUEST', 'ASSIGNMENT', 'ATTENDANCE',
    'PAYMENT', 'INVOICE', 'SUBSCRIPTION', 'COMPLAINT', 'ALL',
  ];
  static const List<String> performanceStatus = ['EXCELLENT', 'GOOD', 'AVERAGE', 'POOR'];
  static const List<String> auditAction = [
    'CREATE', 'UPDATE', 'DELETE', 'LOGIN', 'LOGOUT', 'APPROVE', 'REJECT',
    'ASSIGN', 'CANCEL', 'OTHER',
  ];
  static const List<String> auditModule = [
    'ACCOUNTS', 'CUSTOMERS', 'CARETAKERS', 'ADMINISTRATORS', 'PATIENTS',
    'LOCATIONS', 'SERVICES', 'CARE_REQUESTS', 'ASSIGNMENTS', 'AVAILABILITY',
    'ATTENDANCE', 'SERVICE_TRACKING', 'SUBSCRIPTIONS', 'PAYMENTS', 'INVOICES',
    'RATINGS', 'PERFORMANCE', 'COMPLAINTS', 'NOTIFICATIONS', 'DOCUMENTS',
    'REPORTS', 'OTHER',
  ];
}
