import '../api/api_endpoints.dart';
import '../api/api_exception.dart';
import '../models/payments/commission_models.dart';
import '../utils/json.dart';
import 'base_service.dart';

/// Super admin: commission percentages and what caretaker admins owe.
class CommissionService extends BaseService {
  const CommissionService(super.api);

  Future<CommissionSettings> settings() async {
    try {
      return await fetchOne(
          Endpoints.commissionSettings, CommissionSettings.fromJson);
    } on ApiException catch (e) {
      if (e.isNotFound) return const CommissionSettings();
      rethrow;
    }
  }

  /// Any of care_commission_percent, equipment_sell_commission_percent,
  /// equipment_rent_commission_percent.
  Future<String> updateSettings(Json values) =>
      send(Endpoints.commissionSettingsUpdate, values);

  Future<List<CommissionEntry>> all({String? status}) async {
    try {
      return await fetchList(Endpoints.commissionAll, CommissionEntry.fromJson,
          data: <String, dynamic>{if (status != null) 'status': status});
    } on ApiException catch (e) {
      if (e.isNotFound) return const [];
      rethrow;
    }
  }

  /// Money received outside Razorpay: PAID, WAIVED or back to DUE.
  Future<String> mark(int id, String status, {String? reference}) =>
      send(Endpoints.commissionMark, <String, dynamic>{
        'commission_id': id,
        'status': status,
        if (reference != null && reference.isNotEmpty) 'reference': reference,
      });
}
