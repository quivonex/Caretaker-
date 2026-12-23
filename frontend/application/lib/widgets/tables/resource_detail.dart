import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../models/base_model.dart';
import '../../models/care_requests/care_request_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../app_bars/page_header.dart';
import '../common/app_scope.dart';
import '../common/status_chip.dart';
import '../simple/motion.dart';
import '../simple/simple_design.dart' show IconTile, SimpleCard;
import 'resource_config.dart';

/// Details of one record with the actions allowed for it.
/// Pops with true when an action changed the data.
class ResourceDetailScreen<T extends BaseModel> extends StatelessWidget {
  const ResourceDetailScreen({
    super.key,
    required this.config,
    required this.item,
    this.detailBuilder,
    this.preferPrimaryAction,
    this.careRequestStyle = false,
  });

  final ResourceConfig<T> config;
  final T item;
  final List<Widget> Function(BuildContext context, T item)? detailBuilder;
  final bool Function(ItemAction<T> action)? preferPrimaryAction;
  final bool careRequestStyle;

  Future<void> _run(BuildContext context, ItemAction<T> action) async {
    final changed = await action.run(context, item);
    if (changed && context.mounted) Navigator.pop(context, true);
  }

  Widget _button(BuildContext context, ItemAction<T> action, bool filled) {
    final color = action.danger ? AppColors.danger : AppColors.primary;
    final label = Text(
      action.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    return filled
        ? FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
      ),
      icon: Icon(action.icon),
      label: label,
      onPressed: () => _run(context, action),
    )
        : OutlinedButton.icon(
      style: OutlinedButton.styleFrom(foregroundColor: color),
      icon: Icon(action.icon),
      label: label,
      onPressed: () => _run(context, action),
    );
  }

  Future<void> _showMore(
      BuildContext context,
      List<ItemAction<T>> actions,
      ) async {
    if (actions.isEmpty) return;
    final regular = actions.where((action) => !action.danger).toList();
    final dangerous = actions.where((action) => action.danger).toList();
    final chosen = await showModalBottomSheet<ItemAction<T>>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheet) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    config.title.toLowerCase().contains('assignment')
                        ? 'Manage assignment'
                        : 'More actions',
                    style: const TextStyle(
                      color: Color(0xFF0A4F49),
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Container(
                      width: 44,
                      height: 3,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0D726A),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (regular.isNotEmpty)
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final twoColumns = regular.length > 1 &&
                            constraints.maxWidth >= 260 &&
                            MediaQuery.textScalerOf(context).scale(14) <= 20;
                        final width = twoColumns
                            ? (constraints.maxWidth - 10) / 2
                            : constraints.maxWidth;
                        return Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (final action in regular)
                              SizedBox(
                                width: width,
                                child: _moreActionCard(sheet, action),
                              ),
                          ],
                        );
                      },
                    ),
                  for (final action in dangerous) ...[
                    const SizedBox(height: 12),
                    _moreActionCard(sheet, action),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (chosen != null && context.mounted) await _run(context, chosen);
  }

  Widget _moreActionCard(BuildContext sheet, ItemAction<T> action) {
    final danger = action.danger;
    final foreground = danger ? AppColors.danger : const Color(0xFF0A4F49);
    final radius = BorderRadius.circular(14);
    return Material(
      color: danger ? const Color(0xFFFBF7F7) : const Color(0xFFF4F9F8),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: danger ? const Color(0xFFE4D5D5) : const Color(0xFFBFE2DD),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.pop(sheet, action),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: danger
              ? Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(action.icon, color: foreground, size: 21),
              const SizedBox(width: 8),
              Flexible(
                child: Text(action.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: foreground,
                        fontSize: 14, fontWeight: FontWeight.w700)),
              ),
            ],
          )
              : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF2BAE9F), Color(0xFF0A4F49)],
                  ),
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: const [
                    BoxShadow(color: Color(0x220A4F49),
                        blurRadius: 6, offset: Offset(0, 3)),
                  ],
                ),
                child: Icon(action.icon, color: Colors.white, size: 22),
              ),
              const SizedBox(height: 9),
              Text(
                action.label,
                textAlign: TextAlign.center,
                style: TextStyle(color: foreground, fontSize: 13,
                    fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// One or two actions are buttons; more are collected in a bottom sheet.
  Widget _actionBar(BuildContext context, List<ItemAction<T>> actions) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: Row(
            children: [
              Expanded(child: _button(context, actions.first, true)),
              if (actions.length == 2) ...[
                const SizedBox(width: 10),
                Expanded(child: _button(context, actions[1], false)),
              ],
              if (actions.length > 2) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.more_horiz),
                    label: const Text('More'),
                    onPressed: () =>
                        _showMore(context, actions.skip(1).toList()),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _careHeader(
      BuildContext context,
      List<ItemAction<T>> actions,
      ) {
    return AppBar(
      toolbarHeight: 64,
      leading: const BackButton(color: Color(0xFF245751)),
      titleSpacing: 0,
      title: const Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: Color(0xFF265B55),
              borderRadius: BorderRadius.all(Radius.circular(9)),
            ),
            child: Padding(
              padding: EdgeInsets.all(7),
              child: Icon(
                Icons.health_and_safety_outlined,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Caretaker ERP',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(0xFF245751),
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Care Request Details',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(0xFF26403D),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      backgroundColor: const Color(0xFFEFF6F5),
      surfaceTintColor: Colors.transparent,
      actions: [
        if (actions.length > 1)
          IconButton(
            tooltip: tr('More actions'),
            onPressed: () => _showMore(context, actions.skip(1).toList()),
            icon: const Icon(Icons.more_vert_rounded, color: Color(0xFF245751)),
          ),
        const SizedBox(width: 6),
      ],
    );
  }

  Widget _careActionBar(BuildContext context, ItemAction<T> action) {
    const shape = StadiumBorder(
      side: BorderSide(color: Color(0xFFB9A371), width: 2),
    );
    return ColoredBox(
      color: const Color(0xFFF4F8F7),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Align(
          alignment: Alignment.center,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Material(
              shape: shape,
              clipBehavior: Clip.antiAlias,
              child: Ink(
                decoration: ShapeDecoration(
                  shape: shape,
                  gradient: LinearGradient(
                    colors: action.danger
                        ? const [Color(0xFF875A5A), Color(0xFF664444)]
                        : const [Color(0xFF2C6B63), Color(0xFF20413D)],
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 52),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      shape: shape,
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                    ),
                    icon: Icon(action.icon),
                    label: Text(
                      action.label,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    onPressed: () => _run(context, action),
                  ),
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
    final status = config.statusOf?.call(item);
    final subtitle = config.subtitleOf?.call(item);
    final actions = [
      for (final action in config.actions)
        if (action.visible?.call(item) ?? true) action,
    ];
    final record = item;
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    final isAdmin = scope != null
        ? Roles.admins.contains(scope.session.role)
        : careRequestStyle;
    final details = isAdmin && record is CareRequestModel
        ? <Widget>[_CareRequestDetails(request: record)]
        : null;
    if (details != null) {
      final preferred = actions.indexWhere(
        preferPrimaryAction ?? (action) => !action.danger,
      );
      if (preferred > 0) {
        actions.insert(0, actions.removeAt(preferred));
      }
      return Scaffold(
        backgroundColor: const Color(0xFFF4F8F7),
        appBar: _careHeader(context, actions),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 752),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 20),
                children: details,
              ),
            ),
          ),
        ),
        bottomNavigationBar: actions.isEmpty
            ? null
            : _careActionBar(context, actions.first),
      );
    }
    return Scaffold(
      appBar: PageAppBar(config.detailTitle ?? config.title),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 18),
          children:
          detailBuilder?.call(context, item) ??
              (config.detailBuilder != null
                  ? [
                      config.detailBuilder!(context, item),
                      if (config.extra != null) ...[
                        const SizedBox(height: 10),
                        config.extra!(context, item),
                      ],
                    ]
                  : null) ??
              [
                _SimpleDetailHeader(
                  icon: config.icon,
                  title: config.titleOf(item),
                  subtitle: subtitle,
                  status: status,
                ),
                const SizedBox(height: 10),
                _SimpleDetailRows(rows: [
                  for (final field in config.fields)
                    MapEntry(field.label, Fmt.text(field.value(item))),
                ]),
                if (config.extra != null) ...[
                  const SizedBox(height: 10),
                  config.extra!(context, item),
                ],
                if (actions.length > 2) ...[
                  const SizedBox(height: 14),
                  for (var i = 0; i < actions.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _SimpleActionRow(
                        action: actions[i],
                        color: actions[i].danger
                            ? AppColors.danger
                            : Accents.all[i % Accents.all.length],
                        onTap: () => _run(context, actions[i]),
                      ),
                    ),
                ],
              ],
        ),
      ),
      bottomNavigationBar: actions.isEmpty || actions.length > 2
          ? null
          : _actionBar(context, actions),
    );
  }
}

