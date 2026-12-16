import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../api/api_exception.dart';
import '../../models/invoices/invoice_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/common/filter_pill.dart';
import '../../widgets/loaders/state_views.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_detail.dart';
import '../shared/context_ext.dart';
import '../shared/invoice_resources.dart';

class AdminInvoicesScreen extends StatefulWidget {
  const AdminInvoicesScreen({super.key});

  @override
  State<AdminInvoicesScreen> createState() => _AdminInvoicesScreenState();
}

class _AdminInvoicesScreenState extends State<AdminInvoicesScreen> {
  static const int _pageSize = 100;

  final TextEditingController _search = TextEditingController();
  late final ResourceConfig<InvoiceModel> _config;
  late Loader<InvoiceModel> _loader;
  List<InvoiceModel>? _items;
  String? _filter;
  String? _selectedStatus;
  DateTimeRange? _selectedDates;
  int? _selectedCustomerId;
  String? _error;
  int _visible = _pageSize;
  int _request = 0;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _config = invoiceConfig(context);
    _loader = _config.load;
    _initialized = true;
    _reload();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final request = ++_request;
    setState(() {
      _items = null;
      _error = null;
    });
    try {
      final items = await _loader();
      if (!mounted || request != _request) return;
      setState(() => _items = items);
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = error is ApiException
            ? error.message
            : 'Something went wrong.';
      });
    }
  }

  List<InvoiceModel> get _filtered {
    final items = _items ?? <InvoiceModel>[];
    final query = _search.text.trim().toLowerCase();
    if (query.isEmpty) return items;
    return items.where((item) {
      final text = <String>[
        '${item.id}',
        _config.titleOf(item),
        _config.subtitleOf?.call(item) ?? '',
        Fmt.label(_config.statusOf?.call(item)),
        for (final field in _config.fields) field.value(item) ?? '',
      ].join(' ').toLowerCase();
      return text.contains(query);
    }).toList();
  }

  Future<void> _open(InvoiceModel item) async {
    var changed = false;
    try {
      changed = await _config.onOpen?.call(item) ?? false;
    } catch (_) {
      // Opening the record is still possible.
    }
    if (!mounted) return;
    final acted = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) =>
            ResourceDetailScreen<InvoiceModel>(config: _config, item: item),
      ),
    );
    if (mounted && (changed || acted == true)) _reload();
  }

  Future<void> _applyFilter(ListFilter<InvoiceModel> filter) async {
    final Loader<InvoiceModel> loader;
    String? selectedStatus;
    DateTimeRange? selectedDates;
    int? selectedCustomerId;
    final invoices = context.services.invoices;
    if (filter.label == 'Status') {
      final status = await showDialog<String>(
        context: context,
        builder: (_) => _InvoiceStatusDialog(selectedStatus: _selectedStatus),
      );
      if (status == null || !mounted) return;
      loader = () => invoices.byStatus(status);
      selectedStatus = status;
    } else if (filter.label == 'Date range') {
      final dates = await showDialog<DateTimeRange>(
        context: context,
        builder: (_) => _InvoiceDateDialog(
          initialRange: _selectedDates,
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        ),
      );
      if (dates == null || !mounted) return;
      loader = () =>
          invoices.byDate(Fmt.apiDate(dates.start), Fmt.apiDate(dates.end));
      selectedDates = dates;
    } else if (filter.label == 'Customer') {
      final customerId = await showDialog<int>(
        context: context,
        builder: (_) => _InvoiceCustomerDialog(initialId: _selectedCustomerId),
      );
      if (customerId == null || !mounted) return;
      loader = () => invoices.byCustomer(customerId);
      selectedCustomerId = customerId;
    } else {
      final picked = await filter.pick(context);
      if (picked == null || !mounted) return;
      loader = picked;
    }
    _loader = loader;
    _filter = filter.label;
    _selectedStatus = selectedStatus;
    _selectedDates = selectedDates;
    _selectedCustomerId = selectedCustomerId;
    _visible = _pageSize;
    await _reload();
  }

  void _clearFilter() {
    _loader = _config.load;
    _filter = null;
    _selectedStatus = null;
    _selectedDates = null;
    _selectedCustomerId = null;
    _visible = _pageSize;
    _reload();
  }

  Future<void> _runListAction(ListAction action) async {
    final changed = await action.run(context);
    if (changed && mounted) _reload();
  }

  String? _filterValue(String label) {
    final dates = _selectedDates;
    if (label == 'Date range' && dates != null) {
      final start = _invoiceDateLabel(dates.start);
      final end = _invoiceDateLabel(dates.end);
      if (DateUtils.isSameDay(dates.start, dates.end)) return start;
      return '$start - $end';
    }
    final customerId = _selectedCustomerId;
    return label == 'Customer' && customerId != null ? 'Selected' : null;
  }

  Widget _invoiceHeader(int? count) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _InvoiceBanner(),
        const SizedBox(height: 14),
        SearchFilterBar(
          controller: _search, hintText: 'Search invoices…',
          onChanged: (_) => setState(() => _visible = _pageSize), onRefresh: _reload,
          options: [
          if (_config.filters.isNotEmpty) SearchFilterOption(label: 'All', selected: _filter == null, onTap: _clearFilter),
          for (final filter in _config.filters)
            SearchFilterOption(label: filter.label, activeLabel: switch (filter.label) { 'Date range' => _filterValue(filter.label) ?? 'Date', 'Customer' => _filterValue(filter.label) ?? 'Customer', 'Status' when _selectedStatus != null => Fmt.label(_selectedStatus), _ => filter.label }, selected: _filter == filter.label, onTap: () => _applyFilter(filter)),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FBFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFA5BCC0)),
          ),
          child: Row(
            children: [
              const _InvoiceIcon(Icons.receipt_long_outlined, size: 34),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Invoices',
                  style: TextStyle(
                    color: _invoiceInk,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (count != null)
                TonalPill(count == 1 ? '1 record' : '$count records'),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = _config.listActions.isEmpty
        ? null
        : _config.listActions.first;
    final items = _items == null ? null : _filtered;
    final error = _error;
    final panel = switch ((error, items)) {
      (final String message, _) => StateCard(
        icon: Icons.wifi_off_rounded,
        title: 'Invoices could not load',
        message: message,
        isError: true,
        onAction: _reload,
      ),
      (_, null) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: LoadingView(),
      ),
      (_, final List<InvoiceModel> invoices) when invoices.isEmpty => StateCard(
        icon: _config.icon,
        title: _search.text.trim().isEmpty
            ? _config.emptyMessage
            : 'No results for "${_search.text.trim()}".',
      ),
      _ => null,
    };
    final shown = items?.take(_visible).toList() ?? <InvoiceModel>[];
    final hasMore = items != null && items.length > shown.length;

    return Stack(
      children: [
        Positioned.fill(
          child: RefreshIndicator(
            onRefresh: _reload,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                16,
                4,
                16,
                primary == null ? 24 : 96,
              ),
              itemCount:
              1 + (panel != null ? 1 : shown.length + (hasMore ? 1 : 0)),
              itemBuilder: (context, index) {
                if (index == 0) return _invoiceHeader(items?.length);
                if (panel != null) return panel;
                if (index <= shown.length) {
                  final invoice = shown[index - 1];
                  return _InvoiceCard(
                    invoice: invoice,
                    onTap: () => _open(invoice),
                  );
                }
                return FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.tonal,
                    foregroundColor: AppColors.primary,
                  ),
                  onPressed: () => setState(() => _visible += _pageSize),
                  child: const Text('Load more'),
                );
              },
            ),
          ),
        ),
        if (primary != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: Align(
              alignment: Alignment.centerRight,
              child: _InvoiceCreateButton(
                action: primary,
                onTap: () => _runListAction(primary),
              ),
            ),
          ),
      ],
    );
  }
}

