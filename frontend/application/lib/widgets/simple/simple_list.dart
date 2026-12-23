import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../common/status_chip.dart';
import 'motion.dart';
import 'simple_design.dart' show IconTile, SimpleCard;

// ---------------------------------------------------------------------------
// Search + one filter dropdown. Used by every list in the app so all
// filters look and work the same.
// ---------------------------------------------------------------------------

/// One choice in the filter dropdown.
class FilterChoice {
  const FilterChoice(this.label, {this.icon, this.group, this.selected = false});

  final String label;
  final IconData? icon;

  /// Optional heading the choice is listed under ("Status", "Caretaker").
  final String? group;
  final bool selected;
}

/// Search field on top and, below it, one dropdown with every filter.
/// [onPick] gets the index of the chosen [choices] entry, or -1 for "All".
class FilterSearchBar extends StatelessWidget {
  const FilterSearchBar({
    super.key,
    this.controller,
    this.onSearch,
    this.hint = 'Search',
    this.choices = const [],
    this.onPick,
    this.activeLabel,
    this.onRefresh,
  });

  final TextEditingController? controller;
  final ValueChanged<String>? onSearch;
  final String hint;
  final List<FilterChoice> choices;
  final ValueChanged<int>? onPick;

  /// Text shown in the dropdown, e.g. "Status: Paid". Null = "All".
  final String? activeLabel;
  final VoidCallback? onRefresh;

  Future<void> _openMenu(BuildContext context) async {
    final t = Theme.of(context).textTheme;
    final picked = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (sheet) {
        String? lastGroup;
        final rows = <Widget>[
          _row(sheet, -1, 'All', Icons.layers_outlined, activeLabel == null),
        ];
        for (var i = 0; i < choices.length; i++) {
          final c = choices[i];
          if (c.group != null && c.group != lastGroup) {
            lastGroup = c.group;
            rows.add(Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
              child: Text(c.group!.toUpperCase(),
                  style: t.labelSmall?.copyWith(
                      color: AppColors.textSubtle, letterSpacing: .8)),
            ));
          }
          rows.add(_row(sheet, i, c.label, c.icon ?? Icons.tune_rounded,
              c.selected));
        }
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheet).height * .7),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Text('Filter', style: t.titleMedium),
                ),
                Flexible(child: ListView(shrinkWrap: true, children: rows)),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
    if (picked != null) onPick?.call(picked);
  }

  Widget _row(BuildContext sheet, int index, String label, IconData icon,
      bool selected) {
    return ListTile(
      dense: true,
      leading: Icon(icon,
          color: selected ? AppColors.primary : AppColors.textMuted),
      title: Text(label,
          style: TextStyle(
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: AppColors.text)),
      trailing: selected
          ? const Icon(Icons.check_rounded, color: AppColors.primary)
          : null,
      onTap: () => Navigator.pop(sheet, index),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final hasSearch = controller != null || onSearch != null;
    final active = activeLabel != null;
    final filter = Tooltip(
      message: tr(active ? activeLabel! : 'Filter'),
      child: Material(
        color: active ? AppColors.primary : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
              color: active ? AppColors.primary : AppColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _openMenu(context),
          child: SizedBox(
            height: 48,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.tune_rounded,
                    size: 20,
                    color: active ? Colors.white : AppColors.primary),
                if (!hasSearch) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(activeLabel ?? 'Filter: All',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: active ? Colors.white : AppColors.text)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    final search = SizedBox(
      height: 48,
      child: TextField(
        controller: controller,
        onChanged: onSearch,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: tr(hint),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          suffixIcon: onRefresh == null
              ? null
              : IconButton(
                  tooltip: tr('Refresh'),
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                  onPressed: onRefresh,
                ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (choices.isNotEmpty)
              Expanded(flex: hasSearch ? 15 : 100, child: filter),
            if (choices.isNotEmpty && hasSearch) const SizedBox(width: 8),
            if (hasSearch) Expanded(flex: 85, child: search),
          ],
        ),
        if (active && hasSearch) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: InputChip(
              visualDensity: VisualDensity.compact,
              avatar: const Icon(Icons.filter_alt_rounded,
                  size: 16, color: AppColors.primary),
              label: Text(activeLabel!),
              onPressed: () => _openMenu(context),
              onDeleted: () => onPick?.call(-1),
            ),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Count tiles
// ---------------------------------------------------------------------------

class CountItem {
  const CountItem(this.label, this.value, {this.color = AppColors.primary});

  final String label;
  final String value;
  final Color color;
}

/// A row of small tiles: "12 Total", "3 Pending" ... Centred text,
/// colourful tint, hover lift and a fade-in.
class CountRow extends StatelessWidget {
  const CountRow(this.items, {super.key});

  final List<CountItem> items;

  @override
  Widget build(BuildContext context) => StatTiles([
        for (final i in items)
          StatTileData(i.label, i.value, color: i.color),
      ]);
}

// ---------------------------------------------------------------------------
// Record card
// ---------------------------------------------------------------------------

/// Standard list card: icon, title, status, subtitle and up to three
/// "label: value" facts.
class SimpleRecordCard extends StatelessWidget {
  const SimpleRecordCard({
    super.key,
    required this.title,
    this.subtitle,
    this.status,
    this.icon = Icons.description_outlined,
    this.facts = const [],
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final String? status;
  final IconData icon;
  final List<MapEntry<String, String>> facts;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SimpleCard(
        onTap: onTap,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconTile(icon,
                    size: 40,
                    color: (status ?? '').isEmpty
                        ? null
                        : AppColors.status(status!.toUpperCase())),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w600)),
                      if ((subtitle ?? '').isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(subtitle!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodySmall),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if ((status ?? '').isNotEmpty) StatusChip(status!),
                if (trailing != null) trailing!,
              ],
            ),
            if (facts.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Divider(height: 1),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var i = 0; i < facts.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(iconForLabel(facts[i].key),
                                  size: 13,
                                  color: Accents.of(
                                      iconForLabel(facts[i].key))),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(facts[i].key,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: t.labelSmall?.copyWith(
                                        color: AppColors.textSubtle)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(facts[i].value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.bodySmall?.copyWith(
                                  color: AppColors.text,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Grey "nothing here" card.
class EmptyCard extends StatelessWidget {
  const EmptyCard(this.text, {super.key, this.icon = Icons.inbox_outlined});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Icon(icon, size: 40, color: AppColors.textSubtle),
          const SizedBox(height: 10),
          Text(text,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}

/// Counts of each status in [statuses], most common first.
List<MapEntry<String, int>> statusCounts(Iterable<String?> statuses) {
  final counts = <String, int>{};
  for (final s in statuses) {
    if (s == null || s.isEmpty) continue;
    counts[s] = (counts[s] ?? 0) + 1;
  }
  return counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
}

String statusLabel(String s) => Fmt.label(s);
