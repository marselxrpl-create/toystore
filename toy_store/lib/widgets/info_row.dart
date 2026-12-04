import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';

class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.emphasized = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool emphasized;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: emphasized ? 15 : 13.5,
      fontWeight: emphasized ? FontWeight.w800 : FontWeight.w600,
      color: valueColor ?? (emphasized ? AppColors.textPrimary : AppColors.textPrimary),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: emphasized ? 14 : 13,
                color: emphasized ? AppColors.textPrimary : AppColors.textSecondary,
                fontWeight: emphasized ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(value, textAlign: TextAlign.right, style: style),
        ],
      ),
    );
  }
}
