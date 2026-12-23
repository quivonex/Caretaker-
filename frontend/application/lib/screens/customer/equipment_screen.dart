import 'package:flutter/material.dart';

import '../../l10n/tr_text.dart';
import '../../models/equipment/equipment_request_model.dart';
import '../../utils/app_colors.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/equipment_resources.dart';
import '../shared/instrument_catalog.dart';
import '../shared/simple_cards.dart';

/// Customer: buy or rent instruments from the price list, see the
/// requests and pay for them.
class CustomerEquipmentScreen extends StatelessWidget {
  const CustomerEquipmentScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Builder(
          builder: (context) => Column(
            children: [
              Material(
                color: AppColors.surface,
                child: TabBar(tabs: [
                  Tab(text: tr('Buy / Rent')),
                  Tab(text: tr('My requests')),
                ]),
              ),
              Expanded(
                child: TabBarView(children: [
                  InstrumentCatalogView(
                    admin: false,
                    onOrdered: () =>
                        DefaultTabController.of(context).animateTo(1),
                  ),
                  ResourcePage<EquipmentRequestModel>(
                    config: equipmentConfig(context),
                    recordBuilder: (c, e, open) =>
                        SimpleCards.equipment(c, e, open, showCustomer: false),
                  ),
                ]),
              ),
            ],
          ),
        ),
      );
}
