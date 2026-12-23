// Small motion helpers shared by every role: a hover/press lift for cards
// and tiles, a fade-in when a card first appears and a set of soft accent
// colours so icons are colourful instead of all teal.
import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';

/// Soft accent colours used for icons (teal, blue, violet, orange, pink,
/// green, amber, cyan). Picked so they sit well next to the teal theme.
class Accents {
  Accents._();

  static const Color teal = Color(0xFF0B9586);
  static const Color blue = Color(0xFF2F6FDE);
  static const Color violet = Color(0xFF7A55D8);
  static const Color orange = Color(0xFFE2702A);
  static const Color pink = Color(0xFFD2457E);
  static const Color green = Color(0xFF14935A);
  static const Color amber = Color(0xFFD48A06);
  static const Color cyan = Color(0xFF0C8FB5);
  static const Color red = Color(0xFFD1453B);

  static const List<Color> all = [
    teal, blue, violet, orange, pink, green, amber, cyan,
  ];

  /// A stable colour for [icon], so the same icon always has one colour.
  static Color of(IconData icon) => all[icon.codePoint % all.length];

  /// A stable colour for any text, e.g. a field name or a label.
  static Color forText(String text) {
    var h = 0;
    for (final c in text.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return all[h % all.length];
  }

  /// Light background for a [color] tile.
  static Color soft(Color color) => color.withValues(alpha: .12);
}

/// Lifts its child a little on mouse hover and presses it in on tap.
/// Adds a soft shadow and a tinted border while hovered.
class HoverLift extends StatefulWidget {
  const HoverLift({
    super.key,
    required this.child,
    this.radius = 14,
    this.accent = AppColors.primary,
    this.enabled = true,
    this.press = true,
  });

  final Widget child;
  final double radius;
  final Color accent;
  final bool enabled;

