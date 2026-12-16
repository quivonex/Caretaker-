import 'package:flutter/material.dart';

import '../../api/upload_file.dart';
import '../../models/request/subscription_requests.dart';
import '../../utils/json.dart';
import '../../utils/upload_picker.dart';
import '../../widgets/app_bars/page_header.dart';
import '../../widgets/dialogs/app_form.dart' show FormSubmit;
import '../../widgets/dialogs/dialogs.dart';
import '../../widgets/text_fields/form_field_spec.dart';
import '../shared/options.dart';

import '../../api/api_exception.dart';
import '../../models/subscriptions/subscription_models.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../utils/constants.dart';
import '../../widgets/loaders/state_views.dart';
import '../../widgets/tables/resource_config.dart';
import '../shared/subscription_resources.dart';
import '../shared/context_ext.dart';
import '../../widgets/tables/resource_detail.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/common/filter_pill.dart';

const _purple = Color(0xFF00807A);
const _dark = Color(0xFF0B4F4B);
const _lavender = Color(0xFFC4E8E5);
const _gradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF009C95), _purple, _dark],
);

/// Admin-only subscription tabs; the existing Plans resource configuration is retained.
class AdminSubscriptionsScreen extends StatelessWidget {
  const AdminSubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Column(
        children: [
          const Padding(
              padding: EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: _ConnectedTabs()
          ),
          Expanded(
              child: TabBarView(
                  children: [
                    const SubscriptionList(),
                    _AdminPlanList(config: planConfig(context)),
                  ]
              )
          ),
        ]
    ),
  );
}

class _ConnectedTabs extends StatelessWidget {
  const _ConnectedTabs();

  @override
  Widget build(BuildContext context) {
    final controller = DefaultTabController.of(context);
    return AnimatedBuilder(
      animation: controller.animation!,
      builder: (context, _) => Container(
        padding: const EdgeInsets.fromLTRB(2, 2, 2, 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: _dark,
          boxShadow: const [
            BoxShadow(
                color: Color(0x400B4F4B),
                blurRadius: 9,
                offset: Offset(0, 4)
            ),
          ],
        ),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            gradient: const LinearGradient(colors: [Colors.white, Color(0xFFB8CDD2)]),
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _TabAccentPainter(controller.animation!.value)),
              ),
              Row(
                children: [
                  for (var i = 0; i < 2; i++)
                    Expanded(
                      child: Semantics(
                        selected: controller.index == i,
                        button: true,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => controller.animateTo(i),
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(i == 0 ? 8 : 16, 12, i == 0 ? 16 : 8, 12),
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                          i == 0 ? Icons.credit_card_rounded : Icons.layers_outlined,
                                          size: 20,
                                          color: controller.index == i ? Colors.white : _dark
                                      ),
                                      const SizedBox(width: 7),
                                      Text(
                                          i == 0 ? 'Subscriptions' : 'Plans',
                                          maxLines: 1,
                                          style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: controller.index == i ? Colors.white : _dark
                                          )
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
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
    );
  }
}

class _TabAccentPainter extends CustomPainter {
  const _TabAccentPainter(this.value);
  final double value;
  @override
  void paint(Canvas canvas, Size size) {
    final w=size.width,
        h=size.height;
    final middle=w/2;
    final slant=12.0;
    final path=Path();
    if(value<.5){
      path.moveTo(0,0);path.lineTo(middle+slant,0);path.lineTo(middle-slant,h);path.lineTo(0,h);
    }else{
      path.moveTo(middle+slant,0);path.lineTo(w,0);path.lineTo(w,h);path.lineTo(middle-slant,h);
    }
    path.close();
    canvas.drawPath(
        path,
        Paint()..shader=_gradient.createShader(Offset.zero & size)
    );
    canvas.drawLine(
        Offset(middle+slant,0),
        Offset(middle-slant,h),
        Paint()..color=Colors.white..strokeWidth=2
    );
  }
  @override
  bool shouldRepaint(covariant _TabAccentPainter oldDelegate)=>oldDelegate.value!=value;
}

class SubscriptionList extends StatefulWidget {
  const SubscriptionList({super.key});

  @override
  State<SubscriptionList> createState() =>
      _SubscriptionListState();
}

class _SubscriptionListState extends State<SubscriptionList> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  static const int _pageSize = 100;

  late final ResourceConfig<SubscriptionModel> _config;
  final TextEditingController _search = TextEditingController();

  late Loader<SubscriptionModel> _loader;
  String? _filter;

  String? _selectedStatus;
  int? _total;
  List<SubscriptionModel>? _items;
  String? _error;
  int _visible = _pageSize;
  int _request = 0;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _config = subscriptionConfig(context);
      _loader = _config.load;
      _reload();
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final request = ++_request;
    setState(
            () {
          _items = null;
          _error = null;
          _total = null;
        }
    );

    try {
      final items = await _loader();
      if (!mounted || request != _request) return;
      setState(
              () {
            _items = items;
            _total = items.length;
          }
      );
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(
              () {
            _error = error is ApiException
                ? error.message
                : 'Something went wrong.';
          }
      );
    }
  }

  List<SubscriptionModel>? get _filtered {
    final items = _items;
    if (items == null) return null;

    final query = _search.text.trim().toLowerCase();
    if (query.isEmpty) return items;

    return items.where(
            (item) {
          final text = <String>[
            '${item.id}',
            _config.titleOf(item),
            _config.subtitleOf?.call(item) ?? '',
            Fmt.label(_config.statusOf?.call(item)),
            for (final field in _config.fields) field.value(item) ?? '',
          ].join(' ').toLowerCase();
          return text.contains(query);
        }
    ).toList();
  }

