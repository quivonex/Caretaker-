import '../api/api_endpoints.dart';
import '../models/patients/patient_model.dart';
import '../models/request/patient_requests.dart';
import 'base_service.dart';

class PatientService extends BaseService {
  const PatientService(super.api);

  Future<List<PatientModel>> patients() =>
      fetchList(Endpoints.patientsList, PatientModel.fromJson);

  Future<String> add(PatientCreateRequest request) =>
      send(Endpoints.patientsAdd, request.toJson());

  Future<String> update(PatientUpdateRequest request) =>
      send(Endpoints.patientsUpdate, request.toJson());

  Future<String> delete(int id) =>
      send(Endpoints.patientsDelete, <String, dynamic>{'patient_id': id});

  Future<String> setPrimary(int id) =>
      send(Endpoints.patientsSetPrimary, <String, dynamic>{'patient_id': id});
}
