// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class CaretakerModel extends BaseModel {
  const CaretakerModel({
    required int id,
    required this.user,
    required this.userEmail,
    required this.userName,
    required this.employeeCode,
    this.dateOfBirth,
    this.gender,
    this.profilePhoto,
    this.address,
    this.state,
    this.district,
    this.taluka,
    this.village,
    this.pincode,
    this.qualification,
    this.experienceYears,
    this.skills,
    this.languages,
    this.emergencyContactName,
    this.emergencyContactNumber,
    this.joiningDate,
    required this.verificationStatus,
    required this.isActive,
    this.firstName,
    this.lastName,
    this.phone,
    this.bankAccountHolder,
    this.bankName,
    this.bankAccountNumber,
    this.bankIfsc,
    this.upiId,
    this.aadhaarNumber,
    this.policeCertificate,
    this.policeCertificateNumber,
    this.isAddicted,
    this.upiQr,
    this.createdByEmail,
    required this.createdAt,
    required this.updatedAt,
  }) : super(id);

  final int user;
  final String userEmail;
  final String userName;
  final String employeeCode;
  final String? dateOfBirth;
  final String? gender;
  final String? profilePhoto;
  final String? address;
  final int? state;
  final int? district;
  final int? taluka;
  final int? village;
  final String? pincode;
  final String? qualification;
  final int? experienceYears;
  final String? skills;
  final String? languages;
  final String? emergencyContactName;
  final String? emergencyContactNumber;
  final String? joiningDate;
  final String verificationStatus;
  final bool isActive;
  final String? firstName;
  final String? lastName;
  final String? phone;
  final String? bankAccountHolder;
  final String? bankName;
  final String? bankAccountNumber;
  final String? bankIfsc;
  final String? upiId;
  final String? aadhaarNumber;

  /// Non-criminal (police) certificate file path.
  final String? policeCertificate;
  final String? policeCertificateNumber;

  /// null = not answered, false = non addict.
  final bool? isAddicted;

  /// UPI QR image the caretaker admin scans to pay this caretaker.
  final String? upiQr;

  int? get age => ageFromDob(dateOfBirth);

  /// `XXXX XXXX 1234`.
  String? get aadhaarMasked {
    final a = (aadhaarNumber ?? '').replaceAll(' ', '');
    if (a.length < 4) return aadhaarNumber;
    return 'XXXX XXXX ${a.substring(a.length - 4)}';
  }
  final String? createdByEmail;
  final String createdAt;
  final String updatedAt;

  factory CaretakerModel.fromJson(Json j) => CaretakerModel(
        id: asInt(j['id']),
        user: asInt(j['user']),
        userEmail: asString(j['user_email']),
        userName: asString(j['user_name']),
        employeeCode: asString(j['employee_code']),
        dateOfBirth: asStringOrNull(j['date_of_birth']),
        gender: asStringOrNull(j['gender']),
        profilePhoto: asStringOrNull(j['profile_photo']),
        address: asStringOrNull(j['address']),
        state: asIntOrNull(j['state']),
        district: asIntOrNull(j['district']),
        taluka: asIntOrNull(j['taluka']),
        village: asIntOrNull(j['village']),
        pincode: asStringOrNull(j['pincode']),
        qualification: asStringOrNull(j['qualification']),
        experienceYears: asIntOrNull(j['experience_years']),
        skills: asStringOrNull(j['skills']),
        languages: asStringOrNull(j['languages']),
        emergencyContactName: asStringOrNull(j['emergency_contact_name']),
        emergencyContactNumber: asStringOrNull(j['emergency_contact_number']),
        joiningDate: asStringOrNull(j['joining_date']),
        verificationStatus: asString(j['verification_status']),
        isActive: asBool(j['is_active']),
        firstName: asStringOrNull(j['first_name']),
        lastName: asStringOrNull(j['last_name']),
        phone: asStringOrNull(j['phone']),
        bankAccountHolder: asStringOrNull(j['bank_account_holder']),
        bankName: asStringOrNull(j['bank_name']),
        bankAccountNumber: asStringOrNull(j['bank_account_number']),
        bankIfsc: asStringOrNull(j['bank_ifsc']),
        upiId: asStringOrNull(j['upi_id']),
        aadhaarNumber: asStringOrNull(j['aadhaar_number']),
        policeCertificate: asStringOrNull(j['police_certificate']),
        policeCertificateNumber:
            asStringOrNull(j['police_certificate_number']),
        isAddicted: j['is_addicted'] is bool ? j['is_addicted'] as bool : null,
        upiQr: asStringOrNull(j['upi_qr']),
        createdByEmail: asStringOrNull(j['created_by_email']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
      );
}
