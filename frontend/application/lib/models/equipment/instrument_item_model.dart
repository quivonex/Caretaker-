// Response models. Field names follow the backend serializers.
import '../../utils/json.dart';
import '../base_model.dart';

/// An instrument in the caretaker admin's catalog: sold, rented or both.
class InstrumentItemModel extends BaseModel {
  const InstrumentItemModel({
    required int id,
    required this.name,
    this.description = '',
    this.image,
    this.mode = 'BOTH',
    this.sellPrice,
    this.rentBasis = 'DAILY',
    this.rentPrice,
    this.deposit,
    this.stock = 0,
    this.isActive = true,
    this.ownerName = '',
  }) : super(id);

  /// The caretaker admin who sells / rents it.
  final String ownerName;

  final String name;
  final String description;
  final String? image;

  /// SELL | RENT | BOTH.
  final String mode;
  final String? sellPrice;

  /// DAILY | MONTHLY.
  final String rentBasis;
  final String? rentPrice;
  final String? deposit;
  final int stock;
  final bool isActive;

  bool get canSell => mode == 'SELL' || mode == 'BOTH';
  bool get canRent => mode == 'RENT' || mode == 'BOTH';

  String get rentUnit => rentBasis == 'MONTHLY' ? 'month' : 'day';

  factory InstrumentItemModel.fromJson(Json j) => InstrumentItemModel(
        id: asInt(j['id']),
        name: asString(j['name']),
        description: asString(j['description']),
        image: asStringOrNull(j['image']),
        mode: asString(j['mode'], 'BOTH'),
        sellPrice: asStringOrNull(j['sell_price']),
        rentBasis: asString(j['rent_basis'], 'DAILY'),
        rentPrice: asStringOrNull(j['rent_price']),
        deposit: asStringOrNull(j['deposit']),
        stock: asInt(j['stock']),
        isActive: j['is_active'] == null || asBool(j['is_active']),
        ownerName: asString(j['owner_name']),
      );
}
