import '../api/api_endpoints.dart';
import '../models/services/service_model.dart';
import '../models/request/service_requests.dart';
import 'base_service.dart';

class ServiceCatalogService extends BaseService {
  const ServiceCatalogService(super.api);

  Future<List<ServiceCategoryModel>> categories() =>
      fetchList(Endpoints.servicesCategoryList, ServiceCategoryModel.fromJson);

  Future<String> createCategory(CategoryCreateRequest request) =>
      send(Endpoints.servicesCategoryCreate, request.toJson());

  Future<List<CareServiceModel>> services() =>
      fetchList(Endpoints.servicesList, CareServiceModel.fromJson);

  Future<List<CareServiceModel>> byCategory(int categoryId) =>
      fetchList(Endpoints.servicesByCategory, CareServiceModel.fromJson, data: <String, dynamic>{'category_id': categoryId});

  Future<CareServiceModel> detail(int id) =>
      fetchOne(Endpoints.servicesDetail, CareServiceModel.fromJson, data: <String, dynamic>{'service_id': id});

  Future<String> create(ServiceCreateRequest request) =>
      send(Endpoints.servicesCreate, request.toJson());

  Future<String> update(ServiceUpdateRequest request) =>
      send(Endpoints.servicesUpdate, request.toJson());

  Future<String> delete(int id) =>
      send(Endpoints.servicesDelete, <String, dynamic>{'service_id': id});
}
