import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/ui_feedback.dart';
import '../../models/product.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/stock_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_fields.dart';
import '../../widgets/product_visual.dart';
import '../../widgets/section_header.dart';

class StockMovementScreen extends StatefulWidget {
  const StockMovementScreen({super.key});

  @override
  State<StockMovementScreen> createState() => _StockMovementScreenState();
}

class _StockMovementScreenState extends State<StockMovementScreen> {
  final _quantityController = TextEditingController();
  final _reasonController = TextEditingController();

  Product? _product;
  String _type = 'in';
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepare());
  }

  Future<void> _prepare() async {
    final catalog = context.read<CatalogProvider>();
    final query = GoRouterState.of(context).uri.queryParameters;

    if (catalog.products.isEmpty) {
      await catalog.loadProducts(reset: true);
    }

    if (!mounted) return;

    final productId = int.tryParse(query['productId'] ?? '');
    final type = query['type'];

    setState(() {
      if (productId != null) _product = catalog.productById(productId);
      if (type == 'in' || type == 'out' || type == 'adjustment') _type = type!;
    });
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _pickProduct() async {
    final catalog = context.read<CatalogProvider>();
    final searchController = TextEditingController();
    var filtered = catalog.products;

    final selected = await showModalBottomSheet<Product>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => SizedBox(
          height: MediaQuery.of(context).size.height * 0.75,
          child: Column(
            children: [
              const SizedBox(height: AppSizes.md),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
                child: TextField(
                  controller: searchController,
                  decoration: const InputDecoration(
                    hintText: 'Cari produk...',
                    prefixIcon: Icon(Icons.search_rounded, size: 20),
                  ),
                  onChanged: (value) {
                    final term = value.toLowerCase();
                    setSheetState(() {
                      filtered = catalog.products
                          .where((p) => p.name.toLowerCase().contains(term) || p.sku.toLowerCase().contains(term))
                          .toList();
                    });
                  },
                ),
              ),
              const SizedBox(height: AppSizes.sm),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(AppSizes.pagePadding),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
                  itemBuilder: (context, index) {
                    final product = filtered[index];
                    return AppCard(
                      padding: const EdgeInsets.all(AppSizes.md),
                      onTap: () => Navigator.pop(context, product),
                      child: Row(
                        children: [
                          ProductVisual(product: product, size: 44),
                          const SizedBox(width: AppSizes.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                ),
                                Text(
                                  '${product.sku} · stok ${product.stock}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (selected != null) {
      setState(() => _product = selected);
    }
  }

  Future<void> _submit() async {
    if (_product == null) {
      UiFeedback.error(context, 'Pilih produk terlebih dahulu.');
      return;
    }

    final quantity = int.tryParse(_quantityController.text);
    if (quantity == null || quantity < 0) {
      UiFeedback.error(context, 'Jumlah tidak valid.');
      return;
    }

    if (_type != 'adjustment' && quantity < 1) {
      UiFeedback.error(context, 'Jumlah minimal 1.');
      return;
    }

    if (_type != 'in' && _reasonController.text.trim().isEmpty) {
      UiFeedback.error(context, 'Alasan wajib diisi untuk stok keluar atau penyesuaian.');
      return;
    }

    setState(() => _submitting = true);

    try {
      await context.read<StockProvider>().record(
            productId: _product!.id,
            type: _type,
            quantity: quantity,
            reason: _reasonController.text.trim().isEmpty ? null : _reasonController.text.trim(),
          );

      if (!mounted) return;
      await context.read<CatalogProvider>().loadProducts(reset: true);
      if (!mounted) return;
      UiFeedback.success(context, 'Pergerakan stok berhasil dicatat.');
      context.pop();
    } catch (error) {
      if (!mounted) return;
      UiFeedback.error(context, '$error');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String get _quantityLabel {
    switch (_type) {
      case 'out':
        return 'Jumlah keluar';
      case 'adjustment':
        return 'Stok akhir (hasil opname)';
      default:
        return 'Jumlah masuk';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pergerakan Stok')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 0, AppSizes.pagePadding, AppSizes.xxl),
        children: [
          AppCard(
            onTap: _pickProduct,
            child: _product == null
                ? const Row(
                    children: [
                      Icon(Icons.search_rounded, color: AppColors.textSecondary),
                      SizedBox(width: AppSizes.md),
                      Text('Pilih produk', style: TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  )
                : Row(
                    children: [
                      ProductVisual(product: _product!, size: 48),
                      const SizedBox(width: AppSizes.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _product!.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                            Text(
                              '${_product!.sku} · stok saat ini ${_product!.stock}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.unfold_more_rounded, color: AppColors.textSecondary, size: 18),
                    ],
                  ),
          ),
          const SizedBox(height: AppSizes.lg),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader(title: 'Jenis pergerakan'),
                const SizedBox(height: AppSizes.md),
                Row(
                  children: [
                    _typeChip('in', 'Masuk', Icons.south_west_rounded, AppColors.toyGreen),
                    const SizedBox(width: AppSizes.sm),
                    _typeChip('out', 'Keluar', Icons.north_east_rounded, AppColors.coralRed),
                    const SizedBox(width: AppSizes.sm),
                    _typeChip('adjustment', 'Opname', Icons.tune_rounded, AppColors.skyBlue),
                  ],
                ),
                const SizedBox(height: AppSizes.lg),
                TextField(
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: _quantityLabel),
                ),
                if (_product != null) ...[
                  const SizedBox(height: AppSizes.sm),
                  Text(
                    _type == 'adjustment'
                        ? 'Stok akan diset menjadi nilai di atas (sebelumnya ${_product!.stock}).'
                        : 'Stok setelah transaksi: ${_product!.stock + (int.tryParse(_quantityController.text) ?? 0) * (_type == 'in' ? 1 : -1)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: AppSizes.lg),
                if (_type == 'out') ...[
                  const SectionHeader(title: 'Alasan keluar (pilih cepat)'),
                  const SizedBox(height: AppSizes.sm),
                  AppFilterChipBar(
                    padding: EdgeInsets.zero,
                    children: [
                      for (final reason in const ['Rusak', 'Expired', 'Diberikan', 'Hilang'])
                        AppFilterChip(
                          label: reason,
                          selected: _reasonController.text == reason,
                          onTap: () => setState(() => _reasonController.text = reason),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.md),
                ],
                TextField(
                  controller: _reasonController,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: _type == 'in' ? 'Catatan (opsional)' : 'Alasan',
                    hintText: _type == 'out' ? 'Contoh: barang rusak / hilang' : 'Contoh: restock dari distributor',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.xl),
          FilledButton.icon(
            onPressed: _submitting ? null : _submit,
            icon: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.textPrimary),
                  )
                : const Icon(Icons.save_rounded, size: 18),
            label: Text(_submitting ? 'Menyimpan...' : 'Simpan Pergerakan Stok'),
          ),
          const SizedBox(height: AppSizes.md),
          Text(
            'Setiap perubahan stok dicatat lengkap dengan produk, jumlah, jenis, alasan, pengguna, dan waktu.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _typeChip(String value, String label, IconData icon, Color color) {
    final selected = _type == value;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _type = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: AppSizes.md),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.14) : Colors.white,
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            border: Border.all(color: selected ? color : AppColors.border),
          ),
          child: Column(
            children: [
              Icon(icon, color: selected ? color : AppColors.textSecondary, size: 18),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: selected ? AppColors.textPrimary : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
