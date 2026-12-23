import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';

/// Progress of a care request through the backend workflow.
class CareStatusTimeline extends StatelessWidget {
  const CareStatusTimeline({
    super.key,
    required this.status,
    this.showCurrentLabel = false,
    this.createdAt,
  });

  final String status;
  final bool showCurrentLabel;
  final String? createdAt;

  static const List<String> _steps = [
    'PENDING', 'REVIEWING', 'APPROVED', 'ASSIGNED', 'IN_PROGRESS', 'COMPLETED',
  ];

  Widget _step(int index, int current) {
    final done = index <= current;
    final last = index == _steps.length - 1;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Icon(
              done ? Icons.check_circle : Icons.radio_button_unchecked,
              color: done ? AppColors.success : AppColors.textMuted,
              size: 24,
            ),
            if (!last)
              Container(
                width: 2,
                height: 22,
                color: index < current ? AppColors.success : AppColors.border,
              ),
          ],
        ),
        const SizedBox(width: 12),
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            Fmt.label(_steps[index]),
            style: TextStyle(
              fontWeight: index == current ? FontWeight.w800 : FontWeight.w500,
              color: done ? AppColors.text : AppColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = _steps.indexOf(
      showCurrentLabel ? status.trim().toUpperCase() : status,
    );
    if (showCurrentLabel) return _activity(current);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Request status',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            if (current < 0)
              Text('This request is ${Fmt.label(status).toLowerCase()}.',
                  style: const TextStyle(color: AppColors.danger))
            else
              for (var i = 0; i < _steps.length; i++) _step(i, current),
          ],
        ),
      ),
    );
  }
  Widget _activity(int current) {
    const navy = Color(0xFF26403D);
    const teal = Color(0xFF275E58);
    final created = Fmt.dateTime(createdAt);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Colors.white, Color(0xFFEDF6F5)]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDEE9E8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.layers_outlined, color: teal),
              SizedBox(width: 8),
              Expanded(
                child: Text('Request Activity',
                    style: TextStyle(color: navy, fontSize: 16, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (current < 0)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(Fmt.label(status), style: TextStyle(color: AppColors.status(status))),
            )
          else
            for (var i = 0; i < _steps.length; i++)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: i == current ? const Color(0xFFE9F1EC) : null,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 19,
                        child: Column(
                          children: [
                            Expanded(child: Container(
                              width: 2,
                              color: i == 0 ? Colors.transparent : i <= current
                                  ? const Color(0xFF365D58) : const Color(0xFFC4CDCC),
                            )),
                            Icon(
                              i <= current ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                              color: i <= current ? const Color(0xFF365D58) : const Color(0xFF758280),
                              size: 19,
                            ),
                            Expanded(child: Container(
                              width: 2,
                              color: i == _steps.length - 1 ? Colors.transparent : i < current
                                  ? const Color(0xFF365D58) : const Color(0xFFC4CDCC),
                            )),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 3,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                Fmt.label(_steps[i]),
                                style: TextStyle(
                                  color: navy,
                                  fontWeight: i == current ? FontWeight.w800 : FontWeight.w500,
                                ),
                              ),
                              if (i == current)
                                const Text('Current status',
                                    style: TextStyle(color: Color(0xFF2A4541), fontSize: 11)),
                              if (i == 0 && created != null && created.isNotEmpty && created != '-')
                                Text(created, style: const TextStyle(color: Color(0xFF576A67), fontSize: 11)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
