// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class PerformanceModel extends BaseModel {
  const PerformanceModel({
    required int id,
    required this.caretakerEmail,
    this.generatedByEmail,
    required this.periodStart,
    required this.periodEnd,
    required this.totalAssignments,
    required this.completedAssignments,
    required this.cancelledAssignments,
    required this.totalAttendanceDays,
    required this.totalWorkingHours,
    required this.averageRating,
    required this.totalRatings,
    required this.performanceScore,
    required this.performanceStatus,
    this.strengths,
    this.improvementAreas,
    this.adminRemarks,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    required this.caretaker,
    this.generatedBy,
  }) : super(id);

  final String caretakerEmail;
  final String? generatedByEmail;
  final String periodStart;
  final String periodEnd;
  final int totalAssignments;
  final int completedAssignments;
  final int cancelledAssignments;
  final int totalAttendanceDays;
  final String totalWorkingHours;
  final String averageRating;
  final int totalRatings;
  final String performanceScore;
  final String performanceStatus;
  final String? strengths;
  final String? improvementAreas;
  final String? adminRemarks;
  final bool isActive;
  final String createdAt;
  final String updatedAt;
  final int caretaker;
  final int? generatedBy;

  factory PerformanceModel.fromJson(Json j) => PerformanceModel(
        id: asInt(j['id']),
        caretakerEmail: asString(j['caretaker_email']),
        generatedByEmail: asStringOrNull(j['generated_by_email']),
        periodStart: asString(j['period_start']),
        periodEnd: asString(j['period_end']),
        totalAssignments: asInt(j['total_assignments']),
        completedAssignments: asInt(j['completed_assignments']),
        cancelledAssignments: asInt(j['cancelled_assignments']),
        totalAttendanceDays: asInt(j['total_attendance_days']),
        totalWorkingHours: asString(j['total_working_hours']),
        averageRating: asString(j['average_rating']),
        totalRatings: asInt(j['total_ratings']),
        performanceScore: asString(j['performance_score']),
        performanceStatus: asString(j['performance_status']),
        strengths: asStringOrNull(j['strengths']),
        improvementAreas: asStringOrNull(j['improvement_areas']),
        adminRemarks: asStringOrNull(j['admin_remarks']),
        isActive: asBool(j['is_active']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
        caretaker: asInt(j['caretaker']),
        generatedBy: asIntOrNull(j['generated_by']),
      );
}
