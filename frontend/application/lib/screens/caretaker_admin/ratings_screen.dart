import 'package:flutter/material.dart';
import '../../widgets/common/filter_pill.dart';
import '../../models/ratings/rating_model.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/status_chip.dart';
import '../../widgets/tables/resource_detail.dart';
import '../shared/rating_resources.dart';

class AdminRatingsScreen extends StatefulWidget {
  const AdminRatingsScreen({super.key});
  @override State<AdminRatingsScreen> createState() => _AdminRatingsScreenState();
}
class _AdminRatingsScreenState extends State<AdminRatingsScreen> {
  static const navy = Color(0xFF1F3940);
  static const teal = Color(0xFF2B5D60);
  static const gold = Color(0xFFAA9365);
  static const pale = Color(0xFFD3E0E2);
  final _search = TextEditingController();
  @override void dispose() {
    _search.dispose();
    super.dispose();
  }
  Widget _frame(
      Widget child,
      {
        Color accent = teal,
        bool dark = false,
        EdgeInsets padding = const EdgeInsets.all(14)
      }
      ) => Container(
    margin: const EdgeInsets.only(bottom: 5),
    decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: accent,
        boxShadow: [
          BoxShadow(color: accent.withOpacity(.18), blurRadius: 9, offset: const Offset(0, 5))
        ]
    ),
    padding: const EdgeInsets.only(bottom: 4),
    child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: accent.withOpacity(.65)),
            gradient: LinearGradient(
                colors: dark ? [navy, teal] : [Colors.white, pale],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight
            )
        ),
        child: Container(
            padding: padding,
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withOpacity(.85))
            ),
            child: child
        )
    ),
  );
  Widget _banner() => _frame(
      Row(
          children: [
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                          'CARE EXPERIENCE',
                          style: TextStyle(
                              color: Color(0xFFCBDBDC),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1
                          )
                      ),
                      const SizedBox(height: 9),
                      const Text(
                          'Ratings & Reviews',
                          style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)
                      ),
                      const SizedBox(height: 5),
                      const Text(
                          'Every experience matters.',
                          style: TextStyle(color: Color(0xFFE8EFEF), fontSize: 12)
                      ),
                      const SizedBox(height: 12),
                      Container(
                          width: 42,
                          height: 3,
                          decoration: BoxDecoration(color: gold, borderRadius: BorderRadius.circular(3))
                      ),
                    ]
                )
            ),
            const SizedBox(width: 8),
            Transform.rotate(
                angle: .13,
                child: Container(
                    width: 65,
                    height: 65,
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: pale, width: 3)
                    ),
                    child: const Icon(Icons.star_rounded, color: gold, size: 48)
                )
            ),
          ]
      ),
      dark: true
  );
  Widget _metric(String value, String label, IconData icon, Color accent) => _frame(
      Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
                children: [
                  Expanded(
                      child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                              value,
                              style: const TextStyle(color: navy, fontSize: 27, fontWeight: FontWeight.w800)
                          )
                      )
                  ),
                  const SizedBox(width: 4),
                  CircleAvatar(
                      radius: 16,
                      backgroundColor: accent.withOpacity(.16),
                      child: Icon(icon, color: accent, size: 20)
                  )
                ]
            ),
            const SizedBox(height: 12),
            Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: navy, fontSize: 12, fontWeight: FontWeight.w700)
            ),
            const SizedBox(height: 8),
            Container(
                width: 32,
                height: 3,
                decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(3))
            ),
          ]
      ),
      accent: accent,
      padding: const EdgeInsets.all(10)
  );
  Widget _searchBar(Future<void> Function() reload) => SearchFilterBar(
    controller: _search, hintText: 'Search reviews...',
    onChanged: (_) => setState(() {}), onRefresh: reload,
  );
  Widget _empty(bool searching) => _frame(
      Column(
          children: [
            const SizedBox(height: 8),
            Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: const Color(0xFFECF1F1), borderRadius: BorderRadius.circular(20)),
                child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.star_border_rounded, color: teal, size: 26),
                      Icon(Icons.star_rounded, color: gold, size: 42),
                      Icon(Icons.star_border_rounded, color: teal, size: 26)
                    ]
                )
            ),
            const SizedBox(height: 15),
            Text(
                searching ? 'No matching reviews' : 'No reviews yet',
                style: const TextStyle(color: navy, fontSize: 18, fontWeight: FontWeight.w800)
            ),
            const SizedBox(height: 7),
            Text(
                searching ? 'Try a different search.' : 'Customer ratings and feedback will appear here.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF5F6D70))
            ),
            const SizedBox(height: 8),
          ]
      )
  );
  Widget _review(RatingModel r, VoidCallback open) => Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: pale)
      ),
      child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: open,
          child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                        children: [
                          Expanded(
                              child: Wrap(
                                  spacing: 2,
                                  children: List.generate(
                                      5,
                                          (i) => Icon(
                                          i < r.rating ? Icons.star_rounded : Icons.star_border_rounded,
                                          color: gold,
                                          size: 20
                                      )
                                  )
                              )
                          ),
                          StatusChip(ratingStatus(r))
                        ]
                    ),
                    const SizedBox(height: 8),
                    Text(
                        r.customerEmail,
                        style: const TextStyle(color: navy, fontWeight: FontWeight.w700)
                    ),
                    const SizedBox(height: 4),
                    Text('Caretaker: ${r.caretakerEmail}'),
                    const SizedBox(height: 8),
                    Text(Fmt.text(r.review)),
                    const Divider(),
                    Row(
                        children: [
                          Expanded(
                              child: Text(Fmt.dateTime(r.createdAt) ?? '—', style: const TextStyle(fontSize: 12))
                          ),
                          TextButton(onPressed: open, child: const Text('View details →'))
                        ]
                    ),
                  ]
              )
          )
      )
  );
  @override Widget build(BuildContext context) {
    final config = ratingConfig(context);
    return AsyncView<List<RatingModel>>(
        load: config.load,
        builder: (context, data, reload) {
          final query = _search.text.trim().toLowerCase();
          final filtered = data.where(
                  (r) => [
                '${r.id}',
                config.titleOf(r),
                config.subtitleOf?.call(r) ?? '',
                ratingStatus(r),
                for (final f in config.fields) f.value(r) ?? ''
              ].join(' ').toLowerCase().contains(query)
          ).toList();
          final average = data.isEmpty ? '— / 5' : '${(data.fold<int>(0, (sum, r) => sum + r.rating) / data.length).toStringAsFixed(1)} / 5';
          return RefreshIndicator(
              onRefresh: reload,
              child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    _banner(),
                    const SizedBox(height: 12),
                    Row(
                        children: [
                          Expanded(child: _metric(average, 'Average rating', Icons.star_rounded, gold)),
                          const SizedBox(width: 12),
                          Expanded(
                              child: _metric('${data.length}', 'Total reviews', Icons.forum_outlined, teal)
                          )
                        ]
                    ),
                    const SizedBox(height: 14),
                    _searchBar(reload),
                    const SizedBox(height: 14),
                    Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                            color: const Color(0xFFF8FBFC),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(color: teal)
                        ),
                        child: const Row(
                            children: [
                              Icon(Icons.star_outline_rounded, color: teal),
                              SizedBox(width: 10),
                              Expanded(
                                  child: Text(
                                      'Ratings & Reviews',
                                      style: TextStyle(color: navy, fontWeight: FontWeight.w800, fontSize: 16)
                                  )
                              )
                            ]
                        )
                    ),
                    const SizedBox(height: 12),
                    if (filtered.isEmpty) _empty(query.isNotEmpty) else for (final r in filtered) _review(
                        r,
                            () async {
                          final changed = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute<bool>(builder: (_) => ResourceDetailScreen<RatingModel>(config: config, item: r))
                          );
                          if (changed == true && mounted) await reload();
                        }
                    ),
                  ]
              )
          );
        }
    );
  }
}
