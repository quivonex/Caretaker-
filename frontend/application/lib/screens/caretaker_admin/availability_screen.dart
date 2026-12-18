import 'package:flutter/material.dart';

import '../../models/availability/availability_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/availability_resources.dart';
import '../shared/simple_cards.dart';

/// Caretaker admin: when the team's caretakers are available.
class AdminAvailabilityScreen extends StatelessWidget {
  const AdminAvailabilityScreen({super.key});

  @override
  Widget build(BuildContext context) => ResourcePage<AvailabilityModel>(
        config: availabilityConfig(context),
        recordBuilder: SimpleCards.availability,
      );
}
