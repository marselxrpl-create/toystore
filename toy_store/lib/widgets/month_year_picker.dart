import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_sizes.dart';

/// Dialog pemilih bulan & tahun untuk halaman laporan.
///
/// Mengembalikan `DateTime` tanggal-1 bulan terpilih, atau `null` jika
/// dibatalkan.
Future<DateTime?> showMonthYearPicker(BuildContext context, {DateTime? initial}) {
  return showDialog<DateTime>(
    context: context,
    builder: (context) => _MonthYearDialog(initial: initial ?? DateTime.now()),
  );
}

class _MonthYearDialog extends StatefulWidget {
  const _MonthYearDialog({required this.initial});

  final DateTime initial;

  @override
  State<_MonthYearDialog> createState() => _MonthYearDialogState();
}

class _MonthYearDialogState extends State<_MonthYearDialog> {
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  late int _year = widget.initial.year;
  late int _month = widget.initial.month;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'Pilih bulan laporan',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded),
                  tooltip: 'Tahun sebelumnya',
                  onPressed: () => setState(() => _year--),
                ),
                Expanded(
                  child: Text(
                    '$_year',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded),
                  tooltip: 'Tahun berikutnya',
                  onPressed: () => setState(() => _year++),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.sm),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2.1,
              children: [
                for (var i = 1; i <= 12; i++)
                  ChoiceChip(
                    label: Text(_months[i - 1]),
                    selected: i == _month,
                    selectedColor: AppColors.yellowSoft,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: i == _month ? FontWeight.w700 : FontWeight.w500,
                      color: AppColors.navy,
                    ),
                    onSelected: (_) => setState(() => _month = i),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, DateTime(_year, _month, 1)),
          style: FilledButton.styleFrom(backgroundColor: AppColors.navy),
          child: const Text('Pilih'),
        ),
      ],
    );
  }
}
