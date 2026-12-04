import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui_feedback.dart';
import '../../models/customer.dart';
import '../../models/product.dart';
import '../../providers/cart_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/sales_provider.dart';
import '../../widgets/app_fields.dart';
import '../../widgets/app_page_header.dart';
import '../../widgets/cart_sheet.dart';
import '../../widgets/loading_skeleton.dart';
import '../../widgets/pos_product_card.dart';
import '../../widgets/app_card.dart';
import '../../widgets/product_order_sheet.dart';
import '../../widgets/state_views.dart';

class PosScreen extends StatefulWidget {
  const PosScreen({super.key});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;
  int? _selectedCategory;
  Customer? _selectedCustomer;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CatalogProvider>().loadProducts(
        reset: true,
        lowStock: false,
      );
      context.read<CatalogProvider>().loadCategories();
      context.read<SalesProvider>().loadCustomers();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300) {
      context.read<CatalogProvider>().loadMoreProducts();
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 420), () {
      context.read<CatalogProvider>().loadProducts(
        search: value.trim(),
        categoryId: _selectedCategory,
        reset: true,
      );
    });
  }

  void _selectCategory(int? id) {
    setState(() => _selectedCategory = id);
    context.read<CatalogProvider>().loadProducts(
      search: _searchController.text.trim(),
      categoryId: id,
      reset: true,
    );
  }

  void _addToCart(Product product, {int quantity = 1}) {
    final error = context.read<CartProvider>().add(product, quantity: quantity);
    if (error != null) {
      UiFeedback.error(context, error);
    } else {
      UiFeedback.success(context, '${product.name} ditambahkan ke keranjang');
    }
  }

  Future<void> _chooseCustomer() async {
    final catalog = context.read<CatalogProvider>();
    final sales = context.read<SalesProvider>();
    if (catalog.products.isEmpty) {
      await catalog.loadProducts(reset: true);
    }
    if (sales.customers.isEmpty) {
      await sales.loadCustomers();
    }

    final searchController = TextEditingController(text: _selectedCustomer?.name ?? '');
    var filtered = sales.customers;
    var createNew = false;

    final selected = await showModalBottomSheet<Customer>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => SizedBox(
          height: MediaQuery.of(context).size.height * 0.7,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.pagePadding,
                  AppSizes.md,
                  AppSizes.pagePadding,
                  0,
                ),
                child: TextField(
                  controller: searchController,
                  decoration: const InputDecoration(
                    hintText: 'Cari nama pembeli...',
                    prefixIcon: Icon(Icons.search_rounded, size: 20),
                  ),
                  onChanged: (value) {
                    final term = value.toLowerCase();
                    setSheetState(() {
                      filtered = sales.customers
                          .where((c) => c.name.toLowerCase().contains(term))
                          .toList();
                    });
                  },
                ),
              ),
              const SizedBox(height: AppSizes.sm),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(AppSizes.pagePadding),
                  itemCount: filtered.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return AppCard(
                        padding: const EdgeInsets.all(AppSizes.md),
                        onTap: () {
                          createNew = true;
                          Navigator.pop(context);
                        },
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.surfaceMuted,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.person_add_rounded, color: AppColors.textSecondary, size: 18),
                            ),
                            const SizedBox(width: AppSizes.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Tambah pembeli baru',
                                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                  ),
                                  Text(
                                    'Masukkan nama saat transaksi',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final customer = filtered[index - 1];
                    return AppCard(
                      padding: const EdgeInsets.all(AppSizes.md),
                      onTap: () => Navigator.pop(context, customer),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.blueSoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.person_rounded, color: AppColors.skyBlue, size: 18),
                          ),
                          const SizedBox(width: AppSizes.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  customer.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                ),
                                if (customer.phone != null && customer.phone!.isNotEmpty)
                                  Text(
                                    customer.phone!,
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
      setState(() => _selectedCustomer = selected);
    } else if (createNew) {
      await _typeCustomerName();
    }
  }

  Future<void> _typeCustomerName() async {
    final controller = TextEditingController(text: _selectedCustomer?.name ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Nama Pembeli', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        content: TextField(
          controller: controller,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            hintText: 'Nama pembeli',
            prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: AppColors.textSecondary)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty && mounted) {
      setState(() => _selectedCustomer = Customer(id: 0, name: result));
    }
  }

  /// Membuka pilihan: pesan langsung tanpa keranjang atau masukkan ke keranjang.
  Future<void> _openProductActions(Product product) async {
    final choice = await ProductOrderSheet.show(context, product);
    if (choice == null || !mounted) return;

    if (choice.direct) {
      context.push(
        '/checkout/direct?productId=${product.id}&quantity=${choice.quantity}${_customerQuery()}',
      );
      return;
    }

    _addToCart(product, quantity: choice.quantity);
  }

  void _openCart() {
    CartSheet.show(
      context,
      onCheckout: () => context.push('/checkout${_customerQuery()}'),
    );
  }

  /// Query pembeli agar pilihan di halaman kasir ikut ke halaman pembayaran.
  String _customerQuery() {
    final customer = _selectedCustomer;
    if (customer == null) return '';
    final name = Uri.encodeQueryComponent(customer.name);
    final id = customer.id > 0 ? '&customerId=${customer.id}' : '';
    return '?customerName=$name$id';
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    final cart = context.watch<CartProvider>();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1320),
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
                    eyebrow: 'Transaksi penjualan',
                    title: 'Kasir',
                    subtitle: 'Pilih mainan lalu proses pembayaran',
                    actions: [
                      _CustomerChip(
                        customer: _selectedCustomer,
                        onTap: () => _selectedCustomer == null ? _typeCustomerName() : _chooseCustomer(),
                      ),
                      const SizedBox(width: AppSizes.sm),
                      AppIconButton(
                        icon: Icons.receipt_long_rounded,
                        tooltip: 'Riwayat penjualan',
                        onPressed: () => context.push('/sales-history'),
                      ),
                      const SizedBox(width: AppSizes.sm),
                      AppIconButton(
                        icon: Icons.print_rounded,
                        tooltip: 'Cetak ulang nota',
                        onPressed: () => context.push('/sales-history?printable=true'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.lg),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.pagePadding,
                  ),
                  child: AppSearchField(
                    controller: _searchController,
                    hintText: 'Cari nama produk atau SKU...',
                    onChanged: _onSearchChanged,
                  ),
                ),
                const SizedBox(height: AppSizes.md),
                AppFilterChipBar(
                  children: [
                    AppFilterChip(
                      label: 'Semua',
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
                Expanded(child: _buildProducts(catalog)),
                if (cart.isNotEmpty) _CartBar(cart: cart, onOpen: _openCart),
              if (_selectedCustomer != null)
                Container(
                  margin: const EdgeInsets.fromLTRB(
                    AppSizes.pagePadding,
                    0,
                    AppSizes.pagePadding,
                    AppSizes.md,
                  ),
                  child: AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.md,
                      vertical: AppSizes.sm,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.person_rounded, color: AppColors.skyBlue, size: 18),
                        const SizedBox(width: AppSizes.sm),
                        Expanded(
                          child: Text(
                            _selectedCustomer!.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() => _selectedCustomer = null);
                          },
                          style: TextButton.styleFrom(
                            minimumSize: const Size(0, 36),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Ganti',
                            style: TextStyle(fontSize: 11.5, color: AppColors.navy),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildProducts(CatalogProvider catalog) {
    if (catalog.loading && catalog.products.isEmpty) {
      return const _PosGridSkeleton();
    }

    if (catalog.products.isEmpty) {
      if (catalog.error != null) {
        return ErrorView(
          message: catalog.error!,
          onRetry: () => catalog.loadProducts(reset: true),
        );
      }
      return EmptyState(
        title: 'Produk tidak ditemukan',
        message: 'Coba kata kunci lain atau pilih kategori yang berbeda.',
        icon: Icons.search_off_rounded,
        actionLabel: 'Reset pencarian',
        onAction: () {
          _searchController.clear();
          _selectCategory(null);
        },
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = AppSizes.pagePadding * 2;
        final columns = _columnsFor(constraints.maxWidth);
        const spacing = 10.0;
        final available = constraints.maxWidth - horizontalPadding;
        final cardWidth = (available - spacing * (columns - 1)) / columns;
        final extent = ((cardWidth - 14) / 1.12 + 102).clamp(214.0, 300.0);

        return RefreshIndicator(
          color: AppColors.navy,
          onRefresh: () => catalog.loadProducts(reset: true),
          child: GridView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(
              AppSizes.pagePadding,
              AppSizes.sm,
              AppSizes.pagePadding,
              AppSizes.lg,
            ),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: spacing,
              crossAxisSpacing: spacing,
              mainAxisExtent: extent,
            ),
            itemCount: catalog.products.length + (catalog.loadingMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (index >= catalog.products.length) {
                return const Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppColors.navy,
                    ),
                  ),
                );
              }

              final product = catalog.products[index];
              return PosProductCard(
                product: product,
                index: index,
                onAdd: () => _addToCart(product),
                onTap: () => _openProductActions(product),
              );
            },
          ),
        );
      },
    );
  }

  int _columnsFor(double width) {
    if (width < 480) return 2;
    if (width < 820) return 3;
    if (width < 1120) return 4;
    return 5;
  }
}