String _invoiceDateLabel(DateTime date) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${date.day} ${months[date.month - 1]}';
}

const _invoiceInk = Color(0xFF1B2E33);
const _invoiceNavy = Color(0xFF203E47);
const _invoiceTeal = Color(0xFF2B5C60);
const _invoiceGradient = LinearGradient(
  colors: [_invoiceNavy, Color(0xFF28515A), _invoiceTeal],
);

class _InvoiceBanner extends StatelessWidget {
  const _InvoiceBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: _invoiceGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF86ACAF)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x333D575D),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Invoices',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'View and manage your invoices.',
                  style: TextStyle(color: Color(0xFFEDF5F7), fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ExcludeSemantics(
            child: SizedBox(
              width: 76,
              height: 68,
              child: Stack(
                children: [
                  Positioned(
                    top: 5,
                    right: 10,
                    child: Transform.rotate(
                      angle: .13,
                      child: Container(
                        width: 47,
                        height: 54,
                        padding: const EdgeInsets.fromLTRB(9, 11, 7, 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Colors.white, Color(0xFFD3E3E5)],
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x6615292F),
                              blurRadius: 8,
                              offset: Offset(2, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final width in [27.0, 23.0, 15.0])
                              Container(
                                width: width,
                                height: 4,
                                margin: const EdgeInsets.only(bottom: 4),
                                decoration: BoxDecoration(
                                  gradient: _invoiceGradient,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 3,
                    bottom: 3,
                    child: Container(
                      width: 29,
                      height: 29,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFD3C69E), Color(0xFFB08859)],
                        ),
                        border: Border.all(color: const Color(0xFFE7E0C8)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x66172E32),
                            blurRadius: 5,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.currency_rupee_rounded,
                        color: Colors.white,
                        size: 16,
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

class _InvoiceFilterButton extends StatelessWidget {
  const _InvoiceFilterButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.iconOnly = false,
    this.value,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final bool iconOnly;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final button = FilterPill(
      label: label,
      icon: icon,
      selected: selected,
      onTap: onTap,
      margin: EdgeInsets.zero,
      iconOnly: iconOnly,
    );
    final content = value == null ? button : Column(
      mainAxisSize: MainAxisSize.min,
      children: [button, Text(value!, textAlign: TextAlign.center)],
    );
    return iconOnly ? Tooltip(message: label, child: content) : content;
  }
}

class _InvoiceIcon extends StatelessWidget {
  const _InvoiceIcon(this.icon, {required this.size});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: const Color(0xFFE1EBED),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Icon(icon, color: _invoiceNavy, size: size * .55),
  );
}

class _InvoiceCard extends StatelessWidget {
  const _InvoiceCard({required this.invoice, required this.onTap});

  final InvoiceModel invoice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = invoice.status;
    final text = Theme.of(context).textTheme;
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: const BorderSide(color: Color(0xFFDCE5E6)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 13, 13, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const _InvoiceIcon(Icons.receipt_long_outlined, size: 40),
                  const SizedBox(width: 9),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        invoice.invoiceNumber,
                        maxLines: 1,
                        softWrap: false,
                        style: text.titleMedium?.copyWith(
                          color: _invoiceInk,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (status != null && status.isNotEmpty) ...[
                const SizedBox(height: 4),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: StatusChip(status),
                ),
              ],
              const SizedBox(height: 11),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFEAF2F2), Color(0xFFF5F9FA)],
                  ),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  Fmt.money(invoice.totalAmount) ?? '-',
                  style: text.titleLarge?.copyWith(
                    color: _invoiceInk,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _InvoiceMeta(
                Icons.calendar_today_outlined,
                Fmt.date(invoice.invoiceDate) ?? '-',
              ),
              const SizedBox(height: 7),
              _InvoiceMeta(
                Icons.mail_outline_rounded,
                Fmt.text(invoice.customerEmail),
              ),
              const SizedBox(height: 5),
              const Divider(height: 1, color: Color(0xFFE5EBEC)),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: onTap,
                  style: TextButton.styleFrom(foregroundColor: _invoiceNavy),
                  child: const Wrap(
                    spacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'View details',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Icon(Icons.arrow_forward_rounded, size: 17),
                    ],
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

class _InvoiceMeta extends StatelessWidget {
  const _InvoiceMeta(this.icon, this.value);

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 17, color: _invoiceTeal),
      const SizedBox(width: 8),
      Expanded(
        child: Text(value, style: const TextStyle(color: Color(0xFF46565A))),
      ),
    ],
  );
}

class _InvoiceCreateButton extends StatelessWidget {
  const _InvoiceCreateButton({required this.action, required this.onTap});

  final ListAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(13),
    );
    return Container(
      padding: const EdgeInsets.only(bottom: 2),
      decoration: ShapeDecoration(
        color: _invoiceInk,
        shape: shape,
        shadows: const [
          BoxShadow(
            color: Color(0x445E7C82),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: _invoiceGradient,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: const Color(0x33FFFFFF),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: Colors.white54),
                      ),
                      child: Icon(action.icon, size: 15, color: Colors.white),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        action.label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InvoiceFilterDialog extends StatelessWidget {
  const _InvoiceFilterDialog({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Dialog(
      alignment: Alignment.center,
      backgroundColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      constraints: const BoxConstraints(maxWidth: 360),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(
                gradient: _invoiceGradient,
                border: Border(
                  bottom: BorderSide(color: Color(0xFFB9A47E), width: 3),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 6, 14),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0x33FFFFFF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: Colors.white),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: text.titleLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: text.bodySmall?.copyWith(
                              color: const Color(0xFFDEE8E9),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(padding: const EdgeInsets.all(14), child: child),
          ],
        ),
      ),
    );
  }
}

class _InvoiceStatusDialog extends StatelessWidget {
  const _InvoiceStatusDialog({required this.selectedStatus});

  final String? selectedStatus;

  @override
  Widget build(BuildContext context) => _InvoiceFilterDialog(
    title: 'Invoice status',
    subtitle: 'Filter invoices by status',
    icon: Icons.filter_list_rounded,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final status in Choices.invoiceStatus)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _InvoiceStatusOption(
              status: status,
              selected: status == selectedStatus,
              onTap: () => Navigator.of(context).pop(status),
            ),
          ),
        const SizedBox(height: 4),
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          style: OutlinedButton.styleFrom(
            foregroundColor: _invoiceInk,
            side: const BorderSide(color: _invoiceTeal),
            minimumSize: const Size(0, 44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text('Cancel'),
        ),
      ],
    ),
  );
}

