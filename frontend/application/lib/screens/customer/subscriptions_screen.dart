import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../models/subscriptions/subscription_models.dart';
import '../../utils/app_colors.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/simple/motion.dart';
import '../../widgets/simple/simple_design.dart' show IconTile, SimpleSectionTitle;
import '../../widgets/simple/simple_list.dart';
import '../../widgets/tables/resource_detail.dart';
import '../shared/context_ext.dart';
import '../shared/subscription_resources.dart';

/// Customer plans: plan cards with price, features and Buy now, then the
/// plans the customer has taken.
class CustomerSubscriptionsScreen extends StatelessWidget {
  const CustomerSubscriptionsScreen({super.key});

  static List<String> _features(dynamic f) {
    if (f is List) return [for (final x in f) '$x'];
    final text = f?.toString() ?? '';
    return text
        .split(RegExp(r'[,\n]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  static String _per(PlanModel p) => switch (p.durationType) {
        'MONTHLY' => '/ month',
        'QUARTERLY' => '/ 3 months',
        'HALF_YEARLY' => '/ 6 months',
        'YEARLY' => '/ year',
        _ => p.durationDays == null ? '' : '/ ${p.durationDays} days',
      };

  @override
  Widget build(BuildContext context) {
    final api = context.services.subscriptions;
    return AsyncView<(List<PlanModel>, List<SubscriptionModel>)>(
      load: () async => (
        (await api.plans()).where((p) => p.isActive).toList()
          ..sort((a, b) => (double.tryParse(a.price) ?? 0)
              .compareTo(double.tryParse(b.price) ?? 0)),
        await api.mine(),
      ),
      builder: (context, data, reload) {
        final (plans, mine) = data;
        final active = mine.where((s) => s.status == 'ACTIVE').toList();
        final activePlans = active.map((s) => s.plan).toSet();
        final popular = plans.length >= 3 ? plans[plans.length ~/ 2].id : null;
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              _Banner(active: active.isEmpty ? null : active.first),
              const SimpleSectionTitle('Choose a plan'),
              if (plans.isEmpty)
                const EmptyCard('No plans available right now.',
                    icon: Icons.workspace_premium_outlined),
              for (final p in plans)
                _PlanCard(
                  plan: p,
                  per: _per(p),
                  features: _features(p.features),
                  popular: p.id == popular,
                  active: activePlans.contains(p.id),
                  onBuy: () async {
                    if (await buyPlan(context, p)) await reload();
                  },
                ),
              if (mine.isNotEmpty) ...[
                const SimpleSectionTitle('My plans'),
                for (final s in mine)
                  SimpleRecordCard(
                    title: s.planName,
                    subtitle:
                        '${Fmt.money(s.planPrice) ?? ''} - until ${Fmt.date(s.endDate) ?? '-'}',
                    status: s.status,
                    icon: Icons.card_membership_outlined,
                    onTap: () async {
                      final changed = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute<bool>(
                          builder: (_) =>
                              ResourceDetailScreen<SubscriptionModel>(
                            config: subscriptionConfig(context),
                            item: s,
                          ),
                        ),
                      );
                      if (changed == true) await reload();
                    },
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({this.active});
  final SubscriptionModel? active;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final a = active;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [AppColors.primaryDeep, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a == null ? 'Care plans' : 'Your active plan',
                    style: t.bodySmall?.copyWith(color: Colors.white70)),
                const SizedBox(height: 4),
                Text(a == null ? 'Regular care, one simple price' : a.planName,
                    style: t.titleLarge?.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                    a == null
                        ? 'Pick a plan below and pay securely with Razorpay.'
                        : 'Valid till ${Fmt.date(a.endDate) ?? '-'}',
                    style: t.bodySmall?.copyWith(color: Colors.white)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
                a == null
                    ? Icons.workspace_premium_rounded
                    : Icons.verified_rounded,
                color: Colors.white,
                size: 28),
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.per,
    required this.features,
    required this.popular,
    required this.active,
    required this.onBuy,
  });

  final PlanModel plan;
  final String per;
  final List<String> features;
  final bool popular;
  final bool active;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final highlight = popular || active;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: FadeInUp(child: HoverLift(
      radius: 16,
      press: false,
      child: Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: highlight
                ? AppColors.primary
                : AppColors.border.withValues(alpha: .8),
            width: highlight ? 1.6 : 1),
        boxShadow: highlight
            ? const [
                BoxShadow(
                    color: Color(0x1A0B9586),
                    blurRadius: 16,
                    offset: Offset(0, 6))
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (highlight)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
              ),
              child: Text(active ? 'YOUR PLAN' : 'MOST POPULAR',
                  textAlign: TextAlign.center,
                  style: t.labelSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1)),
            ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconTile(Icons.workspace_premium_outlined,
                        size: 36, color: Accents.forText(plan.name)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(plan.name,
                          style: t.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                    ),
                    if ((plan.durationType ?? '').isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.tonal,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(Fmt.label(plan.durationType),
                            style: t.labelSmall
                                ?.copyWith(color: AppColors.primaryDark)),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(Fmt.money(plan.price) ?? plan.price,
                        style: t.headlineMedium?.copyWith(
                            color: AppColors.primaryDeep,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(width: 6),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(per, style: t.bodySmall),
                    ),
                  ],
                ),
                if ((plan.description ?? '').isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(plan.description!, style: t.bodyMedium),
                ],
                if (features.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  for (final f in features)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.check_circle_rounded,
                              size: 18, color: AppColors.success),
                          const SizedBox(width: 8),
                          Expanded(child: Text(f, style: t.bodyMedium)),
                        ],
                      ),
                    ),
                ],
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: active
                      ? OutlinedButton.icon(
                          onPressed: null,
                          icon: const Icon(Icons.verified_rounded),
                          label: const Text('Active'),
                        )
                      : FilledButton(
                          style: highlight
                              ? null
                              : FilledButton.styleFrom(
                                  backgroundColor: AppColors.tonal,
                                  foregroundColor: AppColors.primaryDeep),
                          onPressed: onBuy,
                          child: const Text('Buy now'),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    )),
    );
  }
}
