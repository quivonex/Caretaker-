// Request bodies. Keys match the backend serializers exactly.
import '../../utils/json.dart';
import 'api_request.dart';

class InvoiceCreateRequest extends ApiRequest {
  const InvoiceCreateRequest({
    required this.paymentId,
    this.taxPercentage,
    this.discount,
    this.dueDate,
    this.description,
    this.notes,
  });

  final int paymentId;
  final String? taxPercentage;
  final String? discount;
  final String? dueDate;
  final String? description;
  final String? notes;

  /// Builds the request from form values keyed by backend field name.
  factory InvoiceCreateRequest.fromForm(Json v) => InvoiceCreateRequest(
        paymentId: asInt(v['payment_id']),
        taxPercentage: v['tax_percentage']?.toString(),
        discount: v['discount']?.toString(),
        dueDate: v['due_date']?.toString(),
        description: v['description']?.toString(),
        notes: v['notes']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'payment_id': paymentId,
        'tax_percentage': taxPercentage,
        'discount': discount,
        'due_date': dueDate,
        'description': description,
        'notes': notes,
      });
}

class InvoiceUpdateRequest extends ApiRequest {
  const InvoiceUpdateRequest({
    required this.invoiceId,
    this.description,
    this.notes,
    this.dueDate,
  });

  final int invoiceId;
  final String? description;
  final String? notes;
  final String? dueDate;

  /// Builds the request from form values keyed by backend field name.
  factory InvoiceUpdateRequest.fromForm(Json v) => InvoiceUpdateRequest(
        invoiceId: asInt(v['invoice_id']),
        description: v['description']?.toString(),
        notes: v['notes']?.toString(),
        dueDate: v['due_date']?.toString(),
      );

  @override
  Json toJson() => ApiRequest.compact(<String, dynamic>{
        'invoice_id': invoiceId,
        'description': description,
        'notes': notes,
        'due_date': dueDate,
      });
}