class _InvoiceStatusOption extends StatelessWidget {
  const _InvoiceStatusOption({
    required this.status,
    required this.selected,
    required this.onTap,
  });

  final String status;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, description, background, foreground) = switch (status) {
      'DRAFT' => (
      Icons.edit_note_rounded,
      'Invoice not yet finalized',
      const Color(0xFFF4F0E7),
      const Color(0xFF574830),
      ),
      'GENERATED' => (
      Icons.check_circle_outline_rounded,
      'Successfully generated',
      const Color(0xFFEBF0F0),
      const Color(0xFF2E4C4A),
      ),
      'CANCELLED' => (
      Icons.cancel_outlined,
      'Cancelled invoices',
      const Color(0xFFF7F0F1),
      const Color(0xFF7E5559),
      ),
      _ => (
      Icons.receipt_long_outlined,
      '',
      const Color(0xFFEAF0F1),
      _invoiceInk,
      ),
    };
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(13),
      side: BorderSide(color: selected ? foreground : Colors.transparent),
    );

    return Semantics(
      selected: selected,
      child: Material(
        color: background,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          shape: shape,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 3,
          ),
          horizontalTitleGap: 10,
          leading: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: foreground, size: 20),
          ),
          title: Text(
            Fmt.label(status),
            style: TextStyle(color: foreground, fontWeight: FontWeight.w800),
          ),
          subtitle: description.isEmpty
              ? null
              : Text(
            description,
            style: const TextStyle(color: Color(0xFF5E6A6C)),
          ),
          trailing: Icon(
            selected ? Icons.check_rounded : Icons.chevron_right_rounded,
            color: foreground,
            size: 19,
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}

