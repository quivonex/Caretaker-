import 'package:flutter/material.dart';

import '../../models/ratings/rating_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/rating_resources.dart';

class CustomerRatingsScreen extends StatelessWidget {
  const CustomerRatingsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ResourcePage<RatingModel>(config: ratingConfig(context));
}
