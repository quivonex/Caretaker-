import 'package:flutter/material.dart';

import '../../models/performance/performance_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/performance_resources.dart';
import '../shared/simple_cards.dart';

const _careTeal = Color(0xFF00897B);
const _careTealDark = Color(0xFF00695C);
const _careSurface = Color(0xFFF4F9F8);
const _careBorder = Color(0xFFD6E6E3);
const _careInk = Color(0xFF183035);

/// Caretaker admin: performance reports of the team. "Generate" calculates
/// a report for a caretaker and a period.
class AdminPerformanceScreen extends StatelessWidget {
  const AdminPerformanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final config = performanceConfig(context);

    final themed = base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: _careTeal,
        secondary: const Color(0xFF3D6B99),
        surface: Colors.white,
        surfaceContainerLowest: _careSurface,
      ),
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: _careTeal,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      floatingActionButtonTheme: base.floatingActionButtonTheme.copyWith(
        backgroundColor: _careTeal,
        foregroundColor: Colors.white,
      ),
      cardTheme: base.cardTheme.copyWith(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: _careBorder),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        selectedColor: const Color(0xFFE0F2F1),
        checkmarkColor: _careTealDark,
        side: const BorderSide(color: _careBorder),
      ),
    );

    return Theme(
      data: themed,
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: _careInk),
        child: ResourcePage<PerformanceModel>(
          config: config,
          recordBuilder: SimpleCards.performance,
        ),
      ),
    );
  }
}