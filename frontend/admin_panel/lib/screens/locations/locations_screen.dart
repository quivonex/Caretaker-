import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import '../../widgets/app_bars/page_header.dart';
import 'district_screen.dart';
import 'state_screen.dart';
import 'taluka_screen.dart';
import 'village_screen.dart';

class LocationsScreen extends StatelessWidget {
  const LocationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final padding = pagePadding(context);
    return DefaultTabController(
      length: 4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
                padding.left, padding.top, padding.right, 0),
            child: const SectionPageHeader(),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: padding.left),
            child: const TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: AppColors.primaryDark,
              tabs: [
                Tab(text: 'States'),
                Tab(text: 'Districts'),
                Tab(text: 'Talukas'),
                Tab(text: 'Villages'),
              ],
            ),
          ),
          // The heading is already above the tabs.
          const Expanded(
            child: PageHeaderScope(
              title: null,
              child: TabBarView(children: [
                StateScreen(),
                DistrictScreen(),
                TalukaScreen(),
                VillageScreen(),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