/// Simple header of a detail page: coloured icon, title, subtitle, status.
class _SimpleDetailHeader extends StatelessWidget {
  const _SimpleDetailHeader({
    required this.icon,
    required this.title,
    this.subtitle,
    this.status,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? status;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SimpleCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          IconTile(icon,
              size: 48,
              color: status == null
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
                    style: t.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                if ((subtitle ?? '').isNotEmpty)
                  Text(subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySmall),
              ],
            ),
          ),
          if (status != null) ...[
            const SizedBox(width: 8),
            StatusChip(status!),
          ],
        ],
      ),
    );
  }
}

/// "label  value" rows with a small coloured icon for each.
class _SimpleDetailRows extends StatelessWidget {
  const _SimpleDetailRows({required this.rows});

  final List<MapEntry<String, String>> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;
    return SimpleCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconTile(iconForLabel(rows[i].key),
                      size: 28, color: Accents.all[i % Accents.all.length]),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 4,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text(rows[i].key, style: t.bodySmall),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 6,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(rows[i].value,
                          style: t.bodyMedium?.copyWith(
                              color: AppColors.text,
                              fontWeight: FontWeight.w500)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One action shown as a row (icon, label, chevron) on simple detail pages.
class _SimpleActionRow extends StatelessWidget {
  const _SimpleActionRow({
    required this.action,
    required this.color,
    required this.onTap,
  });

  final ItemAction action;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SimpleCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            IconTile(action.icon, size: 36, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Text(action.label,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: action.danger ? AppColors.danger : AppColors.text)),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.textSubtle),
          ],
        ),
      );
}