  Future<void> _open(SubscriptionModel item) async {
    var changed = false;
    try {
      changed = await _config.onOpen?.call(item) ?? false;
    } catch (_) {
      // The detail screen can still be opened.
    }
    if (!mounted) return;

    final acted = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ResourceDetailScreen<SubscriptionModel>(config: _config, item: item),
      ),
    );

    if (mounted && (changed || acted == true)) {
      await _reload();
    }
  }

  Future<void> _applyFilter(ListFilter<SubscriptionModel> filter) async {
    final api = context.services.subscriptions;
    final status = await showDialog<String>(
      context: context,
      builder: (_) => _SubscriptionStatusDialog(selected: _selectedStatus),
    );
    if (status == null || !mounted) return;
    setState(
            () {
          _loader = () => api.byStatus(status);
          _selectedStatus = status;
          _filter = filter.label;
          _visible = _pageSize;
        }
    );
    await _reload();
  }

  void _clearFilter() {
    setState(
            () {
          _loader = _config.load;
          _filter = null;

          _selectedStatus = null;
          _visible = _pageSize;
        }
    );
    _reload();
  }

  String _filterLabel(BuildContext context, String label) {
    if (label == 'Status' && _selectedStatus != null) {
      return Fmt.label(_selectedStatus);
    }
    return label;
  }

  Widget _header(int? count) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SubscriptionHero(total: _total),
        const SizedBox(height: 12),
        SearchFilterBar(
          controller: _search, hintText: 'Search subscriptions…',
          onChanged: (_) => setState(() => _visible = _pageSize), onRefresh: _reload,
          options: [
          if (_config.filters.isNotEmpty) SearchFilterOption(label: 'All', selected: _filter == null, onTap: _clearFilter),
          for (final filter in _config.filters)
            SearchFilterOption(label: filter.label, activeLabel: _filterLabel(context, filter.label), selected: _filter == filter.label, onTap: () => _applyFilter(filter)),
          ],
        ),
        const SizedBox(height: 12),
        _SubscriptionSection(
          title: _search.text.trim().isEmpty
              ? 'Customer Subscriptions'
              : 'Matching Subscriptions',
          count: count,
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final all = _filtered;
    final shown = all?.take(_visible).toList() ?? <SubscriptionModel>[];
    final more = all != null && all.length > shown.length;
    final Widget? state;

    if (_error != null) {
      state = StateCard(
        icon: Icons.wifi_off_rounded,
        title: '${_config.title} could not load',
        message: _error,
        onAction: _reload,
        isError: true,
      );
    } else if (all == null) {
      state = const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: LoadingView(),
      );
    } else if (all.isEmpty) {
      final searching = _search.text.trim().isNotEmpty;
      state = _SubscriptionEmpty(
        title: searching ? 'No matching subscriptions.' : _config.emptyMessage,
        message: searching
            ? 'Try changing your search text.'
            : 'Subscription records will appear here.',
        onRefresh: _reload,
      );
    } else {
      state = null;
    }

    return RefreshIndicator(
      color: _purple,
      onRefresh: _reload,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: 1 + (state != null ? 1 : shown.length + (more ? 1 : 0)),
        itemBuilder: (context, index) {
          if (index == 0) return _header(all?.length);
          if (state != null) return state;
          if (index <= shown.length) {
            final item = shown[index - 1];
            return Padding(
              padding: const EdgeInsets.only(bottom: 13),
              child: _SubscriptionRecord(
                item: item,
                onTap: () => _open(item),
              ),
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
    );
  }
}

class _SubscriptionSection extends StatelessWidget {
  const _SubscriptionSection({required this.title, required this.count});

  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFF99B5BC)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: Container(
              width: 5,
              decoration: const BoxDecoration(
                gradient: _gradient,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 8, 8, 8),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: _lavender,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.card_membership_outlined,
                    color: _purple,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFFDDF3F1),
                          Color(0xFFB7CBD0),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white),
                    ),
                    child: Text(
                      count == 1 ? '1 record' : '$count records',
                      style: const TextStyle(
                        color: _dark,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GradientIconButton extends StatelessWidget {
  const _GradientIconButton(
      {
        required this.icon,
        required this.tooltip,
        required this.onTap
      }
      );

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
          gradient: _gradient,
          borderRadius: BorderRadius.circular(11)
      ),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon, color: Colors.white, size: 21),
      ),
    );
  }
}

class _SubscriptionFilter extends StatelessWidget {
  const _SubscriptionFilter(
      {
        required this.label,
        required this.icon,
        required this.selected,
        required this.onTap,
      }
      );

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final button = FilterPill(
      label: label,
      icon: icon,
      selected: selected,
      onTap: onTap,
      margin: EdgeInsets.zero,
    );
    return button;
  }
}

class _SubscriptionHero extends StatelessWidget {
  const _SubscriptionHero({required this.total});
  final int? total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(2, 2, 2, 6),
      decoration: BoxDecoration(
        gradient: _gradient,
        borderRadius: BorderRadius.circular(21),
        boxShadow: const [
          BoxShadow(
              color: Color(0x500B4F4B),
              blurRadius: 13,
              offset: Offset(0, 6)
          )
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Colors.white, Color(0xFFC0D2D6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: Row(
          children: [
            const SizedBox(
                width: 92,
                height: 116,
                child: _SubscriptionTimelineArt()
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                      'SUBSCRIPTION HUB',
                      style: TextStyle(
                          color: _purple,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1
                      )
                  ),
                  const SizedBox(height: 7),
                  const FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                          'Subscriptions',
                          style: TextStyle(
                              color: _dark,
                              fontSize: 25,
                              fontWeight: FontWeight.w800
                          )
                      )
                  ),
                  const SizedBox(height: 5),
                  const Text(
                      'Manage customer plans',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12)
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: const Color(0xFF93B1B8))
                    ),
                    child: Row(
                        children: [
                          const Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                  'Total Subscriptions',
                                  maxLines: 1,
                                  softWrap: false,
                                  style: TextStyle(
                                      color: _dark,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600
                                  )
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 72),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                  total?.toString() ?? '—',
                                  maxLines: 1,
                                  style: const TextStyle(
                                      color: _dark,
                                      fontSize: 25,
                                      fontWeight: FontWeight.w800
                                  )
                              ),
                            ),
                          ),
                        ]
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Decorative wallet illustration; no external image asset is required.
class _SubscriptionTimelineArt extends StatelessWidget {
  const _SubscriptionTimelineArt();

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _WalletPainter());
}

