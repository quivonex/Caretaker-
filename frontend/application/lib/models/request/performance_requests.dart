// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

class PerformanceGenerateRequest extends ApiRequest {
  const PerformanceGenerateRequest({
    required this.caretakerId,
    required this.periodStart,
    required this.periodEnd,
  });

  final int caretakerId;
  final String periodStart;
  final String periodEnd;

  /// Builds the request from form values keyed by backend field name.
  factory PerformanceGenerateRequest.fromForm(Json v) => PerformanceGenerateRequest(
        caretakerId: asInt(v['caretaker_id']),
        periodStart: asString(v['period_start']),
        periodEnd: asString(v['period_end']),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'caretaker_id': caretakerId,
        'period_start': periodStart,
        'period_end': periodEnd,
      });
}

class PerformanceUpdateRequest extends ApiRequest {
  const PerformanceUpdateRequest({
    required this.reportId,
    this.strengths,
    this.improvementAreas,
    this.adminRemarks,
  });

  final int reportId;
  final String? strengths;
  final String? improvementAreas;
  final String? adminRemarks;

  /// Builds the request from form values keyed by backend field name.
  factory PerformanceUpdateRequest.fromForm(Json v) => PerformanceUpdateRequest(
        reportId: asInt(v['report_id']),
        strengths: v['strengths']?.toString(),
        improvementAreas: v['improvement_areas']?.toString(),
        adminRemarks: v['admin_remarks']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'report_id': reportId,
        'strengths': strengths,
        'improvement_areas': improvementAreas,
        'admin_remarks': adminRemarks,
      });
}