class _CartBar extends StatelessWidget {
  const _CartBar({required this.cart, required this.onOpen});

  final CartProvider cart;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSizes.pagePadding,
        AppSizes.sm,
        AppSizes.pagePadding,
        AppSizes.md,
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
      decoration: BoxDecoration(
        gradient: AppColors.navyGradient,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        boxShadow: AppColors.floatingShadow,
      ),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.shopping_bag_rounded,
                  color: Colors.white,
                  size: 21,
                ),
              ),
              Positioned(
                right: -5,
                top: -5,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  constraints: const BoxConstraints(minWidth: 17),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${cart.totalQuantity}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Total keranjang',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: Color(0xFFB9C4D6),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  Formatters.rupiah(cart.subtotal),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '${cart.itemCount} jenis · ${cart.totalQuantity} item',
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFFB9C4D6),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.sm),
          FilledButton(
            onPressed: onOpen,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 46),
              padding: const EdgeInsets.symmetric(horizontal: 18),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Keranjang'),
                SizedBox(width: 4),
                Icon(Icons.arrow_forward_rounded, size: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomerChip extends StatelessWidget {
  const _CustomerChip({required this.customer, required this.onTap});

  final Customer? customer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: customer != null ? AppColors.blueSoft : Colors.white,
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            border: Border.all(
              color: customer != null ? AppColors.skyBlue : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                customer != null ? Icons.person_rounded : Icons.person_add_rounded,
                size: 16,
                color: customer != null ? AppColors.skyBlue : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                customer != null
                    ? customer!.name
                    : 'Pembeli',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: customer != null ? AppColors.navy : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.arrow_drop_down_rounded,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PosGridSkeleton extends StatelessWidget {
  const _PosGridSkeleton();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 480
            ? 2
            : constraints.maxWidth < 820
            ? 3
            : constraints.maxWidth < 1120
            ? 4
            : 5;

        return Shimmer(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.pagePadding,
              AppSizes.sm,
              AppSizes.pagePadding,
              AppSizes.lg,
            ),
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.74,
            ),
            itemCount: columns * 3,
            itemBuilder: (context, index) => const DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.all(
                  Radius.circular(AppSizes.radiusLg),
                ),
              ),
              child: Padding(
                padding: EdgeInsets.all(7),
                child: Column(
                  children: [
                    Expanded(
                      child: SkeletonBox(height: double.infinity, radius: 13),
                    ),
                    SizedBox(height: 10),
                    SkeletonBox(width: 90, height: 11),
                    SizedBox(height: 6),
                    SkeletonBox(width: 60, height: 9),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
