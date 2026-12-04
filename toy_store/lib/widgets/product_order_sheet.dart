import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_sizes.dart';
import '../core/utils/formatters.dart';
import '../models/product.dart';
import 'product_visual.dart';

/// Pilihan aksi setelah produk dipilih di halaman kasir.
class ProductOrderChoice {
  const ProductOrderChoice({required this.quantity, required this.direct});

  final int quantity;

  /// `true` = pesan langsung ke pembayaran, `false` = masukkan ke keranjang.
  final bool direct;
}

/// Sheet ringkas untuk memilih jumlah lalu menentukan produk dipesan langsung
/// atau dimasukkan ke keranjang.
class ProductOrderSheet extends StatefulWidget {
  const ProductOrderSheet({super.key, required this.product});

  final Product product;

  static Future<ProductOrderChoice?> show(
    BuildContext context,
    Product product,
  ) {
    return showModalBottomSheet<ProductOrderChoice>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      barrierColor: AppColors.navy.withValues(alpha: 0.35),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => ProductOrderSheet(product: product),
    );
  }

  @override
  State<ProductOrderSheet> createState() => _ProductOrderSheetState();
}

class _ProductOrderSheetState extends State<ProductOrderSheet> {
  int _quantity = 1;

  int get _maxQuantity => widget.product.stock <= 0 ? 1 : widget.product.stock;

  double get _subtotal => widget.product.sellingPrice * _quantity;

  void _changeQuantity(int delta) {
    final next = _quantity + delta;
    if (next < 1 || next > _maxQuantity) return;
    setState(() => _quantity = next);
  }

  void _choose({required bool direct}) {
    Navigator.of(context)
        .pop(ProductOrderChoice(quantity: _quantity, direct: direct));
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.pagePadding,
            AppSizes.sm,
            AppSizes.pagePadding,
            AppSizes.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: AppSizes.lg),
              Row(
                children: [
                  ProductVisual(product: product, size: 58, radius: 14),
                  const SizedBox(width: AppSizes.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${product.sku} · stok ${product.stock} pcs',
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          Formatters.rupiah(product.sellingPrice),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.lg),
              Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.md,
                  AppSizes.sm,
                  AppSizes.sm,
                  AppSizes.sm,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Jumlah',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        _QuantityStepper(
                          quantity: _quantity,
                          canDecrease: _quantity > 1,
                          canIncrease: _quantity < _maxQuantity,
                          onMinus: () => _changeQuantity(-1),
                          onPlus: () => _changeQuantity(1),
                        ),
                      ],
                    ),
                    const Divider(height: AppSizes.lg),
                    Row(
                      children: [
                        const Text(
                          'Subtotal',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          Formatters.rupiah(_subtotal),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                            color: AppColors.navy,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSizes.lg),
              FilledButton.icon(
                onPressed: () => _choose(direct: true),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navy,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(50),
                ),
                icon: const Icon(Icons.bolt_rounded, size: 18),
                label: const Text('Pesan langsung'),
              ),
              const SizedBox(height: AppSizes.sm),
              OutlinedButton.icon(
                onPressed: () => _choose(direct: false),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  side: const BorderSide(color: AppColors.border),
                ),
                icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                label: const Text('Tambah ke keranjang'),
              ),
              const SizedBox(height: AppSizes.sm),
              const Text(
                'Pesan langsung membuka pembayaran untuk produk ini saja, tanpa mengubah isi keranjang.',
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.35,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.quantity,
    required this.canDecrease,
    required this.canIncrease,
    required this.onMinus,
    required this.onPlus,
  });

  final int quantity;
  final bool canDecrease;
  final bool canIncrease;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _button(Icons.remove_rounded, canDecrease ? onMinus : null),
          SizedBox(
            width: 30,
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.navy,
              ),
            ),
          ),
          _button(Icons.add_rounded, canIncrease ? onPlus : null),
        ],
      ),
    );
  }

  Widget _button(IconData icon, VoidCallback? onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Padding(
        padding: const EdgeInsets.all(7),
        child: Icon(
          icon,
          size: 16,
          color: onTap == null
              ? AppColors.textSecondary.withValues(alpha: 0.4)
              : AppColors.navy,
        ),
      ),
    );
  }
}