  /// Shrink a little while pressed (for tappable cards).
  final bool press;

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool _hover = false;
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    final scale = _down && widget.press ? .98 : (_hover ? 1.01 : 1.0);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Listener(
        onPointerDown: (_) => setState(() => _down = true),
        onPointerUp: (_) => setState(() => _down = false),
        onPointerCancel: (_) => setState(() => _down = false),
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            transform: Matrix4.translationValues(0, _hover ? -2 : 0, 0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.radius),
              boxShadow: [
                BoxShadow(
                  color: widget.accent
                      .withValues(alpha: _hover || _down ? .16 : .04),
                  blurRadius: _hover ? 18 : 6,
                  offset: Offset(0, _hover ? 8 : 2),
                ),
              ],
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Fades and slides its child up once, when it is first shown.
class FadeInUp extends StatelessWidget {
  const FadeInUp({
    super.key,
    required this.child,
    this.delay = 0,
    this.offset = 10,
  });

  final Widget child;

  /// Extra delay in steps of 40 ms (e.g. the index in a row of tiles).
  final int delay;
  final double offset;

  @override
  Widget build(BuildContext context) {
    final total = 320 + delay.clamp(0, 8) * 40;
    final start = (delay.clamp(0, 8) * 40) / total;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(start, 1, curve: Curves.easeOutCubic),
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, (1 - v) * offset),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// One tile of a [StatTiles] row.
class StatTileData {
  const StatTileData(this.label, this.value, {this.icon, this.color, this.onTap});

  final String label;
  final String value;
  final IconData? icon;
  final Color? color;
  final VoidCallback? onTap;
}

/// A row of short, coloured count tiles ("12 Total", "3 Pending") with the
/// text centred, a faint tinted background, hover lift and a fade-in.
class StatTiles extends StatelessWidget {
  const StatTiles(this.items, {super.key, this.dense = true});

  final List<StatTileData> items;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: FadeInUp(
              delay: i,
              child: _tile(t, items[i], i),
            ),
          ),
        ],
      ],
    );
  }

  Widget _tile(TextTheme t, StatTileData d, int i) {
    final color = d.color ?? Accents.all[i % Accents.all.length];
    return HoverLift(
      radius: 12,
      accent: color,
      child: Material(
        color: Color.alphaBlend(color.withValues(alpha: .07), Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: color.withValues(alpha: .22)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: d.onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
                horizontal: 8, vertical: dense ? 8 : 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (d.icon != null) ...[
                      Icon(d.icon, size: 16, color: color),
                      const SizedBox(width: 5),
                    ],
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(d.value,
                            style: t.titleLarge?.copyWith(
                                color: color,
                                fontWeight: FontWeight.w700,
                                height: 1.1)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(d.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: t.bodySmall?.copyWith(
                        fontSize: 12, color: AppColors.textMuted)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A fitting icon for a field or fact label ("Amount", "Start date",
/// "Phone"...). Used for colourful icons in cards and forms.
IconData iconForLabel(String label) {
  final l = label.toLowerCase();
  bool has(List<String> words) => words.any(l.contains);
  if (has(['email', 'mail'])) return Icons.alternate_email_rounded;
  if (has(['phone', 'mobile', 'contact no'])) return Icons.phone_rounded;
  if (has(['password', 'otp'])) return Icons.lock_outline_rounded;
  if (has(['amount', 'price', 'fee', 'total', 'paid', 'due', 'pay', 'cost',
    'salary', 'rate (', 'charge', 'balance', 'earning'])) {
    return Icons.currency_rupee_rounded;
  }
  if (has(['time', 'slot', 'shift'])) return Icons.schedule_rounded;
  if (has(['date', 'day', 'from', 'until', 'till', 'created', 'updated',
    'start', 'end', 'month', 'period'])) {
    return Icons.event_rounded;
  }
  if (has(['duration', 'hours', 'hrs', 'minutes'])) return Icons.timer_outlined;
  if (has(['address', 'location', 'village', 'city', 'pincode', 'pin code',
    'state', 'district', 'taluka', 'area', 'landmark', 'gps'])) {
    return Icons.place_outlined;
  }
  if (has(['caretaker', 'nurse', 'staff', 'assigned'])) {
    return Icons.medical_services_outlined;
  }
  if (has(['patient', 'age', 'gender', 'blood'])) {
    return Icons.personal_injury_outlined;
  }
  if (has(['condition', 'medical', 'diagnos', 'health', 'disease', 'allerg',
    'medicine'])) {
    return Icons.healing_outlined;
  }
  if (has(['customer', 'name', 'user', 'family', 'relation', 'guardian',
    'member'])) {
    return Icons.person_outline_rounded;
  }
  if (has(['rating', 'score', 'star', 'feedback', 'review'])) {
    return Icons.star_outline_rounded;
  }
  if (has(['priority', 'urgent', 'severity'])) return Icons.flag_outlined;
  if (has(['status', 'state', 'stage'])) return Icons.donut_large_rounded;
  if (has(['plan', 'subscription', 'package'])) {
    return Icons.workspace_premium_outlined;
  }
  if (has(['service', 'care type', 'care'])) {
    return Icons.volunteer_activism_outlined;
  }
  if (has(['invoice', 'receipt', 'bill', 'number', 'no.', 'reference', 'id'])) {
    return Icons.tag_rounded;
  }
  if (has(['instrument', 'equipment', 'device', 'item', 'quantity', 'qty'])) {
    return Icons.medical_information_outlined;
  }
  if (has(['photo', 'image', 'file', 'document', 'attachment', 'upload'])) {
    return Icons.attach_file_rounded;
  }
  if (has(['category', 'type', 'kind'])) return Icons.category_outlined;
  if (has(['note', 'description', 'detail', 'message', 'remark', 'comment',
    'reason', 'subject', 'title', 'summary', 'instruction'])) {
    return Icons.notes_rounded;
  }
  if (has(['method', 'mode', 'upi', 'bank', 'account'])) {
    return Icons.account_balance_wallet_outlined;
  }
  if (has(['visit', 'task', 'work', 'job'])) return Icons.task_alt_rounded;
  if (has(['active', 'enabled', 'available'])) return Icons.toggle_on_outlined;
  return Icons.label_outline_rounded;
}

/// A soft glow that breathes around its child, to draw the eye to a main
/// button such as Check In.
class PulseGlow extends StatefulWidget {
  const PulseGlow({
    super.key,
    required this.child,
    this.color = AppColors.success,
    this.active = true,
    this.radius = 28,
  });

  final Widget child;
  final Color color;
  final bool active;
  final double radius;

  @override
  State<PulseGlow> createState() => _PulseGlowState();
}

class _PulseGlowState extends State<PulseGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void initState() {
    super.initState();
    if (widget.active) _c.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(PulseGlow old) {
    super.didUpdateWidget(old);
    if (widget.active && !_c.isAnimating) _c.repeat(reverse: true);
    if (!widget.active && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final v = Curves.easeInOut.transform(_c.value);
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: .18 + .22 * v),
                blurRadius: 8 + 14 * v,
                spreadRadius: 1 + 3 * v,
              ),
            ],
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
