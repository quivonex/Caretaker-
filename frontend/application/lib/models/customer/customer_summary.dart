import '../base_model.dart';

/// A customer seen in care requests, subscriptions or payments.
/// The backend has no customer list endpoint, so this is derived.
class CustomerSummary extends BaseModel {
  CustomerSummary({required int userId, required this.email}) : super(userId);

  final String email;
  int careRequests = 0;
  int subscriptions = 0;
  int payments = 0;
}
