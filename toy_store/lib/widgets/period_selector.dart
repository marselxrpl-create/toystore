import 'package:flutter/material.dart';

import '../repositories/report_repository.dart';
import 'app_fields.dart';

class PeriodSelector extends StatelessWidget {
  const PeriodSelector({
    super.key,
    required this.selected,
    required this.onChanged,
    this.customLabel,
  });

  final ReportRange selected;
  final ValueChanged<ReportRange> onChanged;
  final String? customLabel;

  @override
  Widget build(BuildContext context) {
    return AppFilterChipBar(
      padding: EdgeInsets.zero,
      children: [
        for (final range in ReportRange.values)
          AppFilterChip(
            label: range == ReportRange.custom && customLabel != null ? customLabel! : range.label,
            selected: range == selected,
            onTap: () => onChanged(range),
          ),
      ],
    );
  }
}
