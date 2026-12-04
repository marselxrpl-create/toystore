import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/ui_feedback.dart';
import '../../models/category.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/state_views.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<CatalogProvider>().loadCategories());
  }

  Future<void> _openForm({Category? category}) async {
    final nameController = TextEditingController(text: category?.name ?? '');
    final descriptionController = TextEditingController(text: category?.description ?? '');
    final formKey = GlobalKey<FormState>();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          category == null ? 'Kategori Baru' : 'Edit Kategori',                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama kategori'),
                validator: (value) => value == null || value.trim().isEmpty ? 'Nama wajib diisi.' : null,
              ),
              const SizedBox(height: AppSizes.md),
              TextFormField(
                controller: descriptionController,
                decoration: const InputDecoration(labelText: 'Deskripsi (opsional)'),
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
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (submitted != true || !mounted) return;

    try {
      final provider = context.read<CatalogProvider>();
      final description = descriptionController.text.trim().isEmpty ? null : descriptionController.text.trim();

      if (category == null) {
        await provider.createCategory(nameController.text.trim(), description);
      } else {
        await provider.updateCategory(category.id, nameController.text.trim(), description);
      }

      if (!mounted) return;
      UiFeedback.success(context, category == null ? 'Kategori ditambahkan.' : 'Kategori diperbarui.');
    } catch (error) {
      if (!mounted) return;
      UiFeedback.error(context, '$error');
    }
  }

  Future<void> _delete(Category category) async {
    final confirmed = await UiFeedback.confirm(
      context,
      title: 'Hapus kategori?',
      message: 'Kategori yang masih memiliki produk tidak bisa dihapus.',
      confirmLabel: 'Hapus',
      destructive: true,
    );

    if (!confirmed || !mounted) return;

    try {
      await context.read<CatalogProvider>().deleteCategory(category.id);
      if (!mounted) return;
      UiFeedback.success(context, 'Kategori dihapus.');
    } catch (error) {
      if (!mounted) return;
      UiFeedback.error(context, '$error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    final auth = context.watch<AuthProvider>();
    final canEdit = auth.isAdmin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kategori Produk'),
        actions: [
          if (canEdit)
            IconButton(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add_rounded),
              tooltip: 'Tambah kategori',
            ),
        ],
      ),
      body: catalog.loading && catalog.categories.isEmpty
          ? const LoadingView(message: 'Memuat kategori...')
          : catalog.categories.isEmpty
              ? EmptyState(
                  title: 'Belum ada kategori',
                  message: catalog.error ?? 'Tambahkan kategori untuk mengelompokkan produk toko.',
                  icon: Icons.category_outlined,
                  actionLabel: canEdit ? 'Tambah kategori' : null,
                  onAction: canEdit ? () => _openForm() : null,
                )
              : ListView.separated(
              padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 0, AppSizes.pagePadding, AppSizes.xxl),
              itemCount: catalog.categories.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
              itemBuilder: (context, index) {
                final category = catalog.categories[index];

                return AppCard(
                  padding: const EdgeInsets.all(AppSizes.md),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.yellowSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.category_rounded, color: AppColors.primaryDark, size: 20),
                      ),
                      const SizedBox(width: AppSizes.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              category.name,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                            ),
                            Text(
                              category.description?.isNotEmpty == true
                                  ? category.description!
                                  : '${category.productsCount ?? 0} produk',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (canEdit) ...[
                        IconButton(
                          onPressed: () => _openForm(category: category),
                          icon: const Icon(Icons.edit_rounded, size: 18, color: AppColors.textSecondary),
                        ),
                        IconButton(
                          onPressed: () => _delete(category),
                          icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.coralRed),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
    );
  }
}
