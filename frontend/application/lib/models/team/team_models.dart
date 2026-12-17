// Caretaker admin screens (apps/caretakers/team.py, payments/overview.py,
// administrators my-profile).
import '../../utils/json.dart';
import '../base_model.dart';
import '../caretakers/caretaker_model.dart';

/// A caretaker of my team with work numbers.
class TeamMember extends BaseModel {
  TeamMember(this.profile, Json stats)
    : newJobs = asInt(stats['new_jobs']),
      activeJobs = asInt(stats['active_jobs']),
      completedJobs = asInt(stats['completed_jobs']),
      presentDays = asInt(stats['present_days']),
      checkedInToday = stats['checked_in_today'] == true,
      avgRating = double.tryParse('${stats['avg_rating']}') ?? 0,
      payoutPending = asString(stats['payout_pending'], '0.00'),
      payoutPaid = asString(stats['payout_paid'], '0.00'),
      currentPatient = asStringOrNull(
        asJson(stats['current_work'])['patient_name'],
      ),
      currentWork = asStringOrNull(
        asJson(stats['current_work'])['work_status_label'],
      ),
      super(profile.id);

  final CaretakerModel profile;
  final int newJobs;
  final int activeJobs;
  final int completedJobs;
  final int presentDays;
  final bool checkedInToday;
  final double avgRating;
  final String payoutPending;
  final String payoutPaid;
  final String? currentPatient;
  final String? currentWork;

  String get name {
    final n = '${profile.firstName ?? ''} ${profile.lastName ?? ''}'.trim();
    return n.isNotEmpty
        ? n
        : (profile.userName.isNotEmpty ? profile.userName : profile.userEmail);
  }

  factory TeamMember.fromJson(Json j) =>
      TeamMember(CaretakerModel.fromJson(j), asJson(j['stats']));
}

/// One care request in the customer payments view.
class RequestPaymentRow {
  RequestPaymentRow.fromJson(Json j)
    : careRequestId = asInt(j['care_request_id']),
      customerName = asString(j['customer_name']),
      patientName = asString(j['patient_name']),
      serviceName = asString(j['service_name']),
      caretakers = [
        for (final x in (j['caretakers'] as List? ?? const [])) '$x',
      ],
      requestStatus = asString(j['request_status']),
      totalAmount = asString(j['total_amount'], '0.00'),
      paidAmount = asString(j['paid_amount'], '0.00'),
      pendingAmount = asString(j['pending_amount'], '0.00'),
      dueAmount = asString(j['due_amount'], '0.00'),
      paymentStatus = asString(j['payment_status']);

  final int careRequestId;
  final String customerName;
  final String patientName;
  final String serviceName;
  final List<String> caretakers;
  final String requestStatus;
  final String totalAmount;
  final String paidAmount;
  final String pendingAmount;
  final String dueAmount;
  final String paymentStatus;
}

class PaymentsOverview {
  PaymentsOverview.fromJson(Json raw)
    : paidAmount = asString(asJson(raw['summary'])['paid_amount'], '0.00'),
      pendingAmount = asString(
        asJson(raw['summary'])['pending_amount'],
        '0.00',
      ),
      dueAmount = asString(asJson(raw['summary'])['due_amount'], '0.00'),
      rows = asJsonList(
        raw['requests'],
      ).map(RequestPaymentRow.fromJson).toList(),
      paymentsRaw = asJsonList(raw['payments']);

  final String paidAmount;
  final String pendingAmount;
  final String dueAmount;
  final List<RequestPaymentRow> rows;
  final List<Json> paymentsRaw;
}

class AdminProfile {
  AdminProfile.fromJson(Json j)
    : email = asString(j['email']),
      firstName = asStringOrNull(j['first_name']),
      lastName = asStringOrNull(j['last_name']),
      phone = asStringOrNull(j['phone']),
      employeeCode = asString(j['employee_code']),
      designation = asStringOrNull(j['designation']),
      joiningDate = asStringOrNull(j['joining_date']),
      profilePhoto = asStringOrNull(j['profile_photo']),
      address = asStringOrNull(j['address']),
      city = asStringOrNull(j['city']),
      pincode = asStringOrNull(j['pincode']),
      bankAccountHolder = asStringOrNull(j['bank_account_holder']),
      bankName = asStringOrNull(j['bank_name']),
      bankAccountNumber = asStringOrNull(j['bank_account_number']),
      bankIfsc = asStringOrNull(j['bank_ifsc']),
      upiId = asStringOrNull(j['upi_id']),
      teamSize = asInt(j['team_size']);

  final String email;
  final String? firstName;
  final String? lastName;
  final String? phone;
  final String employeeCode;
  final String? designation;
  final String? joiningDate;
  final String? profilePhoto;
  final String? address;
  final String? city;
  final String? pincode;
  final String? bankAccountHolder;
  final String? bankName;
  final String? bankAccountNumber;
  final String? bankIfsc;
  final String? upiId;
  final int teamSize;

  String get name {
    final n = '${firstName ?? ''} ${lastName ?? ''}'.trim();
    return n.isEmpty ? email : n;
  }
}
