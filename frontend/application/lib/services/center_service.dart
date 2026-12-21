import 'dart:convert';

import '../api/api_endpoints.dart';
import '../api/api_exception.dart';
import '../api/upload_file.dart';
import '../models/centers/care_center_model.dart';
import '../utils/json.dart';
import 'base_service.dart';

/// Care centers: the caretaker admin fills theirs, customers browse them.
class CenterService extends BaseService {
  const CenterService(super.api);

  /// The signed-in caretaker admin's center (empty one when none yet).
  Future<CareCenterModel> mine() async {
    try {
      return await fetchOne(Endpoints.centerMy, CareCenterModel.fromJson);
    } on ApiException catch (e) {
      if (e.isNotFound) return const CareCenterModel();
      rethrow;
    }
  }

  /// [values] use backend names; facilities go as a JSON list string so they
  /// survive a multipart upload of the QR image.
  Future<String> save(Json values, [UploadFile? qr]) async {
    final data = <String, dynamic>{
      for (final e in values.entries)
        if (e.key != 'upi_qr' && e.value != null) e.key: e.value,
    };
    final f = data['facilities'];
    if (f is List) data['facilities'] = jsonEncode(f);
    return (await api.call(Endpoints.centerSave,
                data: data, file: qr, fileField: 'upi_qr'))
            .message ??
        'Saved';
  }

  /// Active centers customers can choose. Empty until the backend has them.
  Future<List<CareCenterModel>> list() async {
    try {
      return [
        for (final c in await fetchList(
            Endpoints.centerList, CareCenterModel.fromJson))
          if (c.hasCenter || c.name.isNotEmpty) c
      ];
    } on ApiException catch (e) {
      if (e.isNotFound) return const [];
      rethrow;
    }
  }
}
