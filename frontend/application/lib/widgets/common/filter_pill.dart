import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';

/// Common premium blue and white filter button.
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.iconOnly = false,
    this.margin = const EdgeInsets.only(right: 8),
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool iconOnly;
  final EdgeInsetsGeometry margin;

  static const _dark = Color(0xFF0A4F49);
  static const _border = Color(0xFF2BAE9F);

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? Colors.white : _dark;
    final displayIcon = icon ?? (selected ? Icons.check_rounded : null);

    return Padding(
      padding: margin,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          constraints: BoxConstraints(
            minHeight: 38,
            minWidth: iconOnly ? 38 : 0,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: selected
                  ? const [Color(0xFF2BAE9F), Color(0xFF2B6861), Color(0xFF20403C)]
                  : const [Colors.white, Color(0xFFEFF4F3), Color(0xFFBFE2DD)],
            ),
            border: Border.all(color: _border, width: 2),
            boxShadow: [
              BoxShadow(
                color: _dark.withValues(alpha: selected ? 0.28 : 0.12),
                blurRadius: selected ? 9 : 5,
                offset: const Offset(0, 3),
              ),
              const BoxShadow(
                color: Colors.white70,
                blurRadius: 5,
                offset: Offset(0, -2),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: Colors.white, width: 1.2),
                    ),
                  ),
                ),
              ),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (displayIcon != null)
                            Icon(displayIcon, size: 17, color: foreground),
                          if (!iconOnly) ...[
                            if (displayIcon != null) const SizedBox(width: 6),
                            Text(
                              label,
                              maxLines: 1,
                              style: TextStyle(
                                color: foreground,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


/// One menu entry. The screen retains ownership of filtering and its dialogs.
class SearchFilterOption {
  const SearchFilterOption({required this.label, required this.onTap,
    this.selected = false, this.icon, this.activeLabel, this.onClear});
  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final IconData? icon;
  final String? activeLabel;
  final VoidCallback? onClear;
}

/// Design H: white search surface, leading corporate filter and refresh.
/// Change this widget to restyle every connected screen.
class SearchFilterBar extends StatelessWidget {
  const SearchFilterBar({super.key, this.controller, this.onChanged,
    required this.onRefresh, this.hintText = 'Search...',
    this.options = const [], this.refreshTooltip = 'Refresh', this.activeLabel});
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onRefresh;
  final String hintText;
  final String refreshTooltip;
  final List<SearchFilterOption> options;
  final String? activeLabel;

  static const _navy = Color(0xFF0A4F49);
  static const _blue = Color(0xFF0D726A);
  static const _edge = Color(0xFFA6C1BD);
  static const _muted = Color(0xFF788B88);

  static IconData _iconFor(String label) {
    final l = label.toLowerCase();
    if (l == 'all') return Icons.layers_outlined;
    if (l.contains('date') || l.contains('month') || l.contains('day') || l.contains('period') || l.contains('between')) return Icons.calendar_today_outlined;
    if (l.contains('status')) return Icons.checklist_rounded;
    if (l.contains('caretaker') || l.contains('customer') || l.contains('my reports')) return Icons.person_outline_rounded;
    if (l.contains('location')) return Icons.location_on_outlined;
    if (l.contains('type')) return Icons.category_outlined;
    if (l.contains('priority')) return Icons.flag_outlined;
    return Icons.tune_rounded;
  }

  Widget _blueIcon(IconData icon, {bool refresh = false}) => Container(
    width: 38, height: 38,
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFF2BAE9F), _navy]),
      borderRadius: BorderRadius.circular(9),
      border: Border.all(color: const Color(0xFF2BAE9F)),
    ),
    child: Container(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(6),
        border: refresh ? Border.all(color: Colors.white) : null),
      child: Icon(icon, color: Colors.white, size: 20),
    ),
  );

  @override
  Widget build(BuildContext context) {
    SearchFilterOption? chosen;
    for (final option in options) {
      if (option.selected) { chosen = option; break; }
    }
    final label = activeLabel ?? chosen?.activeLabel ?? chosen?.label ?? 'All';
    final selectedOptions = options.where((option) =>
        option.selected && option.label.trim().toLowerCase() != 'all').toList();
    VoidCallback? clearAll;
    for (final option in options) {
      if (option.label.trim().toLowerCase() == 'all') {
        clearAll = option.onTap;
        break;
      }
    }
    final searchBar = Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _edge),
        boxShadow: const [BoxShadow(color: Color(0x220A4F49), blurRadius: 8, offset: Offset(0, 3))],
      ),
      child: Row(children: [
        if (options.isNotEmpty) ...[
          PopupMenuButton<int>(
            tooltip: 'Filter by: $label',
            position: PopupMenuPosition.under,
            constraints: const BoxConstraints(minWidth: 220, maxWidth: 260),
            offset: const Offset(0, 7),
            color: Colors.white,
            elevation: 8,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: _edge)),
            onSelected: (i) => options[i].onTap?.call(),
            itemBuilder: (_) => [
              const PopupMenuItem<int>(enabled: false, height: 38,
                child: Row(children: [Icon(Icons.filter_list_rounded, color: _blue, size: 18), SizedBox(width: 8), Text('Filter by', style: TextStyle(color: _navy, fontWeight: FontWeight.w700))])),
              for (var i = 0; i < options.length; i++)
                PopupMenuItem<int>(value: i, enabled: options[i].onTap != null, padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
                    decoration: BoxDecoration(color: options[i].selected ? const Color(0xFFEBF3F2) : Colors.white, borderRadius: BorderRadius.circular(8)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(options[i].icon ?? _iconFor(options[i].label), color: _blue, size: 18),
                      const SizedBox(width: 9),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                        Text(options[i].label, style: const TextStyle(color: _navy, fontSize: 13, fontWeight: FontWeight.w600)),
                        if (options[i].selected && options[i].activeLabel != null && options[i].activeLabel != options[i].label)
                          Text(options[i].activeLabel!, style: const TextStyle(color: _muted, fontSize: 11)),
                      ])),
                      const SizedBox(width: 8),
                      Icon(options[i].selected ? Icons.check_rounded : Icons.chevron_right_rounded, color: _blue, size: 17),
                    ]))),
            ],
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              _blueIcon(Icons.filter_alt_outlined),
              const SizedBox(width: 5),
              const Icon(Icons.keyboard_arrow_down_rounded, color: _navy, size: 17),
            ]),
          ),
          Container(width: 1, height: 28, margin: const EdgeInsets.symmetric(horizontal: 6), color: const Color(0xFFD3DEDD)),
        ],
        if (controller != null) ...[
          const Icon(Icons.search_rounded, color: _muted, size: 19),
          const SizedBox(width: 6),
          Expanded(child: TextField(controller: controller, onChanged: onChanged,
            textInputAction: TextInputAction.search,
            style: const TextStyle(color: _navy, fontSize: 13),
            decoration: InputDecoration(hintText: hintText, hintStyle: const TextStyle(color: _muted, fontSize: 12),
              isDense: true, filled: false, border: InputBorder.none, enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none, contentPadding: const EdgeInsets.symmetric(vertical: 12)))),
        ] else const Spacer(),
        const SizedBox(width: 4),
        Tooltip(message: refreshTooltip, child: Semantics(button: true, enabled: onRefresh != null,
          child: Material(color: Colors.transparent,
            child: InkWell(onTap: onRefresh, borderRadius: BorderRadius.circular(9),
              child: Opacity(opacity: onRefresh == null ? 0.45 : 1, child: _blueIcon(Icons.refresh_rounded, refresh: true)))))),
      ]),
    );
    if (selectedOptions.isEmpty) return searchBar;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        searchBar,
        for (final option in selectedOptions) ...[
          const SizedBox(height: 6),
          _activeFilterRow(
            option,
            // Unread is an independent toggle. Other single-filter screens
            // already expose their original reset through the All option.
            option.onClear ?? clearAll,
          ),
        ],
      ],
    );
  }

  Widget _activeFilterRow(SearchFilterOption option, VoidCallback? onClear) {
    final value = option.activeLabel ?? option.label;
    final heading = value == option.label ? 'Active filter' : 'Active ${option.label.toLowerCase()}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xFFC8D6D4)),
      ),
      child: Row(children: [
        Container(width: 3, height: 24, decoration: BoxDecoration(
          color: _blue, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 9),
        Icon(option.icon ?? _iconFor(option.label), color: _blue, size: 17),
        const SizedBox(width: 8),
        Expanded(child: Text.rich(TextSpan(
          style: const TextStyle(fontSize: 12, letterSpacing: 0, color: _muted),
          children: [
            TextSpan(text: '$heading: '),
            TextSpan(text: value, style: const TextStyle(
              color: _navy, fontWeight: FontWeight.w600)),
          ],
        ), softWrap: true)),
        if (onClear != null)
          IconButton(
            tooltip: 'Clear ${option.label.toLowerCase()} filter',
            onPressed: onClear,
            icon: const Icon(Icons.close_rounded, color: _blue, size: 17),
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            padding: EdgeInsets.zero,
          ),
      ]),
    );
  }
}

/// Row of text tabs with a teal underline under the selected one
/// (All / Pending / Approved ...).
class UnderlineTabs extends StatelessWidget {
  const UnderlineTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  final List<String> labels;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final label in labels)
              InkWell(
                onTap: () => onSelected(label),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: label == selected
                            ? AppColors.primary
                            : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                  ),
                  child: Text(label,
                      style: t.labelLarge?.copyWith(
                          color: label == selected
                              ? AppColors.primaryDeep
                              : AppColors.textMuted,
                          fontWeight: label == selected
                              ? FontWeight.w700
                              : FontWeight.w500)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