class _CareRequestDetails extends StatefulWidget {
  const _CareRequestDetails({required this.request});

  final CareRequestModel request;

  @override
  State<_CareRequestDetails> createState() => _CareRequestDetailsState();
}

class _CareRequestDetailsState extends State<_CareRequestDetails> {
  int _selected = 0;

  static const _navy = Color(0xFF26403D);
  static const _teal = Color(0xFF275E58);
  static const _muted = Color(0xFF506260);

  String _visitTime(BuildContext context, String? value) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(value?.trim() ?? '');
    if (match != null) {
      final hour = int.parse(match.group(1)!);
      final minute = int.parse(match.group(2)!);
      if (hour < 24 && minute < 60) {
        return MaterialLocalizations.of(context).formatTimeOfDay(
          TimeOfDay(hour: hour, minute: minute),
          alwaysUse24HourFormat: MediaQuery.of(context).alwaysUse24HourFormat,
        );
      }
    }
    return Fmt.text(Fmt.time(value));
  }

  Widget _tabLabel(String label, IconData icon, bool showIcon) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showIcon) ...[Icon(icon, size: 17), const SizedBox(width: 5)],
          Text(label, maxLines: 1, softWrap: false),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final request = widget.request;
    final status = request.status.trim().toUpperCase();
    final statusColor = AppColors.status(status);
    final date = Fmt.text(Fmt.date(request.preferredDate));
    final time = _visitTime(context, request.preferredTime);
    final timeline = _CareRequestActivity(
      status: request.status,
      createdAt: request.createdAt,
    );
    final notes = request.adminNotes.trim();
    final reason = request.rejectionReason.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CareDetailCard(
          background: const _CareDetailArtwork(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (status.isNotEmpty)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TonalPill(
                    Fmt.label(status),
                    icon: status == 'APPROVED'
                        ? Icons.check_circle_rounded
                        : Icons.flag_outlined,
                    background: Color.alphaBlend(
                      statusColor.withValues(alpha: .14),
                      Colors.white,
                    ),
                    foreground: Color.lerp(statusColor, Colors.black, .38)!,
                  ),
                ),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 27),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.white,
                      child: CircleAvatar(
                        radius: 27,
                        backgroundColor: Color(0xFFE2ECEB),
                        child: Icon(
                          Icons.person_rounded,
                          color: _teal,
                          size: 34,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            Fmt.text(request.patientName),
                            style: const TextStyle(
                              color: _navy,
                              fontSize: 22,
                              height: 1.12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            Fmt.text(request.serviceName),
                            style: const TextStyle(
                              color: _navy,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            Fmt.text(request.customerEmail),
                            style: const TextStyle(color: _muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 9),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _CareDetailCard(
          padding: const EdgeInsets.all(3),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final showIcons =
                  constraints.maxWidth > 360 &&
                      MediaQuery.textScalerOf(context).scale(14) < 17;
              return SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: 0,
                    label: _tabLabel(
                      'Overview',
                      Icons.assignment_outlined,
                      showIcons,
                    ),
                  ),
                  ButtonSegment(
                    value: 1,
                    label: _tabLabel(
                      'Activity',
                      Icons.monitor_heart_outlined,
                      showIcons,
                    ),
                  ),
                  ButtonSegment(
                    value: 2,
                    label: _tabLabel(
                      'Documents',
                      Icons.description_outlined,
                      showIcons,
                    ),
                  ),
                ],
                selected: {_selected},
                onSelectionChanged: (value) =>
                    setState(() => _selected = value.single),
                style: ButtonStyle(
                  minimumSize: const WidgetStatePropertyAll(Size(0, 42)),
                  padding: const WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                  ),
                  side: const WidgetStatePropertyAll(
                    BorderSide(color: Color(0xFFE2EBEA)),
                  ),
                  backgroundColor: WidgetStateProperty.resolveWith(
                        (states) => states.contains(WidgetState.selected)
                        ? const Color(0xFF22524D)
                        : Colors.white,
                  ),
                  foregroundColor: WidgetStateProperty.resolveWith(
                        (states) => states.contains(WidgetState.selected)
                        ? Colors.white
                        : _navy,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        if (_selected == 0) ...[
          _CareDetailCard(
            heading: 'Appointment Details',
            icon: Icons.calendar_month_outlined,
            child: Column(
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final dateTile = _CareDetailRow(
                      label: 'Preferred Date',
                      value: date,
                      icon: Icons.calendar_today_outlined,
                      shaded: true,
                    );
                    final timeTile = _CareDetailRow(
                      label: 'Preferred Time',
                      value: time,
                      icon: Icons.schedule_rounded,
                      gold: true,
                      shaded: true,
                    );
                    if (constraints.maxWidth < 265 ||
                        MediaQuery.textScalerOf(context).scale(14) > 18) {
                      return Column(
                        children: [
                          dateTile,
                          const SizedBox(height: 6),
                          timeTile,
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: dateTile),
                        const SizedBox(width: 8),
                        Expanded(child: timeTile),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 6),
                _CareDetailRow(
                  label: 'Address',
                  value: Fmt.text(request.addressDetails),
                  icon: Icons.location_on_outlined,
                  shaded: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 9),
          _CareDetailCard(
            heading: 'Care Information',
            icon: Icons.volunteer_activism_outlined,
            gold: true,
            child: Column(
              children: [
                _CareDetailRow(
                  label: 'Medical Condition',
                  value: Fmt.text(request.medicalCondition),
                  icon: Icons.medical_services_outlined,
                  gold: true,
                ),
                const Divider(height: 1, color: Color(0xFFE2EAE9)),
                _CareDetailRow(
                  label: 'Injury Details',
                  value: Fmt.text(request.injuryDetails),
                  icon: Icons.healing_outlined,
                  gold: true,
                ),
                const Divider(height: 1, color: Color(0xFFE2EAE9)),
                _CareDetailRow(
                  label: 'Requirements',
                  value: Fmt.text(request.additionalRequirements),
                  icon: Icons.health_and_safety_outlined,
                  gold: true,
                ),
              ],
            ),
          ),
          if ((notes.isNotEmpty && notes != '-') ||
              (reason.isNotEmpty && reason != '-')) ...[
            const SizedBox(height: 9),
            _CareDetailCard(
              heading: 'Admin Notes',
              icon: Icons.notes_rounded,
              child: Column(
                children: [
                  if (notes.isNotEmpty && notes != '-')
                    _CareDetailRow(
                      label: 'Notes',
                      value: notes,
                      icon: Icons.notes_rounded,
                    ),
                  if (reason.isNotEmpty && reason != '-')
                    _CareDetailRow(
                      label: 'Rejection reason',
                      value: reason,
                      icon: Icons.info_outline,
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 9),
          timeline,
        ] else if (_selected == 1)
          timeline
        else
          const _CareDetailCard(
            heading: 'Documents',
            icon: Icons.description_outlined,
            child: Text(
              'Documents are unavailable in this view.',
              style: TextStyle(color: _muted),
            ),
          ),
      ],
    );
  }
}

class _CareDetailCard extends StatelessWidget {
  const _CareDetailCard({
    required this.child,
    this.heading,
    this.icon,
    this.background,
    this.gold = false,
    this.padding = const EdgeInsets.all(11),
  });

  final Widget child;
  final String? heading;
  final IconData? icon;
  final Widget? background;
  final bool gold;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Colors.white, Color(0xFFEDF6F5)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2ECEB)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x19265852),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        children: [
          if (background != null) Positioned.fill(child: background!),
          Padding(
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (heading != null) ...[
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: gold
                              ? const Color(0xFFC4AB7D)
                              : const Color(0xFF265B55),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          icon,
                          size: 18,
                          color: gold ? const Color(0xFF392C1A) : Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          heading!,
                          style: const TextStyle(
                            color: Color(0xFF26403D),
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                ],
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CareDetailRow extends StatelessWidget {
  const _CareDetailRow({
    required this.label,
    required this.value,
    required this.icon,
    this.gold = false,
    this.shaded = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool gold;
  final bool shaded;

  @override
  Widget build(BuildContext context) {
    final tone = gold ? const Color(0xFFF3EEE5) : const Color(0xFFEDF4F3);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
      decoration: BoxDecoration(
        color: shaded ? tone : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: tone,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 19,
              color: gold ? const Color(0xFF705533) : const Color(0xFF275E58),
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                const labelStyle = TextStyle(
                  color: Color(0xFF506260),
                  fontSize: 12,
                );
                final valueStyle = TextStyle(
                  color: const Color(0xFF26403D),
                  fontWeight: shaded ? FontWeight.w800 : FontWeight.w600,
                );
                if (!shaded &&
                    constraints.maxWidth > 260 &&
                    MediaQuery.textScalerOf(context).scale(14) < 17) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: Text(label, style: labelStyle)),
                      const SizedBox(width: 8),
                      Expanded(flex: 2, child: Text(value, style: valueStyle)),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: labelStyle),
                    Text(value, style: valueStyle),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CareDetailArtwork extends StatelessWidget {
  const _CareDetailArtwork();

  @override
  Widget build(BuildContext context) =>
      const IgnorePointer(child: CustomPaint(painter: _CareDetailWave()));
}

class _CareDetailWave extends CustomPainter {
  const _CareDetailWave();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final edge = Path()
      ..moveTo(0, h * .89)
      ..cubicTo(w * .15, h * 1.22, w * .88, h * 1.24, w * .94, 0);
    final panel = Path.from(edge)
      ..lineTo(w, 0)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      panel,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF327971), Color(0xFF213F3C)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      edge,
      Paint()
        ..color = const Color(0xFFB9A371)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final leaves = Path()
      ..moveTo(w * .935, h * .83)
      ..quadraticBezierTo(w * .933, h * .75, w * .953, h * .69)
      ..quadraticBezierTo(w * .964, h * .78, w * .935, h * .83)
      ..moveTo(w * .936, h * .84)
      ..quadraticBezierTo(w * .958, h * .79, w * .984, h * .8)
      ..quadraticBezierTo(w * .971, h * .86, w * .936, h * .84);
    canvas.drawPath(leaves, Paint()..color = const Color(0xFFC8B385));
  }

  @override
  bool shouldRepaint(covariant _CareDetailWave oldDelegate) => false;
}

class _CareRequestActivity extends StatelessWidget {
  const _CareRequestActivity({required this.status, required this.createdAt});

  final String status;
  final String? createdAt;

  static const _steps = [
    'PENDING',
    'REVIEWING',
    'APPROVED',
    'ASSIGNED',
    'IN_PROGRESS',
    'COMPLETED',
  ];

  @override
  Widget build(BuildContext context) {
    final current = _steps.indexOf(status.trim().toUpperCase());
    const navy = Color(0xFF26403D);
    const teal = Color(0xFF275E58);
    final created = Fmt.dateTime(createdAt);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Colors.white, Color(0xFFEDF6F5)],
        ),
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
                child: Text(
                  'Request Activity',
                  style: TextStyle(
                    color: navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (current < 0)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                Fmt.label(status),
                style: TextStyle(color: AppColors.status(status)),
              ),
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
                            Expanded(
                              child: Container(
                                width: 2,
                                color: i == 0
                                    ? Colors.transparent
                                    : i <= current
                                    ? const Color(0xFF365D58)
                                    : const Color(0xFFC4CDCC),
                              ),
                            ),
                            Icon(
                              i <= current
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked,
                              color: i <= current
                                  ? const Color(0xFF365D58)
                                  : const Color(0xFF758280),
                              size: 19,
                            ),
                            Expanded(
                              child: Container(
                                width: 2,
                                color: i == _steps.length - 1
                                    ? Colors.transparent
                                    : i < current
                                    ? const Color(0xFF365D58)
                                    : const Color(0xFFC4CDCC),
                              ),
                            ),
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
                                  fontWeight: i == current
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                ),
                              ),
                              if (i == current)
                                const Text(
                                  'Current status',
                                  style: TextStyle(
                                    color: Color(0xFF2A4541),
                                    fontSize: 11,
                                  ),
                                ),
                              if (i == 0 &&
                                  created != null &&
                                  created.isNotEmpty &&
                                  created != '-')
                                Text(
                                  created,
                                  style: const TextStyle(
                                    color: Color(0xFF576A67),
                                    fontSize: 11,
                                  ),
                                ),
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
