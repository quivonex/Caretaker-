import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../models/centers/care_center_model.dart';
import '../../widgets/common/async_view.dart';
import '../caretaker_admin/team/center_screen.dart' show CenterCard;
import '../shared/care_request_resources.dart';
import '../shared/context_ext.dart';

/// Customer: caretaker centers with their facilities and rates.
class CustomerCentersScreen extends StatelessWidget {
  const CustomerCentersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AsyncView<List<CareCenterModel>>(
      load: context.services.centers.list,
      builder: (context, centers, reload) => RefreshIndicator(
        onRefresh: reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Text(
                'Prefer care at home? Choose "At home" when you make a '
                'request. To keep the patient at a center, pick one below.',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            if (centers.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: Text('No caretaker centers yet.',
                    textAlign: TextAlign.center),
              ),
            for (final c in centers)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: CenterCard(
                  center: c,
                  onRequest: c.id == null
                      ? null
                      : () => careRequestForm(context, centerId: c.id),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
