import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';

class StockBadge extends StatelessWidget {
  const StockBadge({
    super.key,
    required this.stock,
    required this.minStock,
    this.compact = false,
  });

  final int stock;
  final int minStock;

  /// Versi ringkas untuk kartu produk kasir (hanya angka/status).
  final bool compact;

  bool get _isOut => stock <= 0;
  bool get _isLow => !_isOut && stock <= minStock;

  Color get _color =>
      _isOut ? AppColors.coralRed : _isLow ? AppColors.primaryDark : AppColors.toyGreen;

  Color get _background =>
      _isOut ? AppColors.redSoft : _isLow ? AppColors.yellowSoft : AppColors.greenSoft;

  String get _label => _isOut ? 'Habis' : _isLow ? 'Menipis' : 'Aman';

  IconData get _icon => _isOut
      ? Icons.remove_shopping_cart_rounded
      : _isLow
          ? Icons.warning_amber_rounded
          : Icons.check_circle_rounded;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: _background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(color: _color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 4),
            Text(
              _isOut ? 'Habis' : 'Stok $stock',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: _isOut || _isLow ? _color : AppColors.toyGreen,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon, size: 13, color: _isLow ? AppColors.primaryDark : _color),
          const SizedBox(width: 4),
          Text(
            'Stok ${_label.toLowerCase()} · $stock',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: _isLow ? AppColors.primaryDark : _color,
            ),
          ),
        ],
      ),
    );
  }
}
