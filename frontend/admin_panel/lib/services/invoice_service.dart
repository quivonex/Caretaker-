import '../api/api_endpoints.dart';
import '../models/invoices/invoice_model.dart';
import '../models/request/invoice_requests.dart';
import '../api/api_exception.dart';
import '../utils/json.dart';
import 'base_service.dart';

class InvoiceService extends BaseService {
  const InvoiceService(super.api);

  Future<String> create(InvoiceCreateRequest request) =>
      send(Endpoints.invoicesCreate, request.toJson());

  /// Short-lived link to the invoice PDF (opens without a login header).
  Future<String> downloadLink(int invoiceId) async {
    final link = await fetchOne(
        Endpoints.invoicesDownloadLink,
        (j) => asString(j['url']),
        data: <String, dynamic>{'invoice_id': invoiceId});
    if (link.isEmpty) {
      throw const ApiException('Could not prepare the invoice PDF.');
    }
    return link;
  }

  Future<List<InvoiceModel>> mine() =>
      fetchList(Endpoints.invoicesMyList, InvoiceModel.fromJson);

  Future<List<InvoiceModel>> all() =>
      fetchList(Endpoints.invoicesAllList, InvoiceModel.fromJson);

  Future<String> update(InvoiceUpdateRequest request) =>
      send(Endpoints.invoicesUpdate, request.toJson());

  Future<String> cancel(int id) =>
      send(Endpoints.invoicesCancel, <String, dynamic>{'invoice_id': id});

  Future<String> regenerate(int id) =>
      send(Endpoints.invoicesRegenerate, <String, dynamic>{'invoice_id': id});

  Future<List<InvoiceModel>> byStatus(String status) =>
      fetchList(Endpoints.invoicesFilterStatus, InvoiceModel.fromJson, query: <String, dynamic>{'status': status});

  Future<List<InvoiceModel>> byDate(String start, String end) =>
      fetchList(Endpoints.invoicesFilterDate, InvoiceModel.fromJson, query: <String, dynamic>{'start_date': start, 'end_date': end});

  Future<List<InvoiceModel>> byCustomer(int customerId) =>
      fetchList(Endpoints.invoicesCustomerList, InvoiceModel.fromJson, query: <String, dynamic>{'customer_id': customerId});
}
