import 'dart:math' as math;
import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../api/api_exception.dart';
import '../../models/ratings/rating_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/tables/resource_config.dart';
import '../../widgets/tables/resource_detail.dart';
import '../shared/rating_resources.dart';

class CaretakerRatingsScreen extends StatefulWidget {
  const CaretakerRatingsScreen({super.key});

  @override
  State<CaretakerRatingsScreen> createState() => _CaretakerRatingsScreenState();
}

class _CaretakerRatingsScreenState extends State<CaretakerRatingsScreen> {
  final _search = TextEditingController();
  late ResourceConfig<RatingModel> _config;
  List<RatingModel> _ratings = [];
  bool _loading = true;
  bool _initialized = false;
  String? _error;
  int _request = 0;
  int _visible = 100;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _config = ratingConfig(context);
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
    setState(() { _loading = true; _error = null; });
    try {
      final items = await _config.load();
      if (!mounted || request != _request) return;
      setState(() { _ratings = items; _loading = false; });
    } catch (e) {
      if (!mounted || request != _request) return;
      setState(() {
        _loading = false;
        _error = e is ApiException ? e.message : 'Something went wrong.';
      });
    }
  }

  List<RatingModel> get _filtered {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return _ratings;
    return _ratings.where((r) => [
      '${r.id}', _config.titleOf(r), _config.subtitleOf?.call(r) ?? '',
      Fmt.label(_config.statusOf?.call(r)),
      for (final f in _config.fields) f.value(r) ?? '',
    ].join(' ').toLowerCase().contains(q)).toList();
  }

  Future<void> _open(RatingModel rating) async {
    final changed = await Navigator.push<bool>(context, MaterialPageRoute(
      builder: (_) => ResourceDetailScreen<RatingModel>(config: _config, item: rating),
    ));
    if (mounted && changed == true) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    final valid = _ratings.where((r) => r.rating >= 1 && r.rating <= 5).toList();
    final average = valid.isEmpty ? null : valid.fold<int>(0, (sum, r) => sum + r.rating) / valid.length;
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 20),
        children: [
          _RatingGlassCard(average: average, count: valid.length, unavailable: _loading || _error != null),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(child: TextField(
              controller: _search,
              onChanged: (_) => setState(() => _visible = 100),
              decoration: InputDecoration(
                hintText: tr('Search reviews'), prefixIcon: const Icon(Icons.search_rounded),
                filled: true, fillColor: AppColors.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
                suffixIcon: _search.text.isEmpty ? null : IconButton(tooltip: tr('Clear search'), icon: const Icon(Icons.close), onPressed: () => setState(() { _search.clear(); _visible = 100; })),
              ),
            )),
            const SizedBox(width: 10),
            Material(
              color: AppColors.surface, shape: const CircleBorder(side: BorderSide(color: AppColors.tonalBorder)),
              child: IconButton(tooltip: tr('Refresh'), onPressed: _loading ? null : _reload,
                icon: _loading ? const SizedBox(width: 21, height: 21, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.refresh_rounded, color: AppColors.primary),
              ),
            ),
          ]),
          const SizedBox(height: 18),
          Row(children: [
            const Icon(Icons.star_border_rounded, color: AppColors.primary, size: 22),
            const SizedBox(width: 7),
            const Expanded(child: Text('Ratings & Reviews', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text))),
            if (!_loading && _error == null) Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: AppColors.tonal, borderRadius: BorderRadius.circular(20)),
              child: Text('${filtered.length} records', style: const TextStyle(color: AppColors.primaryDark, fontSize: 11, fontWeight: FontWeight.w600)),
            ),
          ]),
          const SizedBox(height: 10),
          if (_loading) const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator()))
          else if (_error != null) _RatingEmpty(icon: Icons.wifi_off_rounded, title: 'Could not load ratings', message: _error!, retry: _reload)
          else if (filtered.isEmpty) _RatingEmpty(
              icon: Icons.star_border_rounded,
              title: _search.text.trim().isEmpty ? 'No ratings yet' : 'No matching reviews',
              message: _search.text.trim().isEmpty ? 'Your reviews will appear here.' : 'Try a different search.',
            )
            else ...[
                for (final r in filtered.take(_visible)) _ReviewCard(rating: r, onTap: () => _open(r)),
                if (filtered.length > _visible) TextButton(onPressed: () => setState(() => _visible += 100), child: const Text('Load more')),
              ],
        ],
      ),
    );
  }
}

class _RatingGlassCard extends StatefulWidget {
  const _RatingGlassCard({required this.average, required this.count, required this.unavailable});
  final double? average;
  final int count;
  final bool unavailable;

  @override
  State<_RatingGlassCard> createState() => _RatingGlassCardState();
}

