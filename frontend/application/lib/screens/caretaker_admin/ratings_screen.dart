import 'package:flutter/material.dart';

import '../../models/ratings/rating_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/rating_resources.dart';
import '../shared/simple_cards.dart';

/// Caretaker admin: customer ratings of the team.
class AdminRatingsScreen extends StatelessWidget {
  const AdminRatingsScreen({super.key});

  @override
  Widget build(BuildContext context) => ResourcePage<RatingModel>(
        config: ratingConfig(context),
        recordBuilder: SimpleCards.rating,
      );
}
