// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

class InvoiceModel extends BaseModel {
  const InvoiceModel({
    required int id,
    required this.customerEmail,
    required this.paymentId,
    this.generatedByEmail,
    required this.invoiceNumber,
    required this.invoiceDate,
    this.dueDate,
    required this.subtotal,
    this.taxPercentage,
    required this.taxAmount,
    this.discount,
    required this.totalAmount,
    this.description,
    this.status,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    required this.payment,
    required this.customer,
    this.generatedBy,
  }) : super(id);

  final String customerEmail;
  final int paymentId;
  final String? generatedByEmail;
  final String invoiceNumber;
  final String invoiceDate;
  final String? dueDate;
  final String subtotal;
  final String? taxPercentage;
  final String taxAmount;
  final String? discount;
  final String totalAmount;
  final String? description;
  final String? status;
  final String? notes;
  final String createdAt;
  final String updatedAt;
  final int payment;
  final int customer;
  final int? generatedBy;

  factory InvoiceModel.fromJson(Json j) => InvoiceModel(
        id: asInt(j['id']),
        customerEmail: asString(j['customer_email']),
        paymentId: asInt(j['payment_id']),
        generatedByEmail: asStringOrNull(j['generated_by_email']),
        invoiceNumber: asString(j['invoice_number']),
        invoiceDate: asString(j['invoice_date']),
        dueDate: asStringOrNull(j['due_date']),
        subtotal: asString(j['subtotal']),
        taxPercentage: asStringOrNull(j['tax_percentage']),
        taxAmount: asString(j['tax_amount']),
        discount: asStringOrNull(j['discount']),
        totalAmount: asString(j['total_amount']),
        description: asStringOrNull(j['description']),
        status: asStringOrNull(j['status']),
        notes: asStringOrNull(j['notes']),
        createdAt: asString(j['created_at']),
        updatedAt: asString(j['updated_at']),
        payment: asInt(j['payment']),
        customer: asInt(j['customer']),
        generatedBy: asIntOrNull(j['generated_by']),
      );
}