class _WalletPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 120);
    final paint = Paint();
    RRect rounded(double x, double y, double w, double h, double r) => RRect.fromRectAndRadius(Rect.fromLTWH(x,y,w,h), Radius.circular(r));
    canvas.drawRRect(
        rounded(9, 40, 82, 71, 13),
        paint..color = const Color(0xFF9DB8BF)
    );
    canvas.save();
    canvas.translate(47, 36);
    canvas.rotate(-0.19);
    canvas.drawRRect(
        rounded(-34,-22,68,53,9),
        paint..color = const Color(0xFF5B8690)
    );
    canvas.drawRRect(
        rounded(-34,-22,68,53,9),
        Paint()..color=Colors.white..style=PaintingStyle.stroke..strokeWidth=2
    );
    canvas.drawRRect(
        rounded(-25,-10,48,5,2),
        paint..color=Colors.white
    );
    canvas.drawRRect(
        rounded(-25,1,31,4,2),
        paint..color=const Color(0xFFC4E8E5)
    );
    canvas.restore();
    canvas.drawRRect(rounded(5, 49, 89, 63, 13),paint..color=_dark);
    final body=rounded(5,44,89,63,13);
    canvas.drawRRect(
        body,
        Paint()..shader=_gradient.createShader(body.outerRect)
    );
    canvas.drawRRect(
        body,
        Paint()..color=const Color(0xFFB8CDD2)..style=PaintingStyle.stroke
          ..strokeWidth=1.5
    );
    final stitch=Paint()..color=const Color(0xFFC4E8E5)..strokeWidth=1.5
      ..strokeCap=StrokeCap.round;
    for(double y=55;y<96;y+=6){canvas.drawLine(Offset(13,y),Offset(13,y+3),stitch);}
    for(double x=17;x<67;x+=6){canvas.drawLine(Offset(x,98),Offset(x+3,98),stitch);}
    canvas.drawRRect(
        rounded(60,62,38,26,8),
        paint..color=const Color(0xFFABC2C8)
    );
    canvas.drawRRect(
        rounded(60,62,38,26,8),
        Paint()..color=Colors.white..style=PaintingStyle.stroke..strokeWidth=1.5
    );
    canvas.drawCircle(const Offset(72,75),4,paint..color=_purple);
    canvas.restore();
  }
  @override
  bool shouldRepaint(covariant _WalletPainter oldDelegate) => false;
}

class _SubscriptionEmpty extends StatelessWidget {
  const _SubscriptionEmpty(
      {
        required this.title,
        required this.message,
        required this.onRefresh
      }
      );
  final String title;
  final String message;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFA4BEC4)),
    ),
    child: Row(
        children: [
          Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                  color: _lavender,
                  borderRadius: BorderRadius.circular(10)
              ),
              child: const Icon(
                  Icons.card_membership_outlined,
                  color: _purple,
                  size: 22
              )
          ),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        title,
                        style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 13,
                            fontWeight: FontWeight.w600
                        )
                    ),
                    const SizedBox(height: 3),
                    Text(
                        message,
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 11)
                    ),
                  ]
              )
          ),
          IconButton(
              onPressed: onRefresh,
              tooltip: 'Refresh records',
              icon: const Icon(Icons.refresh_rounded, color: _purple)
          ),
        ]
    ),
  );
}

class _SubscriptionRecord extends StatelessWidget {
  const _SubscriptionRecord({required this.item, required this.onTap});
  final SubscriptionModel item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = item.status;
    final accent = status.isEmpty ? _purple : AppColors.status(status);
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: BorderSide(color: accent.withValues(alpha: .25))
      ),
      elevation: 2,
      shadowColor: const Color(0x300B4F4B),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                    children: [
                      Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                              gradient: _gradient,
                              borderRadius: BorderRadius.circular(11)
                          ),
                          child: const Icon(
                              Icons.card_membership_outlined,
                              color: Colors.white,
                              size: 23
                          )
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Text(
                              item.planName,
                              style: const TextStyle(
                                  color: AppColors.text,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15
                              )
                          )
                      ),
                      if (status.isNotEmpty) StatusChip(status),
                    ]
                ),
                const SizedBox(height: 10),
                Text(
                    item.customerEmail,
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 13)
                ),
                const SizedBox(height: 10),
                Row(
                    children: [
                      Expanded(
                          child: _SubscriptionValue(
                              label: 'Start',
                              value: Fmt.date(item.startDate) ?? '—'
                          )
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                          child: _SubscriptionValue(
                              label: 'End',
                              value: Fmt.date(item.endDate) ?? '—'
                          )
                      ),
                    ]
                ),
                const SizedBox(height: 10),
                const Divider(height: 1),
                const SizedBox(height: 10),
                Row(
                    children: [
                      Expanded(
                          child: Text(
                              '${Fmt.money(item.planPrice) ?? '—'}',
                              style: const TextStyle(color: AppColors.textMuted, fontSize: 12)
                          )
                      ),
                      const Text(
                          'View details',
                          style: TextStyle(
                              color: _dark,
                              fontWeight: FontWeight.w600,
                              fontSize: 12
                          )
                      ),
                      const Icon(
                          Icons.chevron_right_rounded,
                          color: _purple,
                          size: 18
                      ),
                    ]
                ),
              ]
          ),
        ),
      ),
    );
  }
}

