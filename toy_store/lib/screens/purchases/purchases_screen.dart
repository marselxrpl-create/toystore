import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/formatters.dart';
import '../../models/purchase.dart';
import '../../providers/auth_provider.dart';
import '../../providers/purchase_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_fields.dart';
import '../../widgets/app_page_header.dart';
import '../../widgets/state_views.dart';

class PurchasesScreen extends StatefulWidget {
  const PurchasesScreen({super.key});

  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  String _statusFilter = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<PurchaseProvider>().load(),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    await context.read<PurchaseProvider>().load(status: _statusFilter);
  }

  void _search(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _reload);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final purchaseProvider = context.watch<PurchaseProvider>();
    final canEdit = auth.isAdmin;

    final purchases = purchaseProvider.purchases
        .where((purchase) {
          final term = _searchController.text.trim().toLowerCase();
          if (term.isEmpty) return true;
          return purchase.invoiceNumber.toLowerCase().contains(term) ||
              (purchase.supplierName ?? '').toLowerCase().contains(term);
        })
        .toList(growable: false);

    return Scaffold(
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/purchases/new'),
              elevation: 2,
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text(
                'Pembelian',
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
                    eyebrow: 'Pembelian',
                    title: 'Manajemen Pembelian',
                    subtitle: '${purchases.length} pembelian dimuat',
                    actions: [
                      PopupMenuButton<String>(
                        offset: const Offset(0, 46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                        ),
                        onSelected: (value) {
                          if (value == 'suppliers') context.go('/suppliers');
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(value: 'suppliers', child: Text('Data distributor')),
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
                    hintText: 'Cari nomor pembelian atau distributor...',
                    onChanged: _search,
                  ),
                ),
                const SizedBox(height: AppSizes.md),
                AppFilterChipBar(
                  padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
                  children: [
                    for (final filter in const [
                      ('', 'Semua'),
                      ('draft', 'Draft'),
                      ('completed', 'Selesai'),
                    ])
                      AppFilterChip(
                        label: filter.$2,
                        selected: _statusFilter == filter.$1,
                        onTap: () {
                          setState(() => _statusFilter = filter.$1);
                          _reload();
                        },
                      ),
                  ],
                ),
                const SizedBox(height: AppSizes.sm),
                Expanded(
                  child: _buildPurchaseList(purchaseProvider, purchases, canEdit),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPurchaseList(
    PurchaseProvider purchaseProvider,
    List<Purchase> purchases,
    bool canEdit,
  ) {
    if (purchaseProvider.loading && purchaseProvider.purchases.isEmpty) {
      return const LoadingView(message: 'Memuat pembelian...');
    }

    if (purchases.isEmpty) {
      if (purchaseProvider.error != null) {
        return ErrorView(message: purchaseProvider.error!, onRetry: _reload);
      }
      return EmptyState(
        title: 'Belum ada pembelian',
        message: 'Tidak ada pembelian yang cocok dengan filter ini.',
        icon: Icons.inventory_2_outlined,
        actionLabel: canEdit ? 'Tambah pembelian' : null,
        onAction: canEdit ? () => context.push('/purchases/new') : null,
      );
    }

    return RefreshIndicator(
      color: AppColors.navy,
      onRefresh: _reload,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.pagePadding,
          AppSizes.sm,
          AppSizes.pagePadding,
          110,
        ),
        itemCount: purchases.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
        itemBuilder: (context, index) => _PurchaseTile(purchase: purchases[index]),
      ),
    );
  }
}

class _PurchaseTile extends StatelessWidget {
  const _PurchaseTile({required this.purchase});

  final Purchase purchase;

  @override
  Widget build(BuildContext context) {
    final completed = purchase.isCompleted;

    return AppCard(
      padding: const EdgeInsets.all(AppSizes.md),
      onTap: () => context.push('/purchases/${purchase.id}'),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: completed ? AppColors.greenSoft : AppColors.yellowSoft,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              Icons.local_shipping_rounded,
              color: completed ? AppColors.toyGreen : AppColors.primaryDark,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  purchase.invoiceNumber,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(height: 1),
                Text(
                  '${purchase.supplierName ?? '-'} · ${purchase.totalQuantity} item',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  Formatters.date(purchase.purchasedAt ?? purchase.createdAt),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Formatters.rupiah(purchase.total),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
              const SizedBox(height: 3),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: completed ? AppColors.greenSoft : AppColors.yellowSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  purchase.statusLabel,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: completed ? AppColors.toyGreen : AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
          const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}