class _RatingGlassCardState extends State<_RatingGlassCard> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) { _pulse.stop(); _pulse.value = 0; }
    else if (!_pulse.isAnimating) { _pulse.repeat(reverse: true); }
  }
  @override
  void dispose() { _pulse.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final score = widget.unavailable ? null : widget.average;
    return Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
      Positioned.fill(top: 42, left: 12, right: 12, bottom: 6, child: Transform.rotate(
        angle: -0.045,
        child: DecoratedBox(decoration: BoxDecoration(color: AppColors.tonalBorder, borderRadius: BorderRadius.circular(24))),
      )),
      Container(
        margin: const EdgeInsets.only(top: 38), width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 66, 16, 20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFEFDFE), Color(0xFFE6DFEF)]),
          border: Border.all(color: Colors.white, width: 1.7),
          boxShadow: AppColors.heroShadow,
        ),
        child: Column(children: [
          const Text('YOUR RATING SCORE', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, letterSpacing: 1.5, fontWeight: FontWeight.w700, color: AppColors.primaryDark)),
          const SizedBox(height: 8),
          Text.rich(TextSpan(children: [
            TextSpan(text: score?.toStringAsFixed(1) ?? '—', style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: AppColors.primaryDark)),
            const TextSpan(text: ' / 5', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.textMuted)),
          ]), textAlign: TextAlign.center),
          const SizedBox(height: 6),
          _Stars(value: score ?? 0, size: 25),
          const SizedBox(height: 9),
          Text(widget.unavailable ? 'Rating summary unavailable' : score == null ? 'Awaiting your first rating' : 'Based on ${widget.count} ${widget.count == 1 ? 'review' : 'reviews'}', textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        ]),
      ),
      Positioned(top: 0, child: ScaleTransition(
        scale: Tween<double>(begin: 1, end: 1.045).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut)),
        child: Container(width: 88, height: 88, padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.tonal, border: Border.all(color: Colors.white, width: 3), boxShadow: AppColors.heroShadow),
          child: DecoratedBox(decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppColors.headerGradient),
              child: Icon(Icons.star_rounded, size: 42, color: score == null ? Colors.white : const Color(0xFFD9CBA9))),
        ),
      )),
    ]);
  }
}

class _Stars extends StatelessWidget {
  const _Stars({required this.value, this.size = 17});
  final double value;
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
    label: tr('$value out of 5 stars'),
    child: ExcludeSemantics(child: Wrap(alignment: WrapAlignment.center, spacing: 3, children: [
      for (int i = 0; i < 5; i++) SizedBox(width: size, height: size, child: Stack(children: [
        Icon(Icons.star_border_rounded, size: size, color: AppColors.primaryLight),
        ClipRect(child: Align(alignment: Alignment.centerLeft, widthFactor: math.max(0.0, math.min(1.0, value - i)), child: Icon(Icons.star_rounded, size: size, color: AppColors.warning))),
      ])),
    ])),
  );
}

class _RatingEmpty extends StatelessWidget {
  const _RatingEmpty({required this.icon, required this.title, required this.message, this.retry});
  final IconData icon;
  final String title, message;
  final Future<void> Function()? retry;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: const Color(0xFFF7FCFB), borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.tonalBorder)),
    child: Row(children: [
      Container(width: 54, height: 54, decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.tonal), child: Icon(icon, size: 30, color: AppColors.primary)),
      const SizedBox(width: 13),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text)),
        const SizedBox(height: 5), Text(message, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
        if (retry != null) TextButton(onPressed: retry, child: const Text('Retry')),
      ])),
    ]),
  );
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.rating, required this.onTap});
  final RatingModel rating;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final email = rating.customerEmail.trim();
    final reviewer = email.isEmpty ? 'Customer' : email;
    final initial = reviewer.substring(0, 1).toUpperCase();
    final review = rating.review?.trim() ?? '';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border), boxShadow: AppColors.cardShadow),
      child: Material(color: Colors.transparent, borderRadius: BorderRadius.circular(16), clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(width: 4, color: AppColors.primaryLight),
          Expanded(child: Padding(padding: const EdgeInsets.all(13), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              CircleAvatar(radius: 18, backgroundColor: AppColors.tonal, foregroundColor: AppColors.primaryDark, child: Text(initial, style: const TextStyle(fontWeight: FontWeight.w700))),
              const SizedBox(width: 9),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(reviewer, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.text, fontSize: 13)),
                const SizedBox(height: 3), Text(Fmt.date(rating.createdAt) ?? '—', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
              ])),
              const SizedBox(width: 6),
              Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5), decoration: BoxDecoration(color: AppColors.tonal, borderRadius: BorderRadius.circular(9)), child: Text('★ ${rating.rating}/5', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primaryDark))),
            ]),
            const SizedBox(height: 10),
            _Stars(value: rating.rating.toDouble()),
            const SizedBox(height: 7),
            Text(review.isEmpty ? 'No written review.' : review, style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.textMuted)),
            const SizedBox(height: 8),
            Text(Fmt.label(ratingStatus(rating)), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.status(ratingStatus(rating)))),
          ]))),
        ]))),
      ),
    );
  }
}
