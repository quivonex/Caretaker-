import 'package:flutter/material.dart' hide Text;

import '../../l10n/tr_text.dart';
import '../../utils/app_colors.dart';
import '../common/app_scope.dart';
import '../common/async_view.dart';
import '../navigation/nav_item.dart';
import 'hero_card.dart';
import 'calendar_banner.dart';
import 'stat_card.dart';
import 'dashboard_view.dart' show DashboardData;
class DashboardView extends StatelessWidget {
  const DashboardView(
      {
        super.key,
        required this.load,
        required this.chip,
        required this.title
      }
      );
  final Future<DashboardData> Function(
      ) load;
  final String chip;
  final String title;
  static const List<(
  Color,
  Color
  ) > _tones = [
    (
    AppColors.primary,
    Color(0xFFC7DBD8)
    ),
    (
    Color(0xFF59C6B9),
    Color(0xFFE6F2F1)
    ),
    (
    Color(0xFFC3908C),
    Color(0xFFF4E8E7)
    ),
    (
    Color(0xFF0D726A),
    Color(0xFFE0EBEA)
    ),
  ];
  List<Widget> _grid(
      BuildContext context,
      List<Stat> stats
      ) {
    Widget tile(
        int i
        ) {
      final stat = stats[
      i
      ];
      final tone = _tones[
      i % _tones.length
      ];
      return StatCard(
          stat,
          color: tone.$1,
          background: tone.$2,
          tintValue: false,
          onTap: stat.path == null ? null : (
              ) => goTo(
              context,
              stat.path!
          )
      );
    }
    return [
      for (
      var i = 0;
      i < stats.length;
      i += 2
      ) Padding(
          padding: const EdgeInsets.only(
              bottom: 12
          ),
          child: IntrinsicHeight(
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                        child: tile(
                            i
                        )
                    ),
                    const SizedBox(
                        width: 12
                    ),
                    Expanded(
                        child: i + 1 < stats.length ? tile(
                            i + 1
                        ) : const SizedBox.shrink(
                        )
                    )
                  ]
              )
          )
      )
    ];
  }
  Widget _sectionTitle(
      String title,
      {
        required IconData icon,
        VoidCallback? onRefresh
      }
      ) {
    return Container(
      padding: const EdgeInsets.all(
          2
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [
              Color(0xFF23544E),
              Color(0xFFC4DAD7)
            ]
        ),
        borderRadius: BorderRadius.circular(
            13
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: 7,
            vertical: 6
        ),
        decoration: BoxDecoration(
            color: const Color(0xFFEDF6F5),
            borderRadius: BorderRadius.circular(
                11
            )
        ),
        child: Row(
            children: [
              Container(
                  width: 35,
                  height: 34,
                  decoration: BoxDecoration(
                      color: const Color(0xFFC8DDDA),
                      borderRadius: BorderRadius.circular(
                          10
                      )
                  ),
                  child: Icon(
                      icon,
                      size: 20,
                      color: const Color(0xFF23544E)
                  )
              ),
              const SizedBox(
                  width: 11
              ),
              Expanded(
                  child: Text(
                      title,
                      style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF193330)
                      )
                  )
              ),
              if (
              onRefresh != null
              ) Material(
                  color: const Color(0xFFDCE8E6),
                  shape: const CircleBorder(
                  ),
                  child: IconButton(
                      tooltip: tr('Refresh'),
                      onPressed: onRefresh,
                      constraints: const BoxConstraints(
                          minWidth: 40,
                          minHeight: 40
                      ),
                      padding: const EdgeInsets.all(
                          8
                      ),
                      icon: const Icon(
                          Icons.refresh_rounded,
                          color: Color(0xFF0D726A),
                          size: 20
                      )
                  )
              ),
            ]
        ),
      ),
    );
  }
  @override Widget build(
      BuildContext context
      ) {
    final name = AppScope.of(
        context
    ).session.user?.displayName ?? '';
    return AsyncView<DashboardData>(
        load: load,
        builder: (
            context,
            data,
            reload
            ) {
          final highlight = data.highlight;
          final firstStats = data.stats.take(
              4
          ).toList(
          );
          final more = data.stats.skip(
              4
          ).toList(
          );
          return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: reload,
              child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(
                  ),
                  padding: const EdgeInsets.fromLTRB(
                      16,
                      10,
                      16,
                      28
                  ),
                  children: [
                    HeroCard(
                      chip: chip,
                      title: title,
                      message: 'Welcome, $name',
                      useMedicalIllustration: false,
                    ),
                    const SizedBox(
                        height: 22
                    ),
                    if (
                    firstStats.isNotEmpty
                    ) ...[
                      _sectionTitle(
                          'Overview',
                          icon: Icons.grid_view_rounded,
                          onRefresh: reload
                      ),
                      const SizedBox(
                          height: 10
                      ),
                      ..._grid(
                          context,
                          firstStats
                      )
                    ],
                    if (
                    highlight != null
                    ) ...[
                      const SizedBox(
                          height: 6
                      ),
                      CalendarBanner(
                          title: highlight.label,
                          message: highlight.value,
                          onTap: highlight.path == null ? null : (
                              ) => goTo(
                              context,
                              highlight.path!
                          )
                      ),
                      const SizedBox(
                          height: 18
                      )
                    ],
                    if (
                    more.isNotEmpty
                    ) ...[
                      _sectionTitle(
                          'More statistics',
                          icon: Icons.bar_chart_rounded
                      ),
                      const SizedBox(
                          height: 12
                      ),
                      ..._grid(
                          context,
                          more
                      )
                    ],
                    if (
                    data.breakdowns.isNotEmpty
                    ) ...[
                      const SizedBox(
                          height: 10
                      ),
                      _sectionTitle(
                          'Analytics',
                          icon: Icons.insights_rounded
                      ),
                      const SizedBox(
                          height: 14
                      ),
                      for (
                      final chart in data.breakdowns
                      ) Padding(
                          padding: const EdgeInsets.only(
                              bottom: 14
                          ),
                          child: chart
                      )
                    ],
                    if (
                    data.extra.isNotEmpty
                    ) ...[
                      const SizedBox(
                          height: 10
                      ),
                      ...data.extra
                    ],
                  ]
              )
          );
        }
    );
  }
}
