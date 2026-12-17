// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

class ReportGenerateRequest extends ApiRequest {
  const ReportGenerateRequest({
    required this.reportType,
    required this.title,
    this.dateFrom,
    this.dateTo,
    this.description,
  });

  final String reportType;
  final String title;
  final String? dateFrom;
  final String? dateTo;
  final String? description;

  /// Builds the request from form values keyed by backend field name.
  factory ReportGenerateRequest.fromForm(Json v) => ReportGenerateRequest(
        reportType: asString(v['report_type']),
        title: asString(v['title']),
        dateFrom: v['date_from']?.toString(),
        dateTo: v['date_to']?.toString(),
        description: v['description']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'report_type': reportType,
        'title': title,
        'date_from': dateFrom,
        'date_to': dateTo,
        'description': description,
      });
}

class ReportUpdateRequest extends ApiRequest {
  const ReportUpdateRequest({
    required this.reportId,
    this.title,
    this.description,
  });

  final int reportId;
  final String? title;
  final String? description;

  /// Builds the request from form values keyed by backend field name.
  factory ReportUpdateRequest.fromForm(Json v) => ReportUpdateRequest(
        reportId: asInt(v['report_id']),
        title: v['title']?.toString(),
        description: v['description']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'report_id': reportId,
        'title': title,
        'description': description,
      });
}
