import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import 'nav_item.dart';

/// Floating navigation matching the supplied SVG reference.
class BottomBar extends StatelessWidget {
  const BottomBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
    this.profileStyle = false,
  });

  final List<NavItem> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool profileStyle;

  @override
  Widget build(BuildContext context) {
    if (tabs.isEmpty) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(5, 0, 5, 8),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white, Color(0xFFF4F1F8)],
            ),
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: const Color(0xFFBAA9D0), width: 1.2),
            boxShadow: const [
              BoxShadow(color: Color(0xFF2BAE9F), offset: Offset(0, 3)),
              BoxShadow(
                color: Color(0x332BAE9F),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(21),
            child: Stack(
              children: [
                const Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(painter: _FooterWaves()),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      for (final (index, tab) in tabs.indexed)
                        Expanded(
                          child: _Destination(
                            key: ValueKey(tab.path),
                            tab: tab,
                            selected: index == selectedIndex,
                            onTap: () => onSelected(index),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Destination extends StatelessWidget {
  const _Destination({
    super.key,
    required this.tab,
    required this.selected,
    required this.onTap,
  });
  final NavItem tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : const Color(0xFF2F2A3B);
    final label = tab.tabLabel ?? tab.label;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          splashColor: const Color(0x222BAE9F),
          highlightColor: const Color(0x112BAE9F),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 68),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 58),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: selected
                      ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFB295CA),
                      Color(0xFF2BAE9F),
                      Color(0xFF0D726A),
                    ],
                  )
                      : null,
                  border: Border.all(
                    color: selected ? Colors.white : Colors.transparent,
                    width: 1.5,
                  ),
                  boxShadow: selected
                      ? const [
                    BoxShadow(
                      color: Color(0x662BAE9F),
                      blurRadius: 7,
                      offset: Offset(0, 2),
                    ),
                  ]
                      : const [],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12.5),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (selected)
                        const Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(painter: _SquareWaves()),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 5,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              tab.path == '/profile'
                                  ? Icons.person_outline_rounded
                                  : (selected
                                  ? tab.selectedIcon ?? tab.icon
                                  : tab.icon),
                              size: 21,
                              color: color,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              label,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: color,
                                fontSize: 11,
                                height: 1.15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FooterWaves extends CustomPainter {
  const _FooterWaves();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()..color = const Color(0x142BAE9F);
    canvas.drawPath(Path()..moveTo(0, 0)..lineTo(w * .257, 0)..quadraticBezierTo(w * .114, h * .087, 0, h * .507)..close(), paint);
    canvas.drawPath(Path()..moveTo(w, h)..lineTo(w * .729, h)..quadraticBezierTo(w * .943, h * .84, w, h * .348)..close(), paint);
  }
  @override
  bool shouldRepaint(covariant _FooterWaves oldDelegate) => false;
}

class _SquareWaves extends CustomPainter {
  const _SquareWaves();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawPath(Path()..moveTo(0, 0)..lineTo(w * .93, 0)..quadraticBezierTo(w * .345, h * .069, 0, h * .603)..close(), Paint()..color = const Color(0x26FFFFFF));
    canvas.drawPath(Path()..moveTo(0, h * .828)..quadraticBezierTo(w * .431, h * 1.12, w, h * .621)..lineTo(w, h)..lineTo(0, h)..close(), Paint()..color = const Color(0x33FFFFFF));
  }
  @override
  bool shouldRepaint(covariant _SquareWaves oldDelegate) => false;
}
