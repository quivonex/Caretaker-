import '../api/api_endpoints.dart';
import '../models/equipment/equipment_request_model.dart';
import '../utils/json.dart';
import 'base_service.dart';

/// Instrument (equipment) requests: customer asks, admin handles.
class EquipmentService extends BaseService {
  const EquipmentService(super.api);

  /// [data] holds the backend field names: equipment_name, quantity,
  /// request_type, required_from, duration_days, address, patient, notes.
  Future<String> create(Json data) => send(Endpoints.equipmentCreate, data);

  Future<List<EquipmentRequestModel>> mine() =>
      fetchList(Endpoints.equipmentMyList, EquipmentRequestModel.fromJson);

  Future<List<EquipmentRequestModel>> all({String? status}) => fetchList(
      Endpoints.equipmentAllList, EquipmentRequestModel.fromJson,
      query: status == null ? null : <String, dynamic>{'status': status});

  Future<String> cancel(int id) => send(Endpoints.equipmentCancel,
      <String, dynamic>{'equipment_request_id': id});

  Future<String> updateStatus(int id,
          {required String status, Object? quotedAmount, String? adminNotes}) =>
      send(Endpoints.equipmentUpdateStatus, <String, dynamic>{
        'equipment_request_id': id,
        'status': status,
        if (quotedAmount != null && '$quotedAmount'.isNotEmpty)
          'quoted_amount': '$quotedAmount',
        if (adminNotes != null) 'admin_notes': adminNotes,
      });
}
