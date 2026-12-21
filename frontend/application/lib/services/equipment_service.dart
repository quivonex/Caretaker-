import '../api/api_endpoints.dart';
import '../api/api_exception.dart';
import '../api/upload_file.dart';
import '../models/equipment/equipment_request_model.dart';
import '../models/equipment/instrument_item_model.dart';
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

  // ---- Instrument catalog (sell / rent with prices) ----

  /// [mode] SELL or RENT keeps only items offered that way.
  /// [mine] = the caretaker admin's own items, hidden ones too.
  Future<List<InstrumentItemModel>> items({String? mode, bool mine = false}) async {
    try {
      final all = await fetchList(
          Endpoints.instrumentItemList, InstrumentItemModel.fromJson,
          data: <String, dynamic>{
            if (mode != null) 'mode': mode,
            if (mine) 'mine': true,
          });
      return [
        for (final i in all)
          if (mode == null ||
              (mode == 'SELL' && i.canSell) ||
              (mode == 'RENT' && i.canRent))
            i
      ];
    } on ApiException catch (e) {
      if (e.isNotFound) return const [];
      rethrow;
    }
  }

  Future<String> saveItem(Json values, {int? id, UploadFile? image}) async =>
      (await api.call(
              id == null
                  ? Endpoints.instrumentItemCreate
                  : Endpoints.instrumentItemUpdate,
              data: <String, dynamic>{
                for (final e in values.entries)
                  if (e.key != 'image' && e.value != null) e.key: e.value,
                if (id != null) 'item_id': id,
              },
              file: image,
              fileField: 'image'))
          .message ??
      'Saved';

  Future<String> deleteItem(int id) => send(
      Endpoints.instrumentItemDelete, <String, dynamic>{'item_id': id});
}
