import '../api/api_endpoints.dart';
import '../models/customer/address_model.dart';
import '../models/customer/customer_summary.dart';
import '../models/request/customer_requests.dart';
import 'base_service.dart';

class CustomerService extends BaseService {
  const CustomerService(super.api);

  Future<List<AddressModel>> addresses() =>
      fetchList(Endpoints.customersAddressList, AddressModel.fromJson);

  Future<String> addAddress(AddressCreateRequest request) =>
      send(Endpoints.customersAddressAdd, request.toJson());

  Future<String> updateAddress(AddressUpdateRequest request) =>
      send(Endpoints.customersAddressUpdate, request.toJson());

  Future<String> deleteAddress(int id) =>
      send(Endpoints.customersAddressDelete, <String, dynamic>{'address_id': id});

  Future<String> setDefaultAddress(int id) =>
      send(Endpoints.customersAddressSetDefault, <String, dynamic>{'address_id': id});

  /// Administrators: every registered customer with contact details.
  Future<List<CustomerSummary>> adminList({String? search}) => fetchList(
      Endpoints.customersAdminList, CustomerSummary.fromJson,
      data: <String, dynamic>{if (search != null && search.isNotEmpty) 'search': search});

  /// Administrators: profile, addresses, patients, requests, payments ... of one customer.
  Future<CustomerDetail> adminDetail(int customerId) => fetchOne(
      Endpoints.customersAdminDetail, CustomerDetail.fromJson,
      data: <String, dynamic>{'customer_id': customerId});
}
