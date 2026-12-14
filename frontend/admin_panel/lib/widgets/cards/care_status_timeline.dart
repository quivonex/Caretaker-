import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';

/// Progress of a care request through the backend workflow.
class CareStatusTimeline extends StatelessWidget {
  const CareStatusTimeline({super.key, required this.status});

  final String status;

  static const List<String> _steps = [
    'PENDING', 'REVIEWING', 'APPROVED', 'ASSIGNED', 'IN_PROGRESS', 'COMPLETED',
  ];

  @override
  Widget build(BuildContext context) {
    final current = _steps.indexOf(status);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Request status',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            if (current < 0)
              Text('This request is ${Fmt.label(status).toLowerCase()}.',
                  style: const TextStyle(color: AppColors.danger))
            else
              for (var i = 0; i < _steps.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(
                        i <= current
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: i <= current
                            ? AppColors.success
                            : AppColors.textMuted,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        Fmt.label(_steps[i]),
                        style: TextStyle(
                            fontWeight: i == current
                                ? FontWeight.w700
                                : FontWeight.w400),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
