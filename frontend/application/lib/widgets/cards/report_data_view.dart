import 'package:flutter/material.dart';

import '../../utils/helpers.dart';
import 'info_card.dart';

/// Renders the counts stored in a report (`report_data`).
class ReportDataView extends StatelessWidget {
  const ReportDataView({super.key, required this.data});

  final dynamic data;

  static List<MapEntry<String, String>> _flatten(dynamic value, String prefix) {
    if (value is Map) {
      return [
        for (final entry in value.entries)
          ..._flatten(
            entry.value,
            prefix.isEmpty
                ? Fmt.label('${entry.key}')
                : '$prefix - ${Fmt.label('${entry.key}')}',
          ),
      ];
    }
    return [MapEntry(prefix.isEmpty ? 'Value' : prefix, '$value')];
  }

  @override
  Widget build(BuildContext context) {
    final value = data;
    if (value is! Map || value.isEmpty) return const SizedBox.shrink();
    final sections = <Widget>[];
    final loose = <MapEntry<String, String>>[];
    for (final entry in value.entries) {
      if (entry.value is Map) {
        sections.add(InfoCard(
          title: Fmt.label('${entry.key}'),
          rows: _flatten(entry.value, ''),
        ));
      } else {
        loose.add(MapEntry(Fmt.label('${entry.key}'), '${entry.value}'));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (loose.isNotEmpty) InfoCard(title: 'Report data', rows: loose),
        for (final section in sections) ...[
          const SizedBox(height: 10),
          section,
        ],
      ],
    );
  }
}