class _SubscriptionValue extends StatelessWidget {
  const _SubscriptionValue({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
        color: const Color(0xFFE7EDEE),
        borderRadius: BorderRadius.circular(9)
    ),
    child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              label,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 11)
          ),
          const SizedBox(height: 4),
          Text(
              value,
              style: const TextStyle(
                  color: _dark,
                  fontWeight: FontWeight.w600,
                  fontSize: 12
              )
          ),
        ]
    ),
  );
}

class _SubscriptionStatusDialog extends StatelessWidget {
  const _SubscriptionStatusDialog({required this.selected});
  final String? selected;

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.transparent,
    insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 390),
      child: Container(
        padding: const EdgeInsets.fromLTRB(3, 3, 3, 6),
        decoration: BoxDecoration(
            gradient: _gradient,
            borderRadius: BorderRadius.circular(24)
        ),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Colors.white, Color(0xFFC0D2D7)]),
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: SingleChildScrollView(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                      children: [
                        Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                                gradient: _gradient,
                                borderRadius: BorderRadius.circular(11)
                            ),
                            child: const Icon(
                                Icons.card_membership_outlined,
                                color: Colors.white
                            )
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      'Select status',
                                      style: TextStyle(
                                          color: AppColors.text,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700
                                      )
                                  ),
                                  Text(
                                      'Filter subscriptions',
                                      style: TextStyle(color: AppColors.textMuted, fontSize: 12)
                                  ),
                                ]
                            )
                        ),
                        IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close_rounded, color: _purple),
                            tooltip: 'Close'
                        ),
                      ]
                  ),
                  const SizedBox(height: 12),
                  for (final status in Choices.subscriptionStatus)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: selected == status ? _lavender : Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: selected == status ? _purple : const Color(0xFFC4E8E5))
                        ),
                        child: ListTile(
                          onTap: () => Navigator.pop(context, status),
                          leading: Icon(
                              status == 'ACTIVE' ? Icons.task_alt_rounded : status == 'CANCELLED' ? Icons.cancel_outlined : Icons.timelapse_rounded,
                              color: AppColors.status(status)
                          ),
                          title: Text(
                              Fmt.label(status),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.text
                              )
                          ),
                          trailing: Icon(
                              selected == status ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                              color: _purple
                          ),
                        ),
                      ),
                    ),
                ]
            ),
          ),
        ),
      ),
    ),
  );
}

class _AdminPlanList extends StatefulWidget {
  const _AdminPlanList({required this.config});
  final ResourceConfig<PlanModel> config;

  @override
  State<_AdminPlanList> createState() => _AdminPlanListState();
}

class _AdminPlanListState extends State<_AdminPlanList> {
  final _search = TextEditingController();
  List<PlanModel>? _items;
  String? _error;
  int _request = 0;
  static const int _pageSize = 100;
  int _visible = _pageSize;
  ResourceConfig<PlanModel> get _config => widget.config;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final request = ++_request;
    setState(() { _items = null; _error = null; });
    try {
      final items = await _config.load();
      if (!mounted || request != _request) return;
      setState(() => _items = items);
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() => _error = error is ApiException ? error.message : 'Something went wrong.');
    }
  }

  Future<void> _open(PlanModel item) async {
    var changed = false;
    try { changed = await _config.onOpen?.call(item) ?? false; } catch (_) {}
    if (!mounted) return;
    final acted = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => ResourceDetailScreen<PlanModel>(config: _config, item: item),
        )
    );
    if (mounted && (changed || acted == true)) await _reload();
  }

  Future<void> _add() async {
    final changed = await _showNewPlan(context);
    if (mounted && changed) await _reload();
  }

  Widget _header(int? count) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _PlanHero(total: _items?.length),
      const SizedBox(height: 14),
      SearchFilterBar(
        controller: _search, hintText: 'Search plans…',
        onChanged: (_) => setState(() => _visible = _pageSize),
        onRefresh: _reload,
      ),
      const SizedBox(height: 12),
      _SubscriptionSection(title: 'Subscription Plans', count: count),
      const SizedBox(height: 12),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final all = _items?.where(
            (item) => <String>[
          '${item.id}',
          _config.titleOf(item),
          _config.subtitleOf?.call(item) ?? '',
          for (final field in _config.fields) field.value(item) ?? '',
        ].join(' ').toLowerCase().contains(query)
    ).toList();
    final shown = all?.take(_visible).toList() ?? <PlanModel>[];
    final more = all != null && all.length > shown.length;
    final primary = _config.listActions.isEmpty ? null : _config.listActions.first;
    final Widget? state;
    if (_error != null) {
      state = StateCard(
          icon: Icons.wifi_off_rounded,
          title: 'Subscription Plans could not load',
          message: _error,
          onAction: _reload,
          isError: true
      );
    } else if (all == null) {
      state = const Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: LoadingView()
      );
    } else if (all.isEmpty) {
      state = _SubscriptionEmpty(
          title: query.isEmpty ? _config.emptyMessage : 'No matching plans.',
          message: query.isEmpty ? 'Subscription plans will appear here.' : 'Try changing your search text.',
          onRefresh: _reload
      );
    } else {
      state = null;
    }
    return Stack(
        children: [
          Positioned.fill(
              child: RefreshIndicator(
                color: _purple,
                onRefresh: _reload,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(16, 4, 16, primary == null ? 24 : 96),
                  itemCount: 1 + (state != null ? 1 : shown.length + (more ? 1 : 0)),
                  itemBuilder: (context, index) {
                    if (index == 0) return _header(all?.length);
                    if (state != null) return state;
                    if (index <= shown.length) return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _PlanRecord(
                            item: shown[index - 1],
                            onTap: () => _open(shown[index - 1])
                        )
                    );
                    return FilledButton(
                        onPressed: () => setState(() => _visible += _pageSize),
                        child: const Text('Load more')
                    );
                  },
                ),
              )
          ),
          if (primary != null) Positioned(
              right: 16,
              bottom: 16,
              child: Container(
                padding: const EdgeInsets.only(bottom: 4),
                decoration: BoxDecoration(
                    color: _dark,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x500B4F4B),
                          blurRadius: 10,
                          offset: Offset(0, 4)
                      )
                    ]
                ),
                child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: _add,
                      child: Ink(
                        decoration: BoxDecoration(
                            gradient: _gradient,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white, width: 2)
                        ),
                        child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                      padding: const EdgeInsets.all(3),
                                      decoration: BoxDecoration(
                                          color: Colors.white24,
                                          borderRadius: BorderRadius.circular(7)
                                      ),
                                      child: Icon(primary.icon, color: Colors.white, size: 18)
                                  ),
                                  const SizedBox(width: 6),
                                  const Text(
                                      'Add Plan',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13
                                      )
                                  ),
                                ]
                            )
                        ),
                      ),
                    )
                ),
              )
          ),
        ]
    );
  }
}

