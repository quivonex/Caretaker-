import 'package:flutter/material.dart';

import '../../models/caretakers/caretaker_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/caretaker_resources.dart';

class CaretakersScreen extends StatelessWidget {
  const CaretakersScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ResourcePage<CaretakerModel>(config: caretakerConfig(context));
}
