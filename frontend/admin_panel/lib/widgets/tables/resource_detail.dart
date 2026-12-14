import 'package:flutter/material.dart';

import '../../models/base_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../app_bars/page_header.dart';
import '../cards/admin_card.dart';
import '../cards/info_card.dart';
import '../common/status_chip.dart';
import 'resource_config.dart';

/// Opens a record: a side panel on wide screens, a full page on narrow ones.
/// Returns true when an action changed the data.
Future<bool> showResourceDetail<T extends BaseModel>(
    BuildContext context, ResourceConfig<T> config, T item) async {
  final bool? changed;
  if (MediaQuery.sizeOf(context).width >= 700) {
    changed = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close',
      barrierColor: Colors.black45,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, __, ___) => Align(
        alignment: Alignment.centerRight,
        child: SizedBox(
          width: 560,
          height: double.infinity,
          child: ResourceDetailScreen<T>(
              config: config, item: item, panel: true),
        ),
      ),
      transitionBuilder: (_, animation, __, child) => SlideTransition(
        position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
            .animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOut)),
        child: child,
      ),
    );
  } else {
    changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => ResourceDetailScreen<T>(config: config, item: item),
      ),
    );
  }
  return changed ?? false;
}

/// Details of one record with the actions allowed for it.
/// Pops with true when an action changed the data.
class ResourceDetailScreen<T extends BaseModel> extends StatelessWidget {
  const ResourceDetailScreen({
    super.key,
    required this.config,
    required this.item,
    this.panel = false,
  });

  final ResourceConfig<T> config;
  final T item;
  final bool panel;

  Widget _identity(BuildContext context) {
    final status = config.statusOf?.call(item);
    final subtitle = config.subtitleOf?.call(item);
    return Row(
      children: [
        AdminIconTile(config.icon, size: 46),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(config.titleOf(item),
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text)),
              if (subtitle != null)
                Text(subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 13)),
              if (status != null) ...[
                const SizedBox(height: 8),
                StatusChip(status),
              ],
            ],
          ),
        ),
        if (panel)
          IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.pop(context),
          ),
      ],
    );
  }

  List<Widget> _details(BuildContext context) => [
        InfoCard(rows: [
          for (final field in config.fields)
            MapEntry(field.label, Fmt.text(field.value(item))),
        ]),
        if (config.extra != null) ...[
          const SizedBox(height: 16),
          config.extra!(context, item),
        ],
      ];

  Widget _actions(BuildContext context, List<ItemAction<T>> actions) => Wrap(
        alignment: WrapAlignment.end,
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final action in actions)
            OutlinedButton.icon(
              style: action.danger
                  ? OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      backgroundColor: AppColors.dangerBg,
                      side: BorderSide(
                          color: AppColors.danger.withValues(alpha: 0.3)),
                    )
                  : null,
              icon: Icon(action.icon, size: 18),
              label: Text(action.label),
              onPressed: () async {
                final changed = await action.run(context, item);
                if (changed && context.mounted) {
                  Navigator.pop(context, true);
                }
              },
            ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final actions = [
      for (final action in config.actions)
        if (action.visible?.call(item) ?? true) action,
    ];
    if (!panel) {
      return Scaffold(
        appBar: PanelAppBar(title: config.title),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(14),
            children: [
              AdminCard(child: _identity(context)),
              const SizedBox(height: 14),
              ..._details(context),
              if (actions.isNotEmpty) ...[
                const SizedBox(height: 18),
                _actions(context, actions),
              ],
            ],
          ),
        ),
      );
    }
    return Material(
      color: AppColors.background,
      elevation: 12,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(22, 18, 12, 18),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: _identity(context),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _details(context),
                ),
              ),
            ),
            if (actions.isNotEmpty)
              Container(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 16),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: _actions(context, actions),
              ),
          ],
        ),
      ),
    );
  }
}
