import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/services/api_client.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui_feedback.dart';
import '../../models/customer.dart';
import '../../models/product.dart';
import '../../providers/cart_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/sales_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_fields.dart';
import '../../widgets/app_page_header.dart';
import '../../widgets/info_row.dart';
import '../../widgets/product_visual.dart';
import '../../widgets/state_views.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({
    super.key,
    this.directProductId,
    this.directQuantity,
    this.customerId,
    this.customerName,
  });

  /// Diisi saat kasir memilih "Pesan langsung" dari halaman kasir.
  final int? directProductId;
  final int? directQuantity;

  /// Pembeli yang sudah dipilih di halaman kasir.
  final int? customerId;
  final String? customerName;

  bool get isDirect => directProductId != null;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _discountController = TextEditingController();
  final _paidController = TextEditingController();
  final _customerNameController = TextEditingController();

  String _paymentMethod = 'cash';
  bool _submitting = false;

  Customer? _customer;
  Product? _directProduct;
  int _directQuantity = 1;
  bool _loadingDirect = false;
  String? _directError;

  @override
  void initState() {
    super.initState();
    final customerName = widget.customerName?.trim() ?? '';
    if (customerName.isNotEmpty) {
      _customer = Customer(id: widget.customerId ?? 0, name: customerName);
    }
    if (widget.isDirect) {
      _loadingDirect = true;
      _directQuantity = widget.directQuantity ?? 1;
      if (_directQuantity < 1) _directQuantity = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadDirectProduct());
    }
  }

  Future<void> _loadDirectProduct() async {
    final id = widget.directProductId;
    if (id == null) return;

    setState(() {
      _loadingDirect = true;
      _directError = null;
    });

    try {
      final catalog = context.read<CatalogProvider>();
      final product = catalog.productById(id) ?? await catalog.fetchProduct(id);
      if (!mounted) return;
      setState(() {
        _directProduct = product;
        _directQuantity = _clampQuantity(_directQuantity, product.stock);
        _loadingDirect = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingDirect = false;
        _directError = '$error';
      });
    }
  }

  int _clampQuantity(int quantity, int stock) {
    final max = stock <= 0 ? 1 : stock;
    if (quantity < 1) return 1;
    return quantity > max ? max : quantity;
  }

  /// Item yang dibayar: satu produk pada mode pesan langsung, atau isi keranjang.
  List<CartItem> _items(CartProvider cart) {
    final product = _directProduct;
    if (widget.isDirect && product != null) {
      return [CartItem(product: product, quantity: _directQuantity)];
    }
    return cart.items;
  }

  double _subtotal(List<CartItem> items) =>
      items.fold(0, (sum, item) => sum + item.subtotal);

  int _totalQuantity(List<CartItem> items) =>
      items.fold(0, (sum, item) => sum + item.quantity);

  @override
  void dispose() {
    _discountController.dispose();
    _paidController.dispose();
    _customerNameController.dispose();
    super.dispose();
  }

  double get _discount =>
      double.tryParse(_discountController.text.replaceAll('.', '')) ?? 0;

  double get _paid {
    final parsed = double.tryParse(_paidController.text.replaceAll('.', ''));
    if (parsed == null || parsed <= 0) return 0;
    return parsed;
  }

  Future<void> _chooseCustomer() async {
    final sales = context.read<SalesProvider>();
    if (sales.customers.isEmpty) {
      await sales.loadCustomers();
    }

    final searchController = TextEditingController(text: _customer?.name ?? '');
    var filtered = sales.customers;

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
                        onTap: () => Navigator.pop(context, null),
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
                                    'Hilangkan pilihan',
                                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                  ),
                                  Text(
                                    'Biarkan nama pembeli kosong',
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
      setState(() => _customer = selected);
    } else {
      setState(() => _customer = null);
    }
  }

  Future<void> _saveTypedCustomer() async {
    final name = _customerNameController.text.trim();
    if (name.isEmpty) return;

    setState(() => _customer = Customer(id: 0, name: name));
  }

  Future<void> _submit(List<CartItem> items) async {
    if (items.isEmpty || _submitting) return;

    final cart = context.read<CartProvider>();
    final subtotal = _subtotal(items);
    final total = subtotal - _discount < 0 ? 0.0 : subtotal - _discount;

    if (_discount > subtotal) {
      UiFeedback.error(context, 'Diskon tidak boleh melebihi subtotal.');
      return;
    }

    if (_paymentMethod == 'cash' && _paid > 0 && _paid < total) {
      UiFeedback.error(context, 'Uang diterima kurang dari total pembayaran.');
      return;
    }

    setState(() => _submitting = true);

    try {
      final sale = await context.read<SalesProvider>().checkout(
        items: items
            .map(
              (item) => (productId: item.product.id, quantity: item.quantity),
            )
            .toList(),
        paymentMethod: _paymentMethod,
        discount: _discount,
        customerId: (_customer != null && _customer!.id > 0) ? _customer!.id : null,
        customerName: _customerNameController.text.trim().isNotEmpty
            ? _customerNameController.text.trim()
            : (_customer != null && _customer!.id == 0 ? _customer!.name : null),
        paidAmount: _paymentMethod == 'cash' && _paid > 0 ? _paid : total,
      );

      if (!widget.isDirect) {
        context.read<CartProvider>().clear();
      }

      if (_customer != null || _customerNameController.text.trim().isNotEmpty) {
        setState(() => _customer = null);
      }

      // Pesanan langsung tidak memakai keranjang, jadi isi keranjang dibiarkan.
      if (!widget.isDirect) cart.clear();

      // Stok berubah di server, jadi katalog dimuat ulang.
      if (mounted) {
        await context.read<CatalogProvider>().loadProducts(reset: true);
      }

      if (!mounted) return;
      UiFeedback.success(
        context,
        'Transaksi ${sale.invoiceNumber} berhasil disimpan.',
      );
      context.pushReplacement('/receipt/${sale.id}');
    } on ApiException catch (error) {
      if (!mounted) return;
      UiFeedback.error(context, error.detail);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final items = _items(cart);
    final subtotal = _subtotal(items);
    final totalQuantity = _totalQuantity(items);
    final total = subtotal - _discount < 0 ? 0.0 : subtotal - _discount;
    final change = _paid > total ? _paid - total : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pembayaran'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.print_rounded),
            tooltip: 'Cetak ulang nota',
            onPressed: () {
              if (mounted) {
                context.read<SalesProvider>().loadHistory(today: false);
              }
            },
          ),
        ],
      ),
      body: _loadingDirect
          ? const LoadingView(message: 'Memuat produk...')
          : _directError != null
          ? ErrorView(message: _directError!, onRetry: _loadDirectProduct)
          : items.isEmpty
          ? const EmptyState(
              title: 'Keranjang kosong',
              message: 'Tambahkan produk dari halaman kasir sebelum melakukan pembayaran.',
              icon: Icons.shopping_cart_outlined,
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 780),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSizes.pagePadding,
                    AppSizes.sm,
                    AppSizes.pagePadding,
                    AppSizes.xl,
                  ),
                  children: [
                    AppPageHeader(
                      eyebrow: widget.isDirect
                          ? 'Pesanan langsung'
                          : 'Langkah terakhir',
                      title: 'Selesaikan pembayaran',
                      subtitle: widget.isDirect
                          ? 'Produk ini dipesan tanpa memakai keranjang'
                          : 'Periksa pesanan, diskon, dan metode pembayaran',
                    ),
                    const SizedBox(height: AppSizes.lg),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const AppSectionTitle(title: 'Ringkasan pesanan'),
                          const SizedBox(height: AppSizes.md),
                          for (final item in items)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSizes.sm,
                              ),
                              child: Row(
                                children: [
                                  ProductVisual(
                                    product: item.product,
                                    size: 42,
                                    radius: 11,
                                  ),
                                  const SizedBox(width: AppSizes.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.product.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                        Text(
                                          '${item.quantity} x ${Formatters.rupiah(item.product.sellingPrice)}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    Formatters.rupiah(item.subtotal),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const Divider(height: AppSizes.xl),
                          InfoRow(
                            label: 'Subtotal ($totalQuantity item)',
                            value: Formatters.rupiah(subtotal),
                          ),
                          InfoRow(
                            label: 'Diskon',
                            value: '- ${Formatters.rupiah(_discount)}',
                          ),
                          const Divider(height: AppSizes.xl),
                          InfoRow(
                            label: 'Total',
                            value: Formatters.rupiah(total),
                            emphasized: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSizes.md),
                    AppCard(                            child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const AppSectionTitle(title: 'Pelanggan & diskon'),
                          const SizedBox(height: AppSizes.md),
                          if (_customer != null)
                            InkWell(
                              onTap: () => _chooseCustomer(),
                              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                              child: Container(
                                padding: const EdgeInsets.all(AppSizes.sm),
                                decoration: BoxDecoration(
                                  color: AppColors.blueSoft,
                                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.person_rounded, color: AppColors.skyBlue, size: 18),
                                    const SizedBox(width: AppSizes.sm),
                                    Expanded(
                                      child: Text(
                                        _customer!.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        setState(() => _customer = null);
                                        _customerNameController.clear();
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
                            )
                          else
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _customerNameController,
                                    textCapitalization: TextCapitalization.words,
                                    decoration: const InputDecoration(
                                      hintText: 'Nama pembeli, contoh: Ibu Rina',
                                      prefixIcon: Icon(
                                        Icons.person_outline_rounded,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSizes.sm),
                                FilledButton.icon(
                                  onPressed: _customerNameController.text.trim().isNotEmpty
                                      ? () => _saveTypedCustomer()
                                      : null,
                                  icon: const Icon(Icons.save_rounded, size: 16),
                                  label: const Text('Simpan'),
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 44),
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: AppSizes.md),
                          TextField(
                            controller: _discountController,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              hintText: 'Diskon dalam rupiah',
                              prefixIcon: Icon(Icons.percent_rounded, size: 20),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSizes.md),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const AppSectionTitle(title: 'Metode pembayaran'),
                          const SizedBox(height: AppSizes.md),
                          Wrap(
                            spacing: AppSizes.sm,
                            runSpacing: AppSizes.sm,
                            children: [
                              for (final method in const [
                                ('cash', 'Tunai', Icons.payments_rounded),
                                ('qris', 'QRIS', Icons.qr_code_rounded),
                                (
                                  'transfer',
                                  'Transfer',
                                  Icons.account_balance_rounded,
                                ),
                                ('debit', 'Debit', Icons.credit_card_rounded),
                              ])
                                AppFilterChip(
                                  label: method.$2,
                                  icon: method.$3,
                                  selected: _paymentMethod == method.$1,
                                  onTap: () => setState(
                                    () => _paymentMethod = method.$1,
                                  ),
                                ),
                            ],
                          ),
                          if (_paymentMethod == 'cash') ...[
                            const SizedBox(height: AppSizes.lg),
                            const AppSectionTitle(title: 'Uang diterima'),
                            const SizedBox(height: AppSizes.sm),
                            TextField(
                              controller: _paidController,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                hintText: 'Kosongkan untuk uang pas',
                                prefixIcon: Icon(
                                  Icons.wallet_rounded,
                                  size: 20,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSizes.sm),
                            Wrap(
                              spacing: AppSizes.sm,
                              runSpacing: AppSizes.sm,
                              children: [
                                for (final nominal in [
                                  total,
                                  50000.0,
                                  100000.0,
                                  200000.0,
                                ])
                                  ActionChip(
                                    label: Text(
                                      nominal == total
                                          ? 'Uang pas'
                                          : Formatters.rupiah(nominal),
                                      style: const TextStyle(fontSize: 11.5),
                                    ),
                                    onPressed: () {
                                      _paidController.text = nominal
                                          .toStringAsFixed(0);
                                      setState(() {});
                                    },
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSizes.md),
                            InfoRow(
                              label: 'Kembalian',
                              value: Formatters.rupiah(change),
                              emphasized: true,
                              valueColor: AppColors.toyGreen,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
      bottomNavigationBar: items.isEmpty
          ? null
          : Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: const Border(top: BorderSide(color: AppColors.border)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.navy.withValues(alpha: 0.05),
                    blurRadius: 22,
                    offset: const Offset(0, -8),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 780),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSizes.pagePadding,
                        AppSizes.md,
                        AppSizes.pagePadding,
                        AppSizes.md,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Total pembayaran',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                Text(
                                  Formatters.rupiah(total),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.5,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSizes.md),
                          FilledButton.icon(
                            onPressed: _submitting
                                ? null
                                : () => _submit(items),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.navy,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 50),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                              ),
                            ),
                            icon: _submitting
                                ? const SizedBox(
                                    width: 17,
                                    height: 17,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    Icons.check_circle_rounded,
                                    size: 18,
                                  ),
                            label: Text(
                              _submitting ? 'Menyimpan...' : 'Simpan & cetak',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
