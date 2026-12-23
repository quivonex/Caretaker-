// Caretakers an admin can send a care request to (nearest first).
import '../../utils/json.dart';

class CaretakerCandidate {
  const CaretakerCandidate({
    required this.caretakerId,
    required this.name,
    this.phone,
    this.employeeCode,
    this.village,
    this.taluka,
    this.district,
    this.pincode,
    this.distanceKm,
    required this.distanceLabel,
    required this.activeJobs,
    this.requestStatus,
    required this.busy,
    required this.alreadyAssigned,
    required this.selectable,
    this.reason,
  });

  /// User id of the caretaker (what the assign API takes).
  final int caretakerId;
  final String name;
  final String? phone;
  final String? employeeCode;
  final String? village;
  final String? taluka;
  final String? district;
  final String? pincode;
  final double? distanceKm;
  final String distanceLabel;
  final int activeJobs;

  /// Status of this caretaker's assignment on the request, if any.
  final String? requestStatus;

  /// Already accepted another request at the same date and time.
  final bool busy;
  final bool alreadyAssigned;
  final bool selectable;

  /// Why it cannot be picked.
  final String? reason;

  String get place => [village, taluka, district, pincode]
      .whereType<String>()
      .where((s) => s.isNotEmpty)
      .join(', ');

  factory CaretakerCandidate.fromJson(Json j) => CaretakerCandidate(
        caretakerId: asInt(j['caretaker_id']),
        name: asString(j['name']),
        phone: asStringOrNull(j['phone']),
        employeeCode: asStringOrNull(j['employee_code']),
        village: asStringOrNull(j['village']),
        taluka: asStringOrNull(j['taluka']),
        district: asStringOrNull(j['district']),
        pincode: asStringOrNull(j['pincode']),
        distanceKm: j['distance_km'] is num
            ? (j['distance_km'] as num).toDouble()
            : double.tryParse('${j['distance_km'] ?? ''}'),
        distanceLabel: asString(j['distance_label'], 'Distance not known'),
        activeJobs: asInt(j['active_jobs']),
        requestStatus: asStringOrNull(j['request_status']),
        busy: asBool(j['busy']),
        alreadyAssigned: asBool(j['already_assigned']),
        selectable: asBool(j['selectable']),
        reason: asStringOrNull(j['reason']),
      );
}

class CaretakerCandidates {
  const CaretakerCandidates({
    this.place,
    this.startError,
    required this.caretakers,
  });

  /// Where the caretaker has to go (city, pincode).
  final String? place;

  /// Set when the request's start date / time has already passed.
  final String? startError;
  final List<CaretakerCandidate> caretakers;

  factory CaretakerCandidates.fromJson(Json j) => CaretakerCandidates(
        place: asStringOrNull(j['place']),
        startError: asStringOrNull(j['start_error']),
        caretakers: [
          for (final c in asJsonList(j['caretakers']))
            CaretakerCandidate.fromJson(c),
        ],
      );
}
