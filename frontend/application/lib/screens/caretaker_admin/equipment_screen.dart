import 'package:flutter/material.dart';

import '../../models/equipment/equipment_request_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/equipment_resources.dart';
import '../shared/simple_cards.dart';

/// Caretaker admin: every customer's instrument requests.
class AdminEquipmentScreen extends StatelessWidget {
  const AdminEquipmentScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ResourcePage<EquipmentRequestModel>(
        config: equipmentConfig(context),
        recordBuilder: SimpleCards.equipment,
      );
}
