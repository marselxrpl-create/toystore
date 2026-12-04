import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui_feedback.dart';
import '../../models/purchase.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/purchase_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/info_row.dart';
import '../../widgets/section_header.dart';
import '../../widgets/state_views.dart';

class PurchaseDetailScreen extends StatefulWidget {
  const PurchaseDetailScreen({super.key, required this.purchaseId});

  final int purchaseId;

  @override
  State<PurchaseDetailScreen> createState() => _PurchaseDetailScreenState();
}

class _PurchaseDetailScreenState extends State<PurchaseDetailScreen> {
  Purchase? _purchase;
  bool _loading = true;
  bool _confirming = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final purchase = await context.read<PurchaseProvider>().detail(widget.purchaseId);
      if (!mounted) return;
      setState(() {
        _purchase = purchase;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = '$error';
        _loading = false;
      });
    }
  }

  Future<void> _confirm() async {
    final purchase = _purchase;
    if (purchase == null) return;

    final confirmed = await UiFeedback.confirm(
      context,
      title: 'Konfirmasi pembelian?',
      message:
          'Stok ${purchase.totalQuantity} item akan langsung bertambah dan harga beli produk diperbarui. '
          'Tindakan ini tidak dapat dibatalkan.',
      confirmLabel: 'Konfirmasi',
    );

    if (!confirmed || !mounted) return;

    setState(() => _confirming = true);

    try {
      final result = await context.read<PurchaseProvider>().confirm(purchase.id);
      if (!mounted) return;
      await context.read<CatalogProvider>().loadProducts(reset: true);
      if (!mounted) return;
      setState(() => _purchase = result);
      UiFeedback.success(context, 'Pembelian dikonfirmasi. Stok sudah bertambah.');
    } catch (error) {
      if (!mounted) return;
      UiFeedback.error(context, '$error');
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final purchase = _purchase;

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Pembelian')),
      body: _loading
          ? const LoadingView(message: 'Memuat pembelian...')
          : purchase == null
              ? ErrorView(message: _error ?? 'Pembelian tidak ditemukan.', onRetry: _load)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 0, AppSizes.pagePadding, AppSizes.xxl),
                  children: [
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      purchase.invoiceNumber,
                                      style: Theme.of(context).textTheme.titleLarge,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Dibuat ${Formatters.dateTime(purchase.createdAt)}',
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: purchase.isDraft ? AppColors.yellowSoft : AppColors.greenSoft,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  purchase.statusLabel,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: purchase.isDraft ? const Color(0xFFD9A21B) : AppColors.toyGreen,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: AppSizes.xl),
                          InfoRow(label: 'Distributor', value: purchase.supplierName ?? '-'),
                          InfoRow(label: 'Telepon', value: purchase.supplierPhone ?? '-'),
                          InfoRow(label: 'Dibuat oleh', value: purchase.createdByName ?? '-'),
                          if (purchase.purchasedAt != null)
                            InfoRow(label: 'Dikonfirmasi', value: Formatters.dateTime(purchase.purchasedAt)),
                          if (purchase.notes?.isNotEmpty == true)
                            InfoRow(label: 'Catatan', value: purchase.notes!),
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
                            subtitle: '${purchase.items.length} produk · ${purchase.totalQuantity} pcs',
                          ),
                          const SizedBox(height: AppSizes.md),
                          for (final item in purchase.items)
                            Padding(
                              padding: const EdgeInsets.only(bottom: AppSizes.md),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.productName,
                                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                        ),
                                        Text(
                                          '${item.quantity} x ${Formatters.rupiah(item.unitCost)}',
                                          style: Theme.of(context).textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    Formatters.rupiah(item.subtotal),
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          const Divider(height: AppSizes.lg),
                          InfoRow(label: 'Total pembelian', value: Formatters.rupiah(purchase.total), emphasized: true),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSizes.lg),
                    if (purchase.isDraft && !auth.isOwner) ...[
                      Container(
                        padding: const EdgeInsets.all(AppSizes.md),
                        decoration: BoxDecoration(
                          color: AppColors.yellowSoft,
                          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.info_outline_rounded, size: 18, color: Color(0xFFD9A21B)),
                            SizedBox(width: AppSizes.sm),
                            Expanded(
                              child: Text(
                                'Pembelian masih draft, stok belum bertambah. Konfirmasi untuk menambahkan stok.',
                                style: TextStyle(fontSize: 11.5, height: 1.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSizes.md),
                      FilledButton.icon(
                        onPressed: _confirming ? null : _confirm,
                        icon: _confirming
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.textPrimary),
                              )
                            : const Icon(Icons.check_circle_rounded, size: 18),
                        label: Text(_confirming ? 'Memproses...' : 'Konfirmasi Pembelian'),
                      ),
                    ],
                  ],
                ),
    );
  }
}
