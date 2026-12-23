import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../config/app_config.dart';
import '../../models/equipment/instrument_item_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/dialogs/app_form.dart';
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/simple/simple_design.dart' show SimpleCard;
import '../../widgets/text_fields/form_field_spec.dart';
import 'context_ext.dart';
import 'options.dart';

/// Instruments with prices. Customers pick Buy or Rent and order;
/// the caretaker admin keeps the price list.
class InstrumentCatalogView extends StatefulWidget {
  const InstrumentCatalogView({super.key, required this.admin, this.onOrdered});

  final bool admin;

  /// Called after a customer placed an order (e.g. to switch tab).
  final VoidCallback? onOrdered;

  @override
  State<InstrumentCatalogView> createState() => _InstrumentCatalogViewState();
}

class _InstrumentCatalogViewState extends State<InstrumentCatalogView> {
  /// Customer: SELL (buy) or RENT. Admin: null = all.
  String? _mode;
  int _version = 0;

  @override
  void initState() {
    super.initState();
    if (!widget.admin) _mode = 'SELL';
  }

  Future<void> _edit(InstrumentItemModel? item) async {
    final api = context.services.equipment;
    final ok = await showAppForm(
      context,
      title: item == null ? 'Add instrument' : 'Edit ${item.name}',
      fields: [
        FormFieldSpec('name', 'Instrument name',
            required: true, initial: item?.name),
        FormFieldSpec('mode', 'Sell or rent',
            type: FieldType.dropdown,
            required: true,
            initial: item?.mode ?? 'BOTH',
            options: instrumentModeOptions),
        FormFieldSpec('sell_price', 'Sale price (₹)',
            type: FieldType.decimal,
            initial: item?.sellPrice,
            helper: 'Needed when you sell it.'),
        FormFieldSpec('rent_basis', 'Rent charged',
            type: FieldType.dropdown,
            initial: item?.rentBasis ?? 'DAILY',
            options: rentBasisOptions),
        FormFieldSpec('rent_price', 'Rent (₹ per day / month)',
            type: FieldType.decimal,
            initial: item?.rentPrice,
            helper: 'Needed when you rent it.'),
        FormFieldSpec('deposit', 'Deposit for rent (₹)',
            type: FieldType.decimal, initial: item?.deposit),
        FormFieldSpec('stock', 'In stock',
            type: FieldType.integer, required: true, initial: item?.stock ?? 1),
        FormFieldSpec('description', 'Description',
            type: FieldType.multiline, initial: item?.description),
        FormFieldSpec('is_active', 'Show to customers',
            type: FieldType.toggle, initial: item?.isActive ?? true),
        const FormFieldSpec('image', 'Photo', type: FieldType.image),
      ],
      onSubmit: (v, image) async {
        final mode = '${v['mode']}';
        if (mode != 'RENT' && '${v['sell_price'] ?? ''}'.isEmpty) {
          throw const ApiException('Enter the sale price.');
        }
        if (mode != 'SELL' && '${v['rent_price'] ?? ''}'.isEmpty) {
          throw const ApiException('Enter the rent.');
        }
        return api.saveItem(v, id: item?.id, image: image);
      },
    );
    if (ok && mounted) setState(() => _version++);
  }

  Future<void> _delete(InstrumentItemModel item) async {
    final ok = await confirmAndRun(context,
        title: 'Remove instrument',
        message: 'Remove ${item.name} from your price list?',
        danger: true,
        action: () => context.services.equipment.deleteItem(item.id));
    if (ok && mounted) setState(() => _version++);
  }

