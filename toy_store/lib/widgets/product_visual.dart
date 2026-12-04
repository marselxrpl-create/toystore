import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../models/product.dart';

/// Visual produk: memakai gambar asli bila tersedia, atau ilustrasi kategori
/// yang konsisten saat produk belum punya gambar.
class ProductVisual extends StatelessWidget {
  const ProductVisual({
    super.key,
    required this.product,
    this.size = 56,
    this.radius = 16,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  final Product product;
  final double size;
  final double radius;
  final double? width;
  final double? height;
  final BoxFit fit;

  static IconData iconFor(String? categoryName) {
    switch (categoryName) {
      case 'Mobil-mobilan':
        return Icons.directions_car_filled_rounded;
      case 'Boneka':
        return Icons.smart_toy_rounded;
      case 'Balok Susun':
        return Icons.extension_rounded;
      case 'Puzzle':
        return Icons.grid_view_rounded;
      case 'Mainan Edukasi':
        return Icons.science_rounded;
      case 'Mainan Bayi':
        return Icons.child_care_rounded;
      case 'Action Figure':
        return Icons.emoji_people_rounded;
      case 'Mainan Elektronik':
        return Icons.electrical_services_rounded;
      default:
        return Icons.toys_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final background = AppColors.softPalette[product.paletteIndex % AppColors.softPalette.length];
    final accent = AppColors.toyPalette[product.paletteIndex % AppColors.toyPalette.length];
    final resolvedWidth = width ?? size;
    final resolvedHeight = height ?? size;

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: resolvedWidth,
        height: resolvedHeight,
        child: product.hasImage
            ? Image.network(
                product.imageUrl!,
                fit: fit,
                width: resolvedWidth,
                height: resolvedHeight,
                errorBuilder: (_, _, _) => _fallback(background, accent, resolvedHeight),
              )
            : _fallback(background, accent, resolvedHeight),
      ),
    );
  }

  Widget _fallback(Color background, Color accent, double height) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [background, Color.lerp(background, Colors.white, 0.55)!],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            right: -height * 0.18,
            bottom: -height * 0.18,
            child: Container(
              width: height * 0.55,
              height: height * 0.55,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Icon(
            iconFor(product.categoryName),
            color: accent,
            size: height * 0.42,
          ),
        ],
      ),
    );
  }
}
