import 'package:flutter/material.dart';

import '../../models/equipment/equipment_request_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/equipment_resources.dart';
import '../shared/simple_cards.dart';

/// Customer: ask for instruments (wheelchair, oxygen, bed ...) and pay.
class CustomerEquipmentScreen extends StatelessWidget {
  const CustomerEquipmentScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ResourcePage<EquipmentRequestModel>(
        config: equipmentConfig(context),
        recordBuilder: (c, e, open) =>
            SimpleCards.equipment(c, e, open, showCustomer: false),
      );
}