class _InvoiceDateDialog extends StatefulWidget {
  const _InvoiceDateDialog({
    required this.initialRange,
    required this.firstDate,
    required this.lastDate,
  });

  final DateTimeRange? initialRange;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  State<_InvoiceDateDialog> createState() => _InvoiceDateDialogState();
}

class _InvoiceDateDialogState extends State<_InvoiceDateDialog> {
  static const _purple = Color(0xFF00807A);
  static const _dark = Color(0xFF0B4F4B);
  static const _gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF009C95), _purple, _dark],
  );

  DateTime? _start;
  DateTime? _end;
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    _start = widget.initialRange?.start;
    _end = widget.initialRange?.end;
    final now = DateUtils.dateOnly(DateTime.now());
    final initial = _start ?? now;
    final bounded = initial.isBefore(widget.firstDate)
        ? widget.firstDate
        : initial.isAfter(widget.lastDate)
        ? widget.lastDate
        : initial;
    _month = DateTime(bounded.year, bounded.month);
  }

  bool _allowed(DateTime day) =>
      !day.isBefore(DateUtils.dateOnly(widget.firstDate)) &&
          !day.isAfter(DateUtils.dateOnly(widget.lastDate));

  bool _monthAllowed(DateTime month) {
    final last = DateTime(month.year, month.month + 1, 0);
    return !last.isBefore(widget.firstDate) && !month.isAfter(widget.lastDate);
  }

  void _select(DateTime day) {
    if (!_allowed(day)) return;
    setState(() {
      if (_start == null || _end != null) {
        _start = day;
        _end = null;
      } else if (day.isBefore(_start!)) {
        _end = _start;
        _start = day;
      } else {
        _end = day;
      }
    });
  }

  void _moveMonth(int offset) {
    final next = DateTime(_month.year, _month.month + offset);
    if (_monthAllowed(next)) {
      setState(() => _month = next);
    }
  }

  void _apply() {
    if (_start == null || _end == null) return;
    Navigator.of(context).pop(DateTimeRange(start: _start!, end: _end!));
  }

  Widget _dateBox(String label, DateTime? value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: const Color(0xFF7FCFCA)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: Color(0xFF31606C)),
            ),
            const SizedBox(height: 4),
            Text(
              value == null
                  ? 'Select date'
                  : MaterialLocalizations.of(context).formatShortDate(value),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _dark,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _calendar() {
    final labels = MaterialLocalizations.of(context);
    final firstWeekday = labels.firstDayOfWeekIndex;
    final offset = DateUtils.firstDayOffset(_month.year, _month.month, labels);
    final days = DateUtils.getDaysInMonth(_month.year, _month.month);
    final rows = ((offset + days) / 7).ceil();
    final today = DateUtils.dateOnly(DateTime.now());

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFB2C8CD)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed:
                _monthAllowed(DateTime(_month.year, _month.month - 1))
                    ? () => _moveMonth(-1)
                    : null,
                icon: const Icon(Icons.chevron_left_rounded),
                color: _purple,
              ),
              Expanded(
                child: Text(
                  labels.formatMonthYear(_month),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: AppColors.text,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed:
                _monthAllowed(DateTime(_month.year, _month.month + 1))
                    ? () => _moveMonth(1)
                    : null,
                icon: const Icon(Icons.chevron_right_rounded),
                color: _purple,
              ),
            ],
          ),
          Row(
            children: [
              for (int i = 0; i < 7; i++)
                Expanded(
                  child: Center(
                    child: Text(
                      labels.narrowWeekdays[(firstWeekday + i) % 7],
                      style: const TextStyle(
                        color: Color(0xFF009C95),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 5),
          for (int row = 0; row < rows; row++)
            Row(
              children: [
                for (int col = 0; col < 7; col++)
                  Expanded(
                    child: _dayCell(row * 7 + col - offset + 1, days, today),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _dayCell(int number, int days, DateTime today) {
    if (number < 1 || number > days) {
      return const SizedBox(height: 39);
    }
    final day = DateTime(_month.year, _month.month, number);
    final enabled = _allowed(day);
    final start = DateUtils.isSameDay(day, _start);
    final end = DateUtils.isSameDay(day, _end);
    final endpoint = start || end;
    final inRange =
        _start != null &&
            _end != null &&
            !day.isBefore(_start!) &&
            !day.isAfter(_end!);
    final isToday = DateUtils.isSameDay(day, today);

    return Semantics(
      button: true,
      selected: endpoint || inRange,
      enabled: enabled,
      label: MaterialLocalizations.of(context).formatFullDate(day),
      child: InkWell(
        onTap: enabled ? () => _select(day) : null,
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: 39,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (inRange && !DateUtils.isSameDay(_start, _end))
                Positioned.fill(
                  top: 4,
                  bottom: 4,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xFFC8D9DD),
                      borderRadius: BorderRadius.horizontal(
                        left: start ? const Radius.circular(20) : Radius.zero,
                        right: end ? const Radius.circular(20) : Radius.zero,
                      ),
                    ),
                  ),
                ),
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: endpoint ? _gradient : null,
                  border: isToday && !endpoint
                      ? Border.all(color: _purple)
                      : null,
                ),
                child: Text(
                  '$number',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: endpoint || inRange
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: !enabled
                        ? const Color(0xFF83A4AC)
                        : endpoint
                        ? Colors.white
                        : inRange || isToday
                        ? _dark
                        : AppColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canApply = _start != null && _end != null;
    return Dialog(
      alignment: Alignment.center,
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 390),
        child: Container(
          padding: const EdgeInsets.only(bottom: 5),
          decoration: BoxDecoration(
            gradient: _gradient,
            borderRadius: BorderRadius.circular(23),
            boxShadow: const [
              BoxShadow(
                color: Color(0x5500807A),
                blurRadius: 20,
                offset: Offset(0, 7),
              ),
            ],
          ),
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.white, Color(0xFFC4E8E5)],
              ),
              borderRadius: BorderRadius.circular(23),
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            gradient: _gradient,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.calendar_month_rounded,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Select date range',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.text,
                                ),
                              ),
                              Text(
                                'Filter invoices by date',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded),
                          color: _purple,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _dateBox('Start Date', _start),
                        const SizedBox(width: 8),
                        _dateBox('End Date', _end),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _calendar(),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _dark,
                              backgroundColor: Colors.white,
                              minimumSize: const Size(0, 44),
                              side: const BorderSide(color: Color(0xFF7FCFCA)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: canApply ? _gradient : null,
                              color: canApply ? null : const Color(0xFF2F5D69),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: FilledButton(
                              onPressed: canApply ? _apply : null,
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                disabledBackgroundColor: Colors.transparent,
                                foregroundColor: Colors.white,
                                disabledForegroundColor: const Color(
                                  0xFFD2E4F2,
                                ),
                                minimumSize: const Size(0, 44),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(11),
                                ),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Flexible(child: Text('Apply Date Range')),
                                  SizedBox(width: 5),
                                  Icon(Icons.arrow_forward_rounded, size: 17),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InvoiceCustomerDialog extends StatefulWidget {
  const _InvoiceCustomerDialog({required this.initialId});

  final int? initialId;

  @override
  State<_InvoiceCustomerDialog> createState() => _InvoiceCustomerDialogState();
}

class _InvoiceCustomerDialogState extends State<_InvoiceCustomerDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _customerId = TextEditingController(
    text: widget.initialId?.toString(),
  );

  @override
  void dispose() {
    _customerId.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() != true) return;
    Navigator.of(context).pop(int.parse(_customerId.text.trim()));
  }

  @override
  Widget build(BuildContext context) => _InvoiceFilterDialog(
    title: 'Customer',
    subtitle: 'Filter invoices by customer user ID',
    icon: Icons.person_outline_rounded,
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _customerId,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Customer user ID',
              prefixIcon: Icon(Icons.tag_rounded),
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              final id = int.tryParse(value?.trim() ?? '');
              return id == null || id <= 0
                  ? 'Enter a valid customer user ID'
                  : null;
            },
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 14),
          _InvoiceFilterActions(onApply: _submit),
        ],
      ),
    ),
  );
}

class _InvoiceFilterActions extends StatelessWidget {
  const _InvoiceFilterActions({required this.onApply});

  final VoidCallback? onApply;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          style: OutlinedButton.styleFrom(
            foregroundColor: _invoiceInk,
            side: const BorderSide(color: _invoiceTeal),
            minimumSize: const Size(0, 44),
          ),
          child: const Text('Cancel', textAlign: TextAlign.center),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: FilledButton(
          onPressed: onApply,
          style: FilledButton.styleFrom(
            backgroundColor: _invoiceTeal,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 44),
          ),
          child: const Text('Apply', textAlign: TextAlign.center),
        ),
      ),
    ],
  );
}
