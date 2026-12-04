import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_sizes.dart';
import '../core/utils/formatters.dart';
import '../core/utils/ui_feedback.dart';
import '../providers/cart_provider.dart';
import 'app_card.dart';
import 'product_visual.dart';

class CartSheet extends StatelessWidget {
  const CartSheet({super.key, required this.onCheckout});

  final VoidCallback onCheckout;

  static Future<void> show(BuildContext context, {required VoidCallback onCheckout}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      barrierColor: AppColors.navy.withValues(alpha: 0.35),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<CartProvider>(),
        child: CartSheet(onCheckout: onCheckout),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final height = MediaQuery.of(context).size.height;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: height * 0.74,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSizes.pagePadding,
                    AppSizes.sm,
                    AppSizes.md,
                    AppSizes.sm,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Keranjang',
                                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 19),
                                ),
                                const SizedBox(width: AppSizes.sm),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.yellowSoft,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '${cart.totalQuantity} item',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${cart.itemCount} jenis produk dipilih',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (cart.isNotEmpty)
                        TextButton.icon(
                          onPressed: () async {
                            final confirmed = await UiFeedback.confirm(
                              context,
                              title: 'Kosongkan keranjang?',
                              message: 'Semua produk yang dipilih akan dihapus.',
                              confirmLabel: 'Kosongkan',
                              destructive: true,
                            );
                            if (confirmed && context.mounted) {
                              context.read<CartProvider>().clear();
                            }
                          },
                          icon: const Icon(Icons.delete_outline_rounded, size: 15),
                          label: const Text('Kosongkan'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.coralRed,
                            textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                          ),
                        ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded, size: 19),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: AppColors.border),
                          minimumSize: const Size(38, 38),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: cart.isEmpty
                      ? const _EmptyCart()
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppSizes.pagePadding,
                            AppSizes.sm,
                            AppSizes.pagePadding,
                            AppSizes.lg,
                          ),
                          itemCount: cart.items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
                          itemBuilder: (context, index) {
                            final item = cart.items[index];
                            return AppCard(
                              padding: const EdgeInsets.all(10),
                              shadow: false,
                              child: Row(
                                children: [
                                  ProductVisual(product: item.product, size: 50, radius: 12),
                                  const SizedBox(width: AppSizes.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.product.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13,
                                            letterSpacing: -0.1,
                                          ),
                                        ),
                                        const SizedBox(height: 1),
                                        Text(
                                          Formatters.rupiah(item.product.sellingPrice),
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          Formatters.rupiah(item.subtotal),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12.5,
                                            letterSpacing: -0.2,
                                            color: AppColors.navy,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  _QuantityControl(
                                    quantity: item.quantity,
                                    onMinus: () => context.read<CartProvider>().decrement(item.product.id),
                                    onPlus: () => context.read<CartProvider>().increment(item.product.id),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                _CartSummary(
                  cart: cart,
                  onCheckout: () {
                    Navigator.of(context).pop();
                    onCheckout();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CartSummary extends StatelessWidget {
  const _CartSummary({required this.cart, required this.onCheckout});

  final CartProvider cart;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, AppSizes.lg, AppSizes.pagePadding, AppSizes.md),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Row(
              children: [
                const Text(
                  'Subtotal',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const Spacer(),
                Text(
                  Formatters.rupiah(cart.subtotal),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Padding(
                  padding: EdgeInsets.only(bottom: 4),
                  child: Text(
                    'Total pembayaran',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSizes.md),
                Expanded(
                  child: Text(
                    Formatters.rupiah(cart.subtotal),
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.8,
                      color: AppColors.navy,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.md),
            FilledButton(
              onPressed: cart.isEmpty ? null : onCheckout,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.navy,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(52),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Lanjut ke pembayaran'),
                  SizedBox(width: 6),
                  Icon(Icons.arrow_forward_rounded, size: 17),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 74,
              height: 74,
              decoration: BoxDecoration(
                color: AppColors.yellowSoft,
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(Icons.shopping_cart_outlined, size: 32, color: AppColors.primaryDark),
            ),
            const SizedBox(height: AppSizes.lg),
            const Text(
              'Keranjang masih kosong',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Pilih produk mainan untuk memulai transaksi.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _QuantityControl extends StatelessWidget {
  const _QuantityControl({required this.quantity, required this.onMinus, required this.onPlus});

  final int quantity;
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
        children: [
          _button(Icons.remove_rounded, onMinus),
          SizedBox(
            width: 24,
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
          _button(Icons.add_rounded, onPlus),
        ],
      ),
    );
  }

  Widget _button(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: 15, color: AppColors.navy),
      ),
    );
  }
}