class _PlanHero extends StatelessWidget {
  const _PlanHero({required this.total});
  final int? total;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(2, 2, 2, 6),
    decoration: BoxDecoration(
        gradient: _gradient,
        borderRadius: BorderRadius.circular(21),
        boxShadow: const [
          BoxShadow(
              color: Color(0x500B4F4B),
              blurRadius: 13,
              offset: Offset(0, 6)
          )
        ]
    ),
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Colors.white, Color(0xFFC0D2D6)]),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white, width: 2)
      ),
      child: Row(
          children: [
            const SizedBox(
                width: 92,
                height: 104,
                child: CustomPaint(painter: _PlanArt())
            ),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                          'PLAN MANAGEMENT',
                          style: TextStyle(
                              color: _purple,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1
                          )
                      ),
                      const SizedBox(height: 6),
                      const Text(
                          'Subscription Plans',
                          style: TextStyle(
                              color: _dark,
                              fontSize: 24,
                              fontWeight: FontWeight.w800
                          )
                      ),
                      const SizedBox(height: 10),
                      Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(color: const Color(0xFF93B1B8))
                          ),
                          child: Row(
                              children: [
                                const Expanded(
                                    child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                            'Total Plans',
                                            maxLines: 1,
                                            style: TextStyle(
                                                color: _dark,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600
                                            )
                                        )
                                    )
                                ),
                                const SizedBox(width: 8),
                                ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 72),
                                    child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                            total?.toString() ?? '—',
                                            style: const TextStyle(
                                                color: _dark,
                                                fontSize: 25,
                                                fontWeight: FontWeight.w800
                                            )
                                        )
                                    )
                                ),
                              ]
                          )
                      ),
                    ]
                )
            ),
          ]
      ),
    ),
  );
}

class _PlanArt extends CustomPainter {
  const _PlanArt();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 110);
    for (var i = 0; i < 3; i++) {
      canvas.save();
      canvas.translate(50, 49 + i * 7.0);
      canvas.rotate(i == 0 ? -.22 : i == 1 ? .16 : 0);
      const rect = Rect.fromLTWH(-41, -32, 82, 65);
      final card = RRect.fromRectAndRadius(rect, const Radius.circular(11));
      canvas.drawRRect(
          card.shift(const Offset(0, 4)),
          Paint()..color = const Color(0xFF336571)
      );
      canvas.drawRRect(
          card,
          Paint()..shader = i == 2 ? _gradient.createShader(rect) : const LinearGradient(colors: [Color(0xFFC4E8E5), Color(0xFF668E97)]).createShader(rect)
      );
      canvas.drawRRect(
          card,
          Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.5
      );
      if (i == 2) {
        final star = Path()..moveTo(-22, -23)..lineTo(-18, -15)..lineTo(-9, -14)
          ..lineTo(-16, -8)..lineTo(-14, 1)..lineTo(-22, -3)..lineTo(-30, 1)
          ..lineTo(-28, -8)..lineTo(-35, -14)..lineTo(-26, -15)..close();
        canvas.drawPath(star, Paint()..color = Colors.white);
        final line = Paint()..color = const Color(0xFFC4E8E5)..strokeWidth = 3
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
            const Offset(-29, 12),
            const Offset(29, 12),
            line
        );
        canvas.drawLine(
            const Offset(-29, 22),
            const Offset(12, 22),
            line
        );
      }
      canvas.restore();
    }
    canvas.restore();
  }
  @override
  bool shouldRepaint(covariant _PlanArt oldDelegate) => false;
}

