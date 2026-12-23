import 'package:flutter/material.dart';

import '../../l10n/tr_text.dart';
import '../../models/equipment/equipment_request_model.dart';
import '../../utils/app_colors.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/equipment_resources.dart';
import '../shared/instrument_catalog.dart';
import '../shared/simple_cards.dart';

/// Caretaker admin: own instrument price list (sell / rent) and the
/// customers' requests for them.
class AdminEquipmentScreen extends StatelessWidget {
  const AdminEquipmentScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Column(
          children: [
            Material(
              color: AppColors.surface,
              child: TabBar(tabs: [
                Tab(text: tr('Requests')),
                Tab(text: tr('My price list')),
              ]),
            ),
            Expanded(
              child: TabBarView(children: [
                ResourcePage<EquipmentRequestModel>(
                  config: equipmentConfig(context),
                  recordBuilder: SimpleCards.equipment,
                ),
                const InstrumentCatalogView(admin: true),
              ]),
            ),
          ],
        ),
      );
}
