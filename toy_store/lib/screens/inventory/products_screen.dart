import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/ui_feedback.dart';
import '../../models/product.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../widgets/app_fields.dart';
import '../../widgets/app_page_header.dart';
import '../../widgets/loading_skeleton.dart';
import '../../widgets/product_tile.dart';
import '../../widgets/state_views.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;
  bool _lowStockOnly = false;
  int? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 250) {
        context.read<CatalogProvider>().loadMoreProducts();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CatalogProvider>().loadProducts(reset: true, lowStock: false);
      context.read<CatalogProvider>().loadCategories();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _reload() {
    context.read<CatalogProvider>().loadProducts(
          search: _searchController.text.trim(),
          categoryId: _selectedCategory,
          lowStock: _lowStockOnly,
          reset: true,
        );
  }

  void _search(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _reload);
  }

  void _toggleLowStock(bool value) {
    setState(() => _lowStockOnly = value);
    _reload();
  }

  void _selectCategory(int? id) {
    setState(() => _selectedCategory = id);
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    final auth = context.watch<AuthProvider>();
    final canEdit = auth.isAdmin;

    return Scaffold(
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/inventory/new'),
              elevation: 2,
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text(
                'Produk',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            )
          : null,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSizes.pagePadding,
                    AppSizes.md,
                    AppSizes.pagePadding,
                    0,
                  ),
                  child: AppPageHeader(
                    eyebrow: 'Persediaan',
                    title: 'Manajemen Stok',
                    subtitle: '${catalog.products.length} produk dimuat',
                    actions: [
                      PopupMenuButton<String>(
                        offset: const Offset(0, 46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                        ),
                        onSelected: (value) {
                          if (value == 'categories') context.go('/categories');
                          if (value == 'movement') context.push('/stock/movement');
                          if (value == 'history') context.go('/stock/history');
                          if (value == 'suppliers') context.go('/suppliers');
                        },
                        itemBuilder: (context) => [
                          if (canEdit)
                            const PopupMenuItem(value: 'movement', child: Text('Stok masuk / keluar')),
                          const PopupMenuItem(value: 'history', child: Text('Riwayat stok')),
                          const PopupMenuItem(value: 'categories', child: Text('Data kategori')),
                          const PopupMenuItem(value: 'suppliers', child: Text('Data distributor')),
                        ],
                        child: const AppIconButton(
                          icon: Icons.more_horiz_rounded,
                          onPressed: null,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.lg),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
                  child: AppSearchField(
                    controller: _searchController,
                    hintText: 'Cari nama atau SKU...',
                    onChanged: _search,
                  ),
                ),
                const SizedBox(height: AppSizes.md),
                AppFilterChipBar(
                  padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
                  children: [
                    AppFilterChip(
                      label: 'Semua produk',
                      selected: !_lowStockOnly && _selectedCategory == null,
                      onTap: () {
                        setState(() => _lowStockOnly = false);
                        _selectCategory(null);
                      },
                    ),
                    AppFilterChip(
                      label: 'Stok menipis',
                      icon: Icons.warning_amber_rounded,
                      selected: _lowStockOnly,
                      onTap: () => _toggleLowStock(!_lowStockOnly),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.sm),
                if (catalog.categories.isNotEmpty)
                  AppFilterChipBar(
                    padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
                    children: [
                      AppFilterChip(
                        label: 'Semua kategori',
                        selected: _selectedCategory == null,
                        onTap: () => _selectCategory(null),
                      ),
                      for (final category in catalog.categories)
                        AppFilterChip(
                          label: category.name,
                          selected: _selectedCategory == category.id,
                          onTap: () => _selectCategory(category.id),
                        ),
                    ],
                  ),
                const SizedBox(height: AppSizes.sm),
                Expanded(
                  child: _buildProductList(catalog),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProductList(CatalogProvider catalog) {
    if (catalog.loading && catalog.products.isEmpty) {
      return const _ProductsSkeleton();
    }

    if (catalog.products.isEmpty) {
      if (catalog.error != null) {
        return ErrorView(message: catalog.error!, onRetry: _reload);
      }
      return EmptyState(
        title: 'Belum ada produk',
        message: _lowStockOnly || _selectedCategory != null
            ? 'Tidak ada produk yang cocok dengan filter ini.'
            : 'Tambahkan produk pertama untuk mulai berjualan.',
        icon: Icons.inventory_2_outlined,
        actionLabel: context.read<AuthProvider>().isAdmin ? 'Tambah produk' : null,
        onAction: context.read<AuthProvider>().isAdmin
            ? () => context.push('/inventory/new')
            : null,
      );
    }

    return RefreshIndicator(
      color: AppColors.navy,
      onRefresh: () => catalog.loadProducts(reset: true),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 860;

          if (wide) {
            return GridView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(
                AppSizes.pagePadding,
                AppSizes.sm,
                AppSizes.pagePadding,
                110,
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: AppSizes.sm,
                crossAxisSpacing: AppSizes.sm,
                mainAxisExtent: 102,
              ),
              itemCount: catalog.products.length,
              itemBuilder: (context, index) => _buildTile(catalog.products[index]),
            );
          }
          return ListView.separated(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(
              AppSizes.pagePadding,
              AppSizes.sm,
              AppSizes.pagePadding,
              110,
            ),
            itemCount: catalog.products.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
            itemBuilder: (context, index) => _buildTile(catalog.products[index]),
          );
        },
      ),
    );
  }

  Widget _buildTile(Product product) {
    final canEdit = context.read<AuthProvider>().isAdmin;

    return ProductTile(
      product: product,
      onTap: () => context.push('/inventory/${product.id}'),
      trailing: canEdit
          ? PopupMenuButton<String>(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              ),
              onSelected: (value) {
                if (value == 'edit') context.push('/inventory/${product.id}/edit');
                if (value == 'delete') _delete(product);
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit produk')),
                PopupMenuItem(value: 'delete', child: Text('Hapus produk')),
              ],
              icon: const Icon(
                Icons.more_vert_rounded,
                size: 18,
                color: AppColors.textSecondary,
              ),
            )
          : null,
    );
  }

  Future<void> _delete(Product product) async {
    final confirmed = await UiFeedback.confirm(
      context,
      title: 'Hapus produk?',
      message:
          'Produk yang sudah memiliki transaksi tidak dapat dihapus, hanya bisa dinonaktifkan.',
      confirmLabel: 'Hapus',
      destructive: true,
    );

    if (!confirmed || !mounted) return;

    try {
      await context.read<CatalogProvider>().deleteProduct(product.id);
      if (!mounted) return;
      UiFeedback.success(context, 'Produk berhasil dihapus.');
      _reload();
    } catch (error) {
      if (!mounted) return;
      UiFeedback.error(context, '$error');
    }
  }
}

class _ProductsSkeleton extends StatelessWidget {
  const _ProductsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.pagePadding,
          AppSizes.sm,
          AppSizes.pagePadding,
          AppSizes.lg,
        ),
        itemCount: 6,
        separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
        itemBuilder: (context, index) => Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppSizes.radiusLg),
            border: Border.all(color: AppColors.border),
          ),
          child: const Row(
            children: [
              SkeletonBox(width: 62, height: 62, radius: 14),
              SizedBox(width: AppSizes.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 150, height: 12),
                    SizedBox(height: 7),
                    SkeletonBox(width: 90, height: 9),
                    SizedBox(height: 9),
                    SkeletonBox(width: 110, height: 11),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}