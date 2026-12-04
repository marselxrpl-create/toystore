import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/ui_feedback.dart';
import '../../models/contact.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/state_views.dart';

class SuppliersScreen extends StatefulWidget {
  const SuppliersScreen({super.key});

  @override
  State<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState extends State<SuppliersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<CatalogProvider>().loadSuppliers());
  }

  Future<void> _openForm({Supplier? supplier}) async {
    final nameController = TextEditingController(text: supplier?.name ?? '');
    final phoneController = TextEditingController(text: supplier?.phone ?? '');
    final addressController = TextEditingController(text: supplier?.address ?? '');
    final formKey = GlobalKey<FormState>();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          supplier == null ? 'Distributor Baru' : 'Edit Distributor',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama distributor'),
                validator: (value) => value == null || value.trim().isEmpty ? 'Nama wajib diisi.' : null,
              ),
              const SizedBox(height: AppSizes.md),
              TextFormField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Telepon'),
              ),
              const SizedBox(height: AppSizes.md),
              TextFormField(
                controller: addressController,
                decoration: const InputDecoration(labelText: 'Alamat'),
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
      final catalog = context.read<CatalogProvider>();
      final phone = phoneController.text.trim().isEmpty ? null : phoneController.text.trim();
      final address = addressController.text.trim().isEmpty ? null : addressController.text.trim();

      if (supplier == null) {
        await catalog.createSupplier(nameController.text.trim(), phone, address);
      } else {
        await catalog.updateSupplier(supplier.id, nameController.text.trim(), phone, address);
      }

      if (!mounted) return;
      UiFeedback.success(context, 'Data distributor tersimpan.');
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
        title: const Text('Data Distributor'),
        actions: [
          if (canEdit)
            IconButton(onPressed: () => _openForm(), icon: const Icon(Icons.add_rounded)),
        ],
      ),
      body: catalog.suppliers.isEmpty && catalog.loading
          ? const LoadingView(message: 'Memuat distributor...')
          : catalog.suppliers.isEmpty
              ? EmptyState(
                  title: 'Belum ada distributor',
                  message: catalog.error ?? 'Tambahkan distributor untuk mencatat pembelian barang.',
                  icon: Icons.local_shipping_outlined,
                  actionLabel: canEdit ? 'Tambah distributor' : null,
                  onAction: canEdit ? () => _openForm() : null,
                )
              : ListView.separated(
              padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 0, AppSizes.pagePadding, AppSizes.xxl),
              itemCount: catalog.suppliers.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
              itemBuilder: (context, index) {
                final supplier = catalog.suppliers[index];

                return AppCard(
                  padding: const EdgeInsets.all(AppSizes.md),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.purpleSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.local_shipping_rounded, color: AppColors.purple, size: 20),
                      ),
                      const SizedBox(width: AppSizes.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              supplier.name,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                            ),
                            Text(
                              supplier.phone?.isNotEmpty == true ? supplier.phone! : 'Tanpa nomor telepon',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            if (supplier.address?.isNotEmpty == true)
                              Text(
                                supplier.address!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                      if (canEdit)
                        IconButton(
                          onPressed: () => _openForm(supplier: supplier),
                          icon: const Icon(Icons.edit_rounded, size: 18, color: AppColors.textSecondary),
                        ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