  Future<void> _order(InstrumentItemModel item) async {
    final api = context.services.equipment;
    final lookup = context.lookup;
    final rent = _mode == 'RENT';
    final unit = item.rentBasis == 'MONTHLY' ? 'months' : 'days';
    final ok = await showAppForm(
      context,
      title: rent ? trArgs('Rent {0}', [item.name]) : trArgs('Buy {0}', [item.name]),
      submitLabel: 'Send request',
      fields: [
        const FormFieldSpec('quantity', 'Quantity',
            type: FieldType.integer, required: true, initial: 1),
        FormFieldSpec('required_from', rent ? 'Needed from' : 'Deliver on',
            type: FieldType.date, required: true),
        if (rent)
          FormFieldSpec('duration', 'For how many $unit',
              type: FieldType.integer,
              required: true,
              initial: 1,
              helper: '${Fmt.money(item.rentPrice)} per ${item.rentUnit}'
                  '${item.deposit == null ? '' : ' + deposit ${Fmt.money(item.deposit)}'}'),
        FormFieldSpec('patient', 'Patient',
            type: FieldType.dropdown,
            required: true,
            loadOptions: lookup.patients,
            helper: 'Delivered to the address saved with the patient.'),
        const FormFieldSpec('notes', 'Notes', type: FieldType.multiline),
      ],
      onSubmit: (v, _) {
        final qty = int.tryParse('${v['quantity']}') ?? 1;
        final dur = int.tryParse('${v['duration'] ?? 1}') ?? 1;
        return api.create(<String, dynamic>{
          'item': item.id,
          'equipment_name': item.name,
          'request_type': rent ? 'RENT' : 'PURCHASE',
          'quantity': qty,
          'required_from': v['required_from'],
          // Monthly rent: the server counts months as 30 days.
          'duration_days': rent
              ? (item.rentBasis == 'MONTHLY' ? dur * 30 : dur)
              : 1,
          if (rent) 'rent_basis': item.rentBasis,
          'patient': v['patient'],
          if ((v['notes']?.toString() ?? '').isNotEmpty) 'notes': v['notes'],
        });
      },
    );
    if (ok) widget.onOrdered?.call();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final api = context.services.equipment;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(children: [
            Expanded(
              child: SegmentedButton<String?>(
                segments: [
                  if (widget.admin)
                    const ButtonSegment(value: null, label: Text('All')),
                  const ButtonSegment(
                      value: 'SELL',
                      icon: Icon(Icons.shopping_bag_outlined),
                      label: Text('Buy')),
                  const ButtonSegment(
                      value: 'RENT',
                      icon: Icon(Icons.event_repeat_outlined),
                      label: Text('Rent')),
                ],
                selected: {_mode},
                onSelectionChanged: (s) => setState(() => _mode = s.first),
              ),
            ),
            if (widget.admin) ...[
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: tr('Add instrument'),
                onPressed: () => _edit(null),
                icon: const Icon(Icons.add),
              ),
            ],
          ]),
        ),
        Expanded(
          child: AsyncView<List<InstrumentItemModel>>(
            key: ValueKey('$_mode-$_version'),
            load: () => api.items(mode: _mode, mine: widget.admin),
            builder: (context, items, reload) => RefreshIndicator(
              onRefresh: reload,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  if (items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 40),
                      child: Text(
                          widget.admin
                              ? 'No instruments yet. Tap + to add your price list.'
                              : 'No instruments listed yet.',
                          textAlign: TextAlign.center,
                          style: t.bodyMedium),
                    ),
                  for (final i in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ItemCard(
                        item: i,
                        mode: _mode,
                        admin: widget.admin,
                        onOrder: () => _order(i),
                        onEdit: () => _edit(i),
                        onDelete: () => _delete(i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.item,
    required this.mode,
    required this.admin,
    required this.onOrder,
    required this.onEdit,
    required this.onDelete,
  });

  final InstrumentItemModel item;
  final String? mode;
  final bool admin;
  final VoidCallback onOrder;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final i = item;
    final showSell = i.canSell && mode != 'RENT';
    final showRent = i.canRent && mode != 'SELL';
    return SimpleCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 64,
              height: 64,
              color: AppColors.tonal,
              child: (i.image ?? '').isEmpty
                  ? const Icon(Icons.medical_services_outlined,
                      color: AppColors.primaryDark)
                  : Image.network(AppConfig.mediaUrl(i.image!),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                          Icons.medical_services_outlined,
                          color: AppColors.primaryDark)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(child: Text(i.name, style: t.titleSmall)),
                  if (admin && !i.isActive)
                    Text('Hidden', style: t.labelSmall),
                ]),
                if (i.ownerName.isNotEmpty && !admin)
                  Text(trArgs('By {0}', [i.ownerName]), style: t.bodySmall),
                if (i.description.isNotEmpty)
                  Text(i.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySmall),
                const SizedBox(height: 6),
                if (showSell)
                  Text('Buy: ${Fmt.money(i.sellPrice) ?? '-'}',
                      style: t.titleSmall
                          ?.copyWith(color: AppColors.primaryDark)),
                if (showRent)
                  Text(
                      'Rent: ${Fmt.money(i.rentPrice) ?? '-'} / ${i.rentUnit}'
                      '${i.deposit == null ? '' : '  (deposit ${Fmt.money(i.deposit)})'}',
                      style: t.titleSmall
                          ?.copyWith(color: AppColors.primaryDark)),
                Text(i.stock > 0 ? '${i.stock} in stock' : 'Out of stock',
                    style: t.bodySmall?.copyWith(
                        color: i.stock > 0
                            ? AppColors.success
                            : AppColors.danger)),
                const SizedBox(height: 8),
                if (admin)
                  Wrap(spacing: 8, children: [
                    OutlinedButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit'),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                          foregroundColor: AppColors.danger),
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Remove'),
                    ),
                  ])
                else
                  FilledButton.icon(
                    onPressed: i.stock > 0 ? onOrder : null,
                    icon: Icon(
                        mode == 'RENT'
                            ? Icons.event_repeat_outlined
                            : Icons.shopping_bag_outlined,
                        size: 18),
                    label: Text(mode == 'RENT' ? 'Rent this' : 'Buy this'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
