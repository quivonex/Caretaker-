import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';
import 'nav_item.dart';

class BottomBar extends StatelessWidget {
  const BottomBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<NavItem> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const Color _idle = Color(0xFF255852);

  @override
  Widget build(BuildContext context) {
    if (tabs.isEmpty) {
      return const SizedBox.shrink();
    }

    final activeIndex = selectedIndex
        .clamp(0, tabs.length - 1)
        .toInt();

    return SafeArea(
      top: false,

      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          10,
          3,
          10,
          6,
        ),

        // =========================================
        // PREMIUM GRADIENT BOTTOM ELEVATION
        // =========================================

        child: Container(
          padding: const EdgeInsets.only(
            bottom: 5,
          ),

          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(21),

            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Color(0xFF0A4F49),
                Color(0xFF347870),
                Color(0xFF0D726A),
              ],
            ),

            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(
                  alpha: 0.30,
                ),
                blurRadius: 16,
                spreadRadius: 1,
                offset: const Offset(0, 5),
              ),

              BoxShadow(
                color: AppColors.primaryDark.withValues(
                  alpha: 0.08,
                ),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),

          // =========================================
          // PREMIUM LAVENDER NAVIGATION SURFACE
          // =========================================

          child: Container(
            padding: const EdgeInsets.symmetric(
              vertical: 3,
              horizontal: 4,
            ),

            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(21),

              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white,
                  Color(0xFFDDE9E7),
                  Color(0xFFBFE2DD),
                ],
                stops: [
                  0.0,
                  0.48,
                  1.0,
                ],
              ),

              border: Border.all(
                color: Colors.white,
                width: 2,
              ),
            ),

            child: LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth =
                    constraints.maxWidth / tabs.length;

                // Reduced icon container size.
                final circleSize = (itemWidth - 8)
                    .clamp(24.0, 36.0)
                    .toDouble();

                return Row(
                  crossAxisAlignment:
                  CrossAxisAlignment.center,

                  children: [
                    for (
                    int index = 0;
                    index < tabs.length;
                    index++
                    )
                      Expanded(
                        child: _NavTile(
                          item: tabs[index],

                          selected: index == activeIndex,

                          circleSize: circleSize,

                          onTap: () => onSelected(index),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

// =====================================================
// COMPACT PREMIUM NAVIGATION TILE
// =====================================================

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.item,
    required this.selected,
    required this.circleSize,
    required this.onTap,
  });

  final NavItem item;
  final bool selected;
  final double circleSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,

      child: Tooltip(
        message: tr(item.label),

        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),

          child: InkWell(
            onTap: onTap,

            borderRadius: BorderRadius.circular(16),

            splashColor: AppColors.primary.withValues(
              alpha: 0.10,
            ),

            highlightColor: AppColors.primary.withValues(
              alpha: 0.05,
            ),

            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 2,
                vertical: 1,
              ),

              child: Column(
                mainAxisSize: MainAxisSize.min,

                children: [
                  // =====================================
                  // STATIONARY PREMIUM ICON
                  // =====================================

                  AnimatedContainer(
                    duration: const Duration(
                      milliseconds: 180,
                    ),

                    curve: Curves.easeOut,

                    width: circleSize,
                    height: circleSize,

                    decoration: BoxDecoration(
                      shape: BoxShape.circle,

                      gradient: selected
                          ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF478179),
                          AppColors.primary,
                          AppColors.primaryDark,
                        ],
                      )
                          : const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white,
                          Color(0xFFC8DDDA),
                        ],
                      ),

                      border: Border.all(
                        color: selected
                            ? const Color(0xFFB8D2CF)
                            : Colors.white,

                        width: 1.2,
                      ),

                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(
                            alpha: selected ? 0.32 : 0.07,
                          ),

                          blurRadius: selected ? 8 : 3,

                          offset: Offset(
                            0,
                            selected ? 3 : 1,
                          ),
                        ),
                      ],
                    ),

                    child: Icon(
                      selected
                          ? (item.selectedIcon ?? item.icon)
                          : item.icon,

                      color: selected
                          ? Colors.white
                          : BottomBar._idle,

                      size: circleSize * 0.64,
                    ),
                  ),

                  const SizedBox(height: 2),

                  // =====================================
                  // NAVIGATION LABEL
                  // =====================================

                  Text(
                    item.tabLabel ?? item.label,

                    maxLines: 1,

                    overflow: TextOverflow.ellipsis,

                    textAlign: TextAlign.center,

                    style: TextStyle(
                      fontSize: 10,

                      height: 1.2,

                      fontWeight: selected
                          ? FontWeight.w800
                          : FontWeight.w500,

                      color: selected
                          ? AppColors.primaryDark
                          : BottomBar._idle,
                    ),
                  ),

                  const SizedBox(height: 2),

                  // =====================================
                  // FIXED GRADIENT TAB INDICATOR
                  // =====================================

                  AnimatedContainer(
                    duration: const Duration(
                      milliseconds: 180,
                    ),

                    width: 20,
                    height: 2.5,

                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),

                      gradient: selected
                          ? const LinearGradient(
                        colors: [
                          Color(0xFF0A4F49),
                          Color(0xFF478179),
                        ],
                      )
                          : null,

                      color: selected
                          ? null
                          : Colors.transparent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}