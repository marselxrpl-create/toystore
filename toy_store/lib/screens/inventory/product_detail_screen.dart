import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui_feedback.dart';
import '../../models/product.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/info_row.dart';
import '../../widgets/product_visual.dart';
import '../../widgets/section_header.dart';
import '../../widgets/state_views.dart';
import '../../widgets/stock_badge.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.productId});

  final int productId;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  Product? _product;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    try {
      final catalog = context.read<CatalogProvider>();
      final product = catalog.productById(widget.productId) ?? await catalog.fetchProduct(widget.productId);
      if (!mounted) return;
      setState(() {
        _product = product;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      UiFeedback.error(context, 'Gagal memuat produk: $error');
    }
  }

  Future<void> _delete() async {
    final confirmed = await UiFeedback.confirm(
      context,
      title: 'Hapus produk?',
      message: 'Produk yang sudah memiliki transaksi tidak dapat dihapus, hanya bisa dinonaktifkan.',
      confirmLabel: 'Hapus',
      destructive: true,
    );

    if (!confirmed || !mounted) return;

    try {
      await context.read<CatalogProvider>().deleteProduct(widget.productId);
      if (!mounted) return;
      UiFeedback.success(context, 'Produk berhasil dihapus.');
      context.pop();
    } catch (error) {
      if (!mounted) return;
      UiFeedback.error(context, '$error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final product = _product;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Produk'),
        actions: [
          if (product != null && !auth.isOwner)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') context.push('/inventory/${product.id}/edit');
                if (value == 'delete') _delete();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit produk')),
                PopupMenuItem(value: 'delete', child: Text('Hapus produk')),
              ],
            ),
        ],
      ),
      body: _loading
          ? const LoadingView(message: 'Memuat detail produk...')
          : product == null
              ? ErrorView(message: 'Produk tidak ditemukan.', onRetry: _load)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 0, AppSizes.pagePadding, AppSizes.xxl),
                  children: [
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ProductVisual(product: product, size: 96, radius: 22),
                              const SizedBox(width: AppSizes.lg),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(product.name, style: Theme.of(context).textTheme.titleLarge),
                                    const SizedBox(height: 2),
                                    Text('SKU ${product.sku}', style: Theme.of(context).textTheme.bodySmall),
                                    const SizedBox(height: AppSizes.sm),
                                    StockBadge(stock: product.stock, minStock: product.minStock),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: AppSizes.xxl),
                          InfoRow(label: 'Kategori', value: product.categoryName ?? '-'),
                          InfoRow(label: 'Harga beli', value: Formatters.rupiah(product.purchasePrice)),
                          InfoRow(label: 'Harga jual', value: Formatters.rupiah(product.sellingPrice)),
                          InfoRow(
                            label: 'Margin per item',
                            value: Formatters.rupiah(product.sellingPrice - product.purchasePrice),
                            valueColor: AppColors.toyGreen,
                          ),
                          InfoRow(label: 'Stok saat ini', value: '${product.stock} pcs'),
                          InfoRow(label: 'Stok minimum', value: '${product.minStock} pcs'),
                          InfoRow(label: 'Status', value: product.isActive ? 'Aktif' : 'Nonaktif'),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSizes.lg),
                    if (!auth.isOwner)
                      AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SectionHeader(
                            title: 'Perubahan stok',
                            subtitle: 'Setiap perubahan selalu tercatat pada riwayat stok',
                          ),
                          const SizedBox(height: AppSizes.md),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => context.push('/stock/movement?productId=${product.id}&type=in'),
                                  icon: const Icon(Icons.add_chart_rounded, size: 18, color: AppColors.toyGreen),
                                  label: const Text('Stok masuk'),
                                ),
                              ),
                              const SizedBox(width: AppSizes.sm),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => context.push('/stock/movement?productId=${product.id}&type=out'),
                                  icon: const Icon(Icons.trending_down_rounded, size: 18, color: AppColors.coralRed),
                                  label: const Text('Stok keluar'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSizes.sm),
                          SizedBox(
                            width: double.infinity,
                            child: TextButton.icon(
                              onPressed: () => context.go('/stock/history?productId=${product.id}'),
                              icon: const Icon(Icons.history_rounded, size: 18),
                              label: const Text('Lihat riwayat stok produk'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSizes.lg),
                    if (!auth.isOwner)
                      FilledButton.icon(
                        onPressed: () => context.push('/inventory/${product.id}/edit'),
                        icon: const Icon(Icons.edit_rounded, size: 18),
                        label: const Text('Edit Produk'),
                      ),
                  ],
                ),
    );
  }
}
