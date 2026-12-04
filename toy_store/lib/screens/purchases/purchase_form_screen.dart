import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui_feedback.dart';
import '../../models/contact.dart';
import '../../models/product.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/purchase_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/product_visual.dart';
import '../../widgets/section_header.dart';

class _DraftLine {
  _DraftLine({required this.product, required this.quantity, required this.unitCost});

  final Product product;
  int quantity;
  double unitCost;

  double get subtotal => quantity * unitCost;
}

class PurchaseFormScreen extends StatefulWidget {
  const PurchaseFormScreen({super.key});

  @override
  State<PurchaseFormScreen> createState() => _PurchaseFormScreenState();
}

class _PurchaseFormScreenState extends State<PurchaseFormScreen> {
  final _notesController = TextEditingController();
  final List<_DraftLine> _lines = [];

  Supplier? _supplier;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final catalog = context.read<CatalogProvider>();
      await catalog.loadSuppliers();
      if (catalog.products.isEmpty) {
        await catalog.loadProducts(reset: true);
      }
    });
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  double get _total => _lines.fold(0, (sum, line) => sum + line.subtotal);

  Future<void> _addItem() async {
    final product = await _pickProduct();
    if (product == null || !mounted) return;

    final existing = _lines.where((line) => line.product.id == product.id).firstOrNull;
    if (existing != null) {
      UiFeedback.info(context, '${product.name} sudah ada di daftar pembelian.');
      return;
    }

    final result = await _askQuantity(product);
    if (result == null || !mounted) return;

    setState(() {
      _lines.add(_DraftLine(product: product, quantity: result.$1, unitCost: result.$2));
    });
  }

  Future<Product?> _pickProduct() {
    final catalog = context.read<CatalogProvider>();
    final searchController = TextEditingController();
    var filtered = catalog.products;

    return showModalBottomSheet<Product>(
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
                                  'Harga beli terakhir ${Formatters.rupiah(product.purchasePrice)}',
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
  }

  Future<(int, double)?> _askQuantity(Product product, {_DraftLine? line}) async {
    final quantityController = TextEditingController(text: '${line?.quantity ?? 1}');
    final costController = TextEditingController(
      text: (line?.unitCost ?? product.purchasePrice).toStringAsFixed(0),
    );
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: quantityController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Jumlah'),
                validator: (value) {
                  final parsed = int.tryParse(value ?? '');
                  if (parsed == null || parsed < 1) return 'Minimal 1.';
                  return null;
                },
              ),
              const SizedBox(height: AppSizes.md),
              TextFormField(
                controller: costController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Harga beli per item', prefixText: 'Rp '),
                validator: (value) {
                  final parsed = double.tryParse(value ?? '');
                  if (parsed == null || parsed < 0) return 'Harga tidak valid.';
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal', style: TextStyle(color: AppColors.textSecondary)),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(context, true);
            },
            style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
            child: const Text('Tambah'),
          ),
        ],
      ),
    );

    if (result != true) return null;

    return (int.parse(quantityController.text), double.parse(costController.text));
  }

  Future<void> _submit() async {
    if (_supplier == null) {
      UiFeedback.error(context, 'Pilih distributor terlebih dahulu.');
      return;
    }

    if (_lines.isEmpty) {
      UiFeedback.error(context, 'Tambahkan minimal satu produk.');
      return;
    }

    setState(() => _saving = true);

    try {
      final purchase = await context.read<PurchaseProvider>().create(
            supplierId: _supplier!.id,
            notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
            items: _lines
                .map((line) => (
                      productId: line.product.id,
                      quantity: line.quantity,
                      unitCost: line.unitCost,
                    ))
                .toList(),
          );

      if (!mounted) return;
      UiFeedback.success(context, 'Draft pembelian ${purchase.invoiceNumber} tersimpan. Stok belum bertambah.');
      context.pop();
      context.push('/purchases/${purchase.id}');
    } catch (error) {
      if (!mounted) return;
      UiFeedback.error(context, '$error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Pembelian')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 0, AppSizes.pagePadding, AppSizes.xxl),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader(title: 'Distributor'),
                const SizedBox(height: AppSizes.md),
                if (catalog.suppliers.isEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Belum ada distributor terdaftar.',
                        style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                      ),
                      TextButton(
                        onPressed: () => context.go('/suppliers'),
                        child: const Text('Tambah distributor'),
                      ),
                    ],
                  )
                else
                  DropdownButtonFormField<int>(
                    initialValue: _supplier?.id,
                    decoration: const InputDecoration(labelText: 'Pilih distributor'),
                    items: [
                      for (final supplier in catalog.suppliers)
                        DropdownMenuItem(value: supplier.id, child: Text(supplier.name)),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _supplier = catalog.suppliers.where((s) => s.id == value).firstOrNull;
                      });
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.lg),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  title: 'Item pembelian',
                  subtitle: '${_lines.length} produk dipilih',
                  actionLabel: 'Tambah',
                  onAction: _addItem,
                ),
                const SizedBox(height: AppSizes.md),
                if (_lines.isEmpty)
                  Column(
                    children: [
                      const SizedBox(height: AppSizes.md),
                      const Icon(Icons.inventory_2_outlined, size: 36, color: AppColors.textSecondary),
                      const SizedBox(height: AppSizes.sm),
                      Text(
                        'Belum ada item. Tekan "Tambah" untuk memilih produk.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  )
                else
                  for (final line in _lines)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSizes.sm),
                      child: Row(
                        children: [
                          ProductVisual(product: line.product, size: 40, radius: 10),
                          const SizedBox(width: AppSizes.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  line.product.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                                ),
                                Text(
                                  '${line.quantity} x ${Formatters.rupiah(line.unitCost)}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Text(
                            Formatters.rupiah(line.subtotal),
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                          ),
                          IconButton(
                            onPressed: () async {
                              final result = await _askQuantity(line.product, line: line);
                              if (result == null || !mounted) return;
                              setState(() {
                                line.quantity = result.$1;
                                line.unitCost = result.$2;
                              });
                            },
                            icon: const Icon(Icons.edit_rounded, size: 16, color: AppColors.textSecondary),
                          ),
                          IconButton(
                            onPressed: () => setState(() => _lines.remove(line)),
                            icon: const Icon(Icons.close_rounded, size: 16, color: AppColors.coralRed),
                          ),
                        ],
                      ),
                    ),
                const Divider(height: AppSizes.xl),
                Row(
                  children: [
                    const Text('Total pembelian', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                    const Spacer(),
                    Text(
                      Formatters.rupiah(_total),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.lg),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader(title: 'Catatan'),
                const SizedBox(height: AppSizes.sm),
                TextField(
                  controller: _notesController,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 2,
                  decoration: const InputDecoration(hintText: 'Contoh: restock boneka minggu ini'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.lg),
          Container(
            padding: const EdgeInsets.all(AppSizes.md),
            decoration: BoxDecoration(
              color: AppColors.blueSoft,
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline_rounded, size: 18, color: AppColors.skyBlue),
                SizedBox(width: AppSizes.sm),
                Expanded(
                  child: Text(
                    'Pembelian disimpan sebagai draft. Stok baru bertambah setelah pembelian dikonfirmasi.',
                    style: TextStyle(fontSize: 11.5, height: 1.4, color: AppColors.textPrimary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.xl),
          FilledButton.icon(
            onPressed: _saving ? null : _submit,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.textPrimary),
                  )
                : const Icon(Icons.save_rounded, size: 18),
            label: Text(_saving ? 'Menyimpan...' : 'Simpan Draft Pembelian'),
          ),
        ],
      ),
    );
  }
}
