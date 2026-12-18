import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import '../common/status_chip.dart';
import 'admin_card.dart';

/// One row of a [ListBlock].
class ListBlockRow {
  const ListBlockRow(this.title, {this.subtitle, this.status, this.icon});

  final String title;
  final String? subtitle;

  /// Backend status shown as a chip on the right.
  final String? status;
  final IconData? icon;
}

/// Titled card with a short list, used below the details of a record
/// (team members, accepted requests, subscribers...).
class ListBlock extends StatelessWidget {
  const ListBlock({
    super.key,
    required this.title,
    required this.rows,
    this.icon = Icons.list_alt_rounded,
    this.empty = 'Nothing here yet.',
  });

  final String title;
  final IconData icon;
  final List<ListBlockRow> rows;
  final String empty;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return AdminCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                AdminIconTile(icon, size: 32),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(title,
                      style:
                          t.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                ),
                Text('${rows.length}',
                    style: t.titleSmall?.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          const Divider(height: 1),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(empty, style: t.bodySmall),
            )
          else
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const Divider(height: 1, indent: 16),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    if (rows[i].icon != null) ...[
                      Icon(rows[i].icon, size: 18, color: AppColors.primary),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(rows[i].title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w600)),
                          if (rows[i].subtitle != null)
                            Text(rows[i].subtitle!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: t.bodySmall),
                        ],
                      ),
                    ),
                    if (rows[i].status != null) ...[
                      const SizedBox(width: 8),
                      StatusChip(rows[i].status!),
                    ],
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }
}

/// Several [ListBlock]s stacked with a gap.
class ListBlocks extends StatelessWidget {
  const ListBlocks(this.blocks, {super.key});

  final List<Widget> blocks;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < blocks.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            blocks[i],
          ],
        ],
      );
}
