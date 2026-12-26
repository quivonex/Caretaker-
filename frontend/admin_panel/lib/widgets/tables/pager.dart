import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';

/// Rows per page, "a-b of n" and numbered page buttons.
class Pager extends StatelessWidget {
  const Pager({
    super.key,
    required this.page,
    required this.pageSize,
    required this.total,
    required this.onPage,
    required this.onPageSize,
  });

  static const List<int> sizes = [10, 20, 50, 100];

  /// Zero based.
  final int page;
  final int pageSize;
  final int total;
  final ValueChanged<int> onPage;
  final ValueChanged<int> onPageSize;

  Widget _number(int index) {
    final active = index == page;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        color: active ? AppColors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: active ? null : () => onPage(index),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: Text(
                '${index + 1}',
                style: TextStyle(
                  color: active ? Colors.white : AppColors.text,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = (total / pageSize).ceil();
    final first = page * pageSize + 1;
    final last = first + pageSize - 1 > total ? total : first + pageSize - 1;
    // A window of at most five page numbers around the current page.
    var start = page - 2;
    if (start > pages - 5) start = pages - 5;
    if (start < 0) start = 0;
    final end = start + 5 > pages ? pages : start + 5;
    const muted = TextStyle(color: AppColors.textMuted, fontSize: 12.5);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 8,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Rows per page', style: muted),
              const SizedBox(width: 8),
              DropdownButton<int>(
                value: pageSize,
                isDense: true,
                underline: const SizedBox.shrink(),
                items: [
                  for (final size in sizes)
                    DropdownMenuItem<int>(
                      value: size,
                      child: Text('$size',
                          style: const TextStyle(fontSize: 12.5)),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) onPageSize(value);
                },
              ),
              const SizedBox(width: 16),
              Text('$first-$last of $total', style: muted),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Previous page',
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: page > 0 ? () => onPage(page - 1) : null,
              ),
              for (var i = start; i < end; i++) _number(i),
              IconButton(
                tooltip: 'Next page',
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: page < pages - 1 ? () => onPage(page + 1) : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
