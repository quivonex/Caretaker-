import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';

/// Small read only table that fills its panel.
class SimpleTable extends StatelessWidget {
  const SimpleTable({super.key, required this.headings, required this.rows});

  final List<String> headings;
  final List<List<Widget>> rows;

  Widget _row(List<Widget> cells) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        child: Row(
          children: [
            for (var i = 0; i < cells.length; i++)
              Expanded(
                // The first column holds names and gets more room.
                flex: i == 0 ? 3 : 2,
                child: Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Align(
                      alignment: Alignment.centerLeft, child: cells[i]),
                ),
              ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: AppColors.fieldFill,
          child: _row([
            for (final heading in headings)
              Text(heading,
                  style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700)),
          ]),
        ),
        for (final cells in rows) ...[
          const Divider(height: 1),
          _row(cells),
        ],
      ],
    );
  }
}
