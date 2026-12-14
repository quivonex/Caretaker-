// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class ReportModel extends BaseModel {
  const ReportModel({
    required int id,
    this.generatedByEmail,
    required this.title,
    required this.reportType,
    this.dateFrom,
    this.dateTo,
    this.description,
    this.reportData,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.generatedBy,
  }) : super(id);

  final String? generatedByEmail;
  final String title;
  final String reportType;
  final String? dateFrom;
  final String? dateTo;
  final String? description;
  final dynamic reportData;
  final bool isActive;
  final String createdAt;
  final String updatedAt;
  final int? generatedBy;

  factory ReportModel.fromJson(Json j) => ReportModel(
        id: asInt(j['id']),
        generatedByEmail: asStringOrNull(j['generated_by_email']),
        title: asString(j['title']),
        reportType: asString(j['report_type']),
        dateFrom: asStringOrNull(j['date_from']),
        dateTo: asStringOrNull(j['date_to']),
        description: asStringOrNull(j['description']),
        reportData: j['report_data'],
        isActive: asBool(j['is_active']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
        generatedBy: asIntOrNull(j['generated_by']),
      );
}