class _PlanRecord extends StatelessWidget {
  const _PlanRecord({required this.item, required this.onTap});
  final PlanModel item;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final color = item.isActive ? const Color(0xFF3B6460) : const Color(0xFF707B7F);
    return Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onTap,
          child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: color.withValues(alpha: .35))
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                        children: [
                          Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                  gradient: _gradient,
                                  borderRadius: BorderRadius.circular(10)
                              ),
                              child: const Icon(
                                  Icons.workspace_premium_outlined,
                                  color: Colors.white
                              )
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Text(
                                  item.name,
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.text
                                  )
                              )
                          ),
                          Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                              decoration: BoxDecoration(
                                  color: color.withValues(alpha: .10),
                                  borderRadius: BorderRadius.circular(20)
                              ),
                              child: Text(
                                  item.isActive ? 'Active' : 'Inactive',
                                  style: TextStyle(
                                      color: color,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700
                                  )
                              )
                          ),
                        ]
                    ),
                    const SizedBox(height: 10),
                    Row(
                        children: [
                          Expanded(
                              child: _SubscriptionValue(
                                  label: 'Price',
                                  value: Fmt.money(item.price) ?? '—'
                              )
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                              child: _SubscriptionValue(
                                  label: 'Duration',
                                  value: item.durationDays != null ? '${item.durationDays} days' : Fmt.label(item.durationType)
                              )
                          ),
                        ]
                    ),
                    if (item.description?.trim().isNotEmpty == true) Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                            item.description!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppColors.textMuted, fontSize: 12)
                        )
                    ),
                    const Divider(height: 20),
                    Row(
                        children: [
                          const Spacer(),
                          const Text(
                              'View details',
                              style: TextStyle(
                                  color: _purple,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12
                              )
                          ),
                          const Icon(
                              Icons.chevron_right_rounded,
                              color: _purple,
                              size: 18
                          )
                        ]
                    ),
                  ]
              )
          ),
        )
    );
  }
}

List<FormFieldSpec> _newPlanFields(PlanModel? p) {
  final features = p?.features;
  return [
    FormFieldSpec('name', 'Name', required: true, initial: p?.name),
    FormFieldSpec('price', 'Price',
        type: FieldType.decimal, required: true, initial: p?.price),
    FormFieldSpec('description', 'Description',
        type: FieldType.multiline, initial: p?.description),
    FormFieldSpec('duration_type', 'Duration type',
        type: FieldType.dropdown,
        initial: p?.durationType ?? 'MONTHLY',
        options: choiceOptions(Choices.durationType)),
    FormFieldSpec('duration_days', 'Duration (days)',
        type: FieldType.integer, initial: p?.durationDays),
    FormFieldSpec('features', 'Features (one per line)',
        type: FieldType.tags,
        initial: features is List ? features : null),
    FormFieldSpec('is_active', 'Active',
        type: FieldType.toggle, initial: p?.isActive ?? true),
  ];
}


Future<bool> _showNewPlan(BuildContext context) async {
  final api = context.services.subscriptions;
  final messenger = ScaffoldMessenger.of(context);
  final message = await Navigator.push<String>(
    context,
    MaterialPageRoute<String>(
      fullscreenDialog: true,
      builder: (_) => _NewPlanForm(
        title: 'New plan',
        fields: _newPlanFields(null),
        submitLabel: 'Save Plan',
        onSubmit: (values, _) => api.createPlan(PlanCreateRequest.fromForm(values)),
      ),
    ),
  );
  if (message == null) return false;
  if (message.isNotEmpty && messenger.mounted) showSnack(messenger, message);
  return true;
}

class _NewPlanForm extends StatefulWidget {
  const _NewPlanForm({
    super.key,
    required this.title,
    required this.fields,
    required this.onSubmit,
    required this.submitLabel,
  });

  final String title;
  final List<FormFieldSpec> fields;
  final FormSubmit onSubmit;
  final String submitLabel;

  @override
  State<_NewPlanForm> createState() => _NewPlanFormState();
}

