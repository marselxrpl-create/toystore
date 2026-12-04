import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui_feedback.dart';
import '../../models/product.dart';
import '../../providers/catalog_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/section_header.dart';

class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.productId});

  final int? productId;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _skuController = TextEditingController();
  final _purchaseController = TextEditingController();
  final _sellingController = TextEditingController();
  final _stockController = TextEditingController(text: '0');
  final _minStockController = TextEditingController(text: '5');

  int? _categoryId;
  bool _isActive = true;
  bool _saving = false;
  String? _imagePath;
  Product? _existing;

  bool get _isEdit => widget.productId != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepare());
  }

  Future<void> _prepare() async {
    final catalog = context.read<CatalogProvider>();
    await catalog.loadCategories();

    if (!mounted) return;

    if (_isEdit) {
      try {
        final catalog = context.read<CatalogProvider>();
        final product = catalog.productById(widget.productId!) ?? await catalog.fetchProduct(widget.productId!);

        setState(() {
          _existing = product;
          _nameController.text = product.name;
          _skuController.text = product.sku;
          _purchaseController.text = product.purchasePrice.toStringAsFixed(0);
          _sellingController.text = product.sellingPrice.toStringAsFixed(0);
          _stockController.text = '${product.stock}';
          _minStockController.text = '${product.minStock}';
          _categoryId = product.categoryId;
          _isActive = product.isActive;
        });
      } catch (error) {
        if (!mounted) return;
        UiFeedback.error(context, 'Gagal memuat produk: $error');
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _skuController.dispose();
    _purchaseController.dispose();
    _sellingController.dispose();
    _stockController.dispose();
    _minStockController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1200, imageQuality: 82);

    if (picked != null) {
      setState(() => _imagePath = picked.path);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_categoryId == null) {
      UiFeedback.error(context, 'Pilih kategori produk terlebih dahulu.');
      return;
    }

    setState(() => _saving = true);

    final payload = <String, dynamic>{
      'category_id': _categoryId,
      'name': _nameController.text.trim(),
      'sku': _skuController.text.trim().toUpperCase(),
      'purchase_price': double.tryParse(_purchaseController.text) ?? 0,
      'selling_price': double.tryParse(_sellingController.text) ?? 0,
      'min_stock': int.tryParse(_minStockController.text) ?? 0,
      'is_active': _isActive,
      if (!_isEdit) 'stock': int.tryParse(_stockController.text) ?? 0,
    };

    try {
      final catalog = context.read<CatalogProvider>();

      if (_isEdit) {
        await catalog.updateProduct(widget.productId!, payload, imagePath: _imagePath);
      } else {
        await catalog.createProduct(payload, imagePath: _imagePath);
      }

      if (!mounted) return;
      UiFeedback.success(context, _isEdit ? 'Produk berhasil diperbarui.' : 'Produk berhasil ditambahkan.');
      context.pop();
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
    final previewPrice = double.tryParse(_sellingController.text) ?? 0;

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Produk' : 'Tambah Produk')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 0, AppSizes.pagePadding, AppSizes.xxl),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(title: 'Foto produk', subtitle: 'Opsional, maksimal 2 MB'),
                  const SizedBox(height: AppSizes.md),
                  Row(
                    children: [
                      InkWell(
                        onTap: _pickImage,
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          width: 88,
                          height: 88,
                          decoration: BoxDecoration(
                            color: AppColors.yellowSoft,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.border),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: _imagePath != null
                              ? Image.file(File(_imagePath!), fit: BoxFit.cover)
                              : _existing?.hasImage ?? false
                                  ? Image.network(_existing!.imageUrl!, fit: BoxFit.cover)
                                  : const Icon(Icons.add_a_photo_rounded, color: AppColors.textSecondary),
                        ),
                      ),
                      const SizedBox(width: AppSizes.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Gunakan foto mainan asli agar kasir mudah mengenali produk.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: AppSizes.sm),
                            OutlinedButton.icon(
                              onPressed: _pickImage,
                              icon: const Icon(Icons.photo_library_rounded, size: 16),
                              label: const Text('Pilih gambar'),
                              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                            ),
                          ],
                        ),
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
                  const SectionHeader(title: 'Informasi produk'),
                  const SizedBox(height: AppSizes.md),
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Nama produk'),
                    validator: (value) =>
                        value == null || value.trim().isEmpty ? 'Nama produk wajib diisi.' : null,
                  ),
                  const SizedBox(height: AppSizes.md),
                  TextFormField(
                    controller: _skuController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(labelText: 'SKU / kode barang', hintText: 'TOY-001'),
                    validator: (value) =>
                        value == null || value.trim().isEmpty ? 'SKU wajib diisi.' : null,
                  ),
                  const SizedBox(height: AppSizes.md),
                  DropdownButtonFormField<int>(
                    initialValue: _categoryId,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    items: [
                      for (final category in catalog.categories)
                        DropdownMenuItem(value: category.id, child: Text(category.name)),
                    ],
                    onChanged: (value) => setState(() => _categoryId = value),
                    validator: (value) => value == null ? 'Kategori wajib dipilih.' : null,
                  ),
                  const SizedBox(height: AppSizes.md),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _purchaseController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Harga beli', prefixText: 'Rp '),
                          validator: _priceValidator,
                        ),
                      ),
                      const SizedBox(width: AppSizes.md),
                      Expanded(
                        child: TextFormField(
                          controller: _sellingController,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(labelText: 'Harga jual', prefixText: 'Rp '),
                          validator: _priceValidator,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.sm),
                  Text(
                    'Harga jual ditampilkan ke kasir: ${Formatters.rupiah(previewPrice)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSizes.md),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _stockController,
                          keyboardType: TextInputType.number,
                          enabled: !_isEdit,
                          decoration: InputDecoration(
                            labelText: 'Stok awal',
                            helperText: _isEdit ? 'Ubah lewat menu stok' : null,
                            helperMaxLines: 2,
                          ),
                          validator: (value) {
                            if (_isEdit) return null;
                            final parsed = int.tryParse(value ?? '');
                            if (parsed == null || parsed < 0) return 'Stok tidak valid.';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: AppSizes.md),
                      Expanded(
                        child: TextFormField(
                          controller: _minStockController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Stok minimum'),
                          validator: (value) {
                            final parsed = int.tryParse(value ?? '');
                            if (parsed == null || parsed < 0) return 'Nilai tidak valid.';
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.sm),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: _isActive,
                    onChanged: (value) => setState(() => _isActive = value),
                    title: const Text(
                      'Produk aktif',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text(
                      'Produk nonaktif tidak muncul di kasir.',
                      style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                    ),
                    activeThumbColor: AppColors.toyGreen,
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
              label: Text(_saving ? 'Menyimpan...' : 'Simpan Produk'),
            ),
          ],
        ),
      ),
    );
  }

  String? _priceValidator(String? value) {
    final parsed = double.tryParse(value ?? '');
    if (parsed == null || parsed < 0) return 'Harga tidak valid.';
    return null;
  }
}
