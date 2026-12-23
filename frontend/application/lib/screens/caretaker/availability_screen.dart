import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../models/availability/availability_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/cards/availability_card.dart';
import '../../widgets/cards/premium_card.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/availability_resources.dart';
import '../shared/context_ext.dart';

class CaretakerAvailabilityScreen extends StatefulWidget {
  const CaretakerAvailabilityScreen({super.key});

  @override
  State<CaretakerAvailabilityScreen> createState() => _CaretakerAvailabilityScreenState();
}

class _CaretakerAvailabilityScreenState extends State<CaretakerAvailabilityScreen> {
  Future<void> Function()? _reload;
  bool _changing = false;
  bool _refreshing = false;

  Future<void> _change(Future<bool> Function() action) async {
    if (_changing) return;
    setState(() => _changing = true);
    try {
      final changed = await action();
      if (changed && mounted) await _reload?.call();
    } finally {
      if (mounted) setState(() => _changing = false);
    }
  }

  Future<void> _refresh(Future<void> Function() reload) async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await reload();
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!context.isCaretaker) {
      return ResourcePage<AvailabilityModel>(config: availabilityConfig(context));
    }
    final config = availabilityConfig(context, showAddAction: false);
    return AvailabilityBackdrop(
      child: Column(
        children: [
          Expanded(
            child: ResourcePage<AvailabilityModel>(
              config: config,
              headerBuilder: (headerContext, search, onSearch, reload, _, visible, _) {
                _reload = reload;
                return _header(headerContext, search, onSearch, reload, visible);
              },
              recordBuilder: (_, slot, _) => _AvailabilityRecord(
                slot: slot,
                onTap: () => _openSlot(slot, config),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 13),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: AvailabilityButton(
                label: 'Add Slot',
                icon: Icons.add_rounded,
                onPressed: _changing ? null : () => _change(() => availabilityForm(context)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openSlot(AvailabilityModel slot, ResourceConfig<AvailabilityModel> config) {
    _change(() => openCaretakerAvailabilityDetails(context, slot, config));
  }

  Widget _header(
      BuildContext context,
      TextEditingController search,
      VoidCallback onSearch,
      Future<void> Function() reload,
      int? visible,
      ) {
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AvailabilityBanner(
          title: 'My Availability',
          subtitle: 'View and manage your working hours.',
        ),
        const SizedBox(height: 11),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: search,
                onChanged: (_) => onSearch(),
                decoration: InputDecoration(
                  hintText: tr('Search availability…'),
                  prefixIcon: Icon(Icons.search_rounded, size: 21),
                  isDense: true,
                  filled: true,
                  fillColor: AppColors.surface,
                ),
              ),
            ),
            const SizedBox(width: 8),
            DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFBBA9D0), width: 1.2),
                boxShadow: const [
                  BoxShadow(color: Color(0xFFBFE2DD), offset: Offset(0, 3)),
                  BoxShadow(
                    color: Color(0x182BAE9F),
                    blurRadius: 5,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: SizedBox.square(
                  dimension: 44,
                  child: IconButton(
                    tooltip: tr(_refreshing
                        ? 'Refreshing availability'
                        : 'Refresh availability'),
                    color: AppColors.primaryDark,
                    iconSize: 21,
                    style: IconButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: const CircleBorder(),
                    ),
                    onPressed: _refreshing ? null : () => _refresh(reload),
                    icon: _refreshing
                        ? const SizedBox.square(
                      dimension: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primaryDark,
                      ),
                    )
                        : const Icon(Icons.refresh_rounded),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 13),
        Row(
          children: [
            const Icon(Icons.calendar_today_outlined, color: AppColors.primaryDark, size: 18),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                'My Time Slots',
                style: theme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            if (visible != null)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.tonal,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  child: Text(
                    '$visible ${visible == 1 ? 'record' : 'records'}',
                    style: theme.labelSmall?.copyWith(color: AppColors.primaryDark),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _AvailabilityRecord extends StatelessWidget {
  const _AvailabilityRecord({required this.slot, required this.onTap});

  final AvailabilityModel slot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final day = Fmt.label(slot.day);
    final shortDay = day.length > 3 ? day.substring(0, 3).toUpperCase() : day.toUpperCase();
    final theme = Theme.of(context).textTheme;
    final accent = slot.isAvailable ? AppColors.success : AppColors.danger;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Stack(
        children: [
          PremiumCard(
            radius: 15,
            padding: const EdgeInsetsDirectional.fromSTEB(11, 10, 9, 10),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white,
                slot.isAvailable ? const Color(0xFFF9FCFA) : const Color(0xFFFCF9FB),
              ],
            ),
            onTap: onTap,
            child: Row(
              children: [
                ExcludeSemantics(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFF4F0F8), Color(0xFFE0D6E8)],
                      ),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.calendar_month_outlined, size: 19, color: AppColors.primaryDark),
                          const SizedBox(height: 2),
                          Text(
                            shortDay,
                            style: theme.labelSmall?.copyWith(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 7,
                        runSpacing: 4,
                        children: [
                          Text(slot.dayLabel, style: theme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                          AvailabilityStatus(available: slot.isAvailable),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(Icons.schedule_rounded, color: AppColors.primaryDark, size: 14),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              availabilityTimeRange(slot.startTime, slot.endTime),
                              style: theme.bodySmall?.copyWith(
                                color: AppColors.text,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, color: slot.isAvailable ? AppColors.primaryDark : accent, size: 19),
              ],
            ),
          ),
          PositionedDirectional(
            start: 0,
            top: 10,
            bottom: 10,
            width: 3,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