class _NewPlanFormState extends State<_NewPlanForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _text = {};
  final Json _values = <String, dynamic>{};
  final Map<String, List<Option>> _options = {};
  final Map<String, String> _optionErrors = {};
  final Map<String, int> _generation = {};
  Map<String, String> _serverErrors = {};
  String? _error;
  UploadFile? _file;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    for (final field in widget.fields) {
      final initial = field.initial;
      switch (field.type) {
        case FieldType.dropdown:
          _values[field.name] = initial;
          break;
        case FieldType.toggle:
          _values[field.name] = initial == true;
          break;
        case FieldType.file:
        case FieldType.image:
          break;
        default:
          _values[field.name] = initial;
          _text[field.name] =
              TextEditingController(text: _display(field.type, initial));
      }
    }
    for (final field in widget.fields) {
      if (field.loadOptions != null) _loadOptions(field);
    }
  }

  @override
  void dispose() {
    for (final controller in _text.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String _display(FieldType type, Object? value) {
    if (value == null) return '';
    if (value is List) return value.join('\n');
    final text = '$value';
    if (type == FieldType.time) return Fmt.time(text) ?? '';
    if (type == FieldType.dateTime) return Fmt.dateTime(text) ?? '';
    return text;
  }

  Future<void> _loadOptions(FormFieldSpec field) async {
    setState(() {
      _options.remove(field.name);
      _optionErrors.remove(field.name);
    });
    final parent = field.dependsOn;
    final parentValue = parent == null ? null : _values[parent];
    if (parent != null && parentValue == null) {
      setState(() => _options[field.name] = <Option>[]);
      return;
    }
    try {
      final options = await field.loadOptions!(Map<String, dynamic>.of(_values));
      // Ignore a late answer for an older parent value.
      if (!mounted || (parent != null && _values[parent] != parentValue)) return;
      setState(() => _options[field.name] = options);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _options[field.name] = <Option>[];
        _optionErrors[field.name] =
        error is ApiException ? error.message : 'Could not load the list.';
      });
    }
  }

  void _select(String name, Object? value) {
    setState(() => _values[name] = value);
    _reloadChildren(name);
  }

  void _reloadChildren(String parent) {
    for (final child in widget.fields.where((f) => f.dependsOn == parent)) {
      setState(() {
        _values[child.name] = null;
        _generation[child.name] = (_generation[child.name] ?? 0) + 1;
      });
      _loadOptions(child);
      _reloadChildren(child.name);
    }
  }

  Json _collect() {
    final result = <String, dynamic>{};
    for (final field in widget.fields) {
      final name = field.name;
      switch (field.type) {
        case FieldType.file:
        case FieldType.image:
          break;
        case FieldType.dropdown:
          if (_values[name] != null) result[name] = _values[name];
          break;
        case FieldType.toggle:
          result[name] = _values[name] == true;
          break;
        case FieldType.date:
        case FieldType.time:
          final text = _text[name]!.text.trim();
          if (text.isNotEmpty) {
            result[name] = field.type == FieldType.time ? '$text:00' : text;
          }
          break;
        case FieldType.dateTime:
        // Holds the API value; the controller only shows it.
          if (_values[name] != null && _text[name]!.text.isNotEmpty) {
            result[name] = _values[name];
          }
          break;
        case FieldType.integer:
          final number = int.tryParse(_text[name]!.text.trim());
          if (number != null) result[name] = number;
          break;
        case FieldType.tags:
          final lines = _text[name]!
              .text
              .split('\n')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();
          if (lines.isNotEmpty || field.initial != null) result[name] = lines;
          break;
        case FieldType.password:
          if (_text[name]!.text.isNotEmpty) result[name] = _text[name]!.text;
          break;
        case FieldType.text:
        case FieldType.multiline:
          final text = _text[name]!.text.trim();
          // An emptied optional text is sent as "" so it can be cleared.
          final hadValue = field.initial != null && '${field.initial}'.isNotEmpty;
          if (text.isNotEmpty || hadValue) result[name] = text;
          break;
        case FieldType.email:
        case FieldType.phone:
        case FieldType.decimal:
          final text = _text[name]!.text.trim();
          if (text.isNotEmpty) result[name] = text;
          break;
      }
    }
    return result;
  }

  Future<void> _submit() async {
    setState(() {
      _serverErrors = {};
      _error = null;
    });
    if (!_formKey.currentState!.validate()) return;
    final needsFile = widget.fields.any((f) =>
    (f.type == FieldType.file || f.type == FieldType.image) && f.required);
    if (needsFile && _file == null) {
      setState(() => _error = 'Please choose a file.');
      return;
    }
    setState(() => _busy = true);
    try {
      final message = await widget.onSubmit(_collect(), _file);
      if (mounted) Navigator.pop(context, message);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _serverErrors = error.fieldErrors;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Something went wrong.';
      });
    }
  }

  String? _validate(FormFieldSpec field, String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) {
      return field.required ? '${field.label} is required' : null;
    }
    if (field.validator != null) return field.validator!(value);
    switch (field.type) {
      case FieldType.email:
        return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)
            ? null
            : 'Enter a valid email';
      case FieldType.integer:
        return int.tryParse(value) == null ? 'Enter a whole number' : null;
      case FieldType.decimal:
        return double.tryParse(value) == null ? 'Enter a number' : null;
      default:
        return null;
    }
  }

  Future<void> _pickDate(FormFieldSpec field) async {
    final current = DateTime.tryParse(_text[field.name]!.text);
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (picked != null) _text[field.name]!.text = Fmt.apiDate(picked);
  }

  Future<void> _pickTime(FormFieldSpec field) async {
    final parts = _text[field.name]!.text.split(':');
    final initial = parts.length >= 2
        ? TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 9,
        minute: int.tryParse(parts[1]) ?? 0)
        : const TimeOfDay(hour: 9, minute: 0);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      _text[field.name]!.text = '${Fmt.two(picked.hour)}:${Fmt.two(picked.minute)}';
    }
  }

  Future<void> _pickDateTime(FormFieldSpec field) async {
    final current =
        DateTime.tryParse('${_values[field.name] ?? ''}')?.toLocal() ??
            DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(current));
    if (time == null) return;
    // UTC keeps the moment correct whatever the server time zone is.
    final value =
    DateTime(date.year, date.month, date.day, time.hour, time.minute)
        .toUtc()
        .toIso8601String();
    _values[field.name] = value;
    _text[field.name]!.text = Fmt.dateTime(value) ?? '';
  }

  InputDecoration _decoration(FormFieldSpec field, {Widget? suffix}) =>
      InputDecoration(
        filled: true,
        fillColor: const Color(0xFFF3F7F8),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: Color(0xFFB0C6CB)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: Color(0xFFB0C6CB)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: _purple, width: 1.5),
        ),
        labelText: field.required ? '${field.label} *' : field.label,
        helperText: field.helper,
        helperMaxLines: 3,
        errorText: _serverErrors[field.name],
        errorMaxLines: 4,
        suffixIcon: suffix,
      );

  Widget _build(FormFieldSpec field) {
    switch (field.type) {
      case FieldType.toggle:
        return SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(field.label),
          subtitle: field.helper == null ? null : Text(field.helper!),
          value: _values[field.name] == true,
          onChanged: (v) => setState(() => _values[field.name] = v),
        );
      case FieldType.file:
      case FieldType.image:
        return OutlinedButton.icon(
          icon: const Icon(Icons.upload_file),
          label: Text(
            _file?.toString() ??
                '${field.label}${field.required ? ' *' : ''} (max 2.5 MB)',
            overflow: TextOverflow.ellipsis,
          ),
          onPressed: () async {
            final file = await pickUpload(context,
                imageOnly: field.type == FieldType.image);
            if (file != null && mounted) setState(() => _file = file);
          },
        );
      case FieldType.dropdown:
        return _dropdown(field);
      case FieldType.date:
      case FieldType.time:
      case FieldType.dateTime:
        return TextFormField(
          controller: _text[field.name],
          readOnly: true,
          decoration: _decoration(
            field,
            suffix: Icon(field.type == FieldType.time
                ? Icons.schedule
                : Icons.calendar_today_outlined),
          ),
          validator: (v) => field.required && (v ?? '').isEmpty
              ? '${field.label} is required'
              : null,
          onTap: () {
            if (field.type == FieldType.date) {
              _pickDate(field);
            } else if (field.type == FieldType.time) {
              _pickTime(field);
            } else {
              _pickDateTime(field);
            }
          },
        );
      default:
        final multi = field.type == FieldType.multiline ||
            field.type == FieldType.tags;
        return TextFormField(
          controller: _text[field.name],
          obscureText: field.type == FieldType.password,
          minLines: multi ? 2 : 1,
          maxLines: multi ? 6 : 1,
          keyboardType: switch (field.type) {
            FieldType.email => TextInputType.emailAddress,
            FieldType.phone => TextInputType.phone,
            FieldType.integer => TextInputType.number,
            FieldType.decimal =>
            const TextInputType.numberWithOptions(decimal: true),
            FieldType.multiline || FieldType.tags => TextInputType.multiline,
            _ => TextInputType.text,
          },
          decoration: _decoration(field),
          validator: (v) => _validate(field, v),
        );
    }
  }

  Widget _dropdown(FormFieldSpec field) {
    final loaded = field.loadOptions == null
        ? (field.options ?? <Option>[])
        : _options[field.name];
    if (loaded == null) {
      return InputDecorator(
        decoration: _decoration(field),
        child: const Text('Loading...'),
      );
    }
    final value = _values[field.name];
    final items = <Option>[
      ...loaded,
      if (value != null && !loaded.any((o) => o.value == value))
        Option(value, '#$value'),
    ];
    return DropdownButtonFormField<Object>(
      key: ValueKey<String>(
          '${field.name}-${_generation[field.name] ?? 0}-${items.length}'),
      initialValue: value,
      isExpanded: true,
      decoration: _decoration(
        field,
        suffix: !field.required && value != null
            ? IconButton(
          icon: const Icon(Icons.clear, size: 18),
          onPressed: () {
            _generation[field.name] =
                (_generation[field.name] ?? 0) + 1;
            _select(field.name, null);
          },
        )
            : null,
      ).copyWith(
          errorText: _serverErrors[field.name] ?? _optionErrors[field.name]),
      items: [
        for (final option in items)
          DropdownMenuItem<Object>(
            value: option.value,
            child: Text(option.label, overflow: TextOverflow.ellipsis),
          ),
      ],
      validator: (v) =>
      field.required && v == null ? '${field.label} is required' : null,
      onChanged: (v) => _select(field.name, v),
    );
  }

  Widget _field(int index) => _build(widget.fields[index]);

  Widget _pair(int first, int second, {int firstFlex = 1}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 280 ||
            MediaQuery.textScalerOf(context).scale(14) > 18) {
          return Column(
            children: [
              _field(first),
              const SizedBox(height: 10),
              _field(second),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: firstFlex, child: _field(first)),
            const SizedBox(width: 10),
            Expanded(child: _field(second)),
          ],
        );
      },
    );
  }

  Widget _section(String number, String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFA4BDC3)),
        boxShadow: const [
          BoxShadow(color: Color(0xFFA2BCC2), offset: Offset(0, 3)),
          BoxShadow(color: Color(0x180B4F4B), blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  gradient: _gradient,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(number, style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w800,
                )),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(title, style: const TextStyle(
                color: _dark, fontSize: 15, fontWeight: FontWeight.w800,
              ))),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: PageAppBar(widget.title),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            gradient: _gradient,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: const [
                              BoxShadow(color: Color(0x500B4F4B), blurRadius: 10, offset: Offset(0, 4)),
                            ],
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.post_add_rounded, color: Colors.white, size: 34),
                              SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Create subscription plan', style: TextStyle(
                                      color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800,
                                    )),
                                    SizedBox(height: 4),
                                    Text('Set pricing, validity and plan features.', style: TextStyle(
                                      color: Color(0xFFDBE5E8), fontSize: 12,
                                    )),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        _section('01', 'Plan information', [
                          _pair(0, 1, firstFlex: 2),
                          const SizedBox(height: 10),
                          _field(2),
                        ]),
                        const SizedBox(height: 13),
                        _section('02', 'Duration & validity', [_pair(3, 4)]),
                        const SizedBox(height: 13),
                        _section('03', 'Plan features', [_field(5)]),
                        const SizedBox(height: 13),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFA4BDC3)),
                          ),
                          child: SwitchListTile(
                            secondary: const Icon(Icons.verified_outlined, color: _purple),
                            title: const Text('Active plan'),
                            subtitle: const Text('Available for customers'),
                            value: _values['is_active'] == true,
                            onChanged: _busy ? null : (v) => _select('is_active', v),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_error != null) ...[
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 90),
                          child: SingleChildScrollView(child: Text(
                            _error!, style: const TextStyle(color: AppColors.danger),
                          )),
                        ),
                        const SizedBox(height: 8),
                      ],
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: _gradient,
                          borderRadius: BorderRadius.circular(13),
                          boxShadow: const [BoxShadow(color: _dark, offset: Offset(0, 3))],
                        ),
                        child: FilledButton(
                          onPressed: _busy ? null : _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            disabledBackgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            disabledForegroundColor: Colors.white70,
                            minimumSize: const Size.fromHeight(46),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                          ),
                          child: _busy
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white,
                          ))
                              : const Text('Save Plan', style: TextStyle(fontWeight: FontWeight.w800)),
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
