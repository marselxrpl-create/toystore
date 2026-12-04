import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/formatters.dart';
import '../../models/sale.dart';
import '../../providers/sales_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_fields.dart';
import '../../widgets/app_page_header.dart';
import '../../widgets/state_views.dart';

class SalesHistoryScreen extends StatefulWidget {
  const SalesHistoryScreen({super.key});

  @override
  State<SalesHistoryScreen> createState() => _SalesHistoryScreenState();
}

class _SalesHistoryScreenState extends State<SalesHistoryScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
        context.read<SalesProvider>().loadMore();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SalesProvider>().loadHistory(today: false);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SalesProvider>();
    final total = provider.history.fold<double>(0, (sum, sale) => sum + sale.total);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Penjualan'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.print_rounded),
            tooltip: 'Cetak ulang nota',
            onPressed: () => context.push('/sales-history?action=print'),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
                child: AppPageHeader(
                  eyebrow: 'Transaksi',
                  title: 'Riwayat Penjualan',
                  subtitle: '${provider.history.length} nota dimuat',
                ),
              ),
              const SizedBox(height: AppSizes.lg),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
                child: Row(
                  children: [
                    Expanded(
                      child: AppFilterChipBar(
                        padding: EdgeInsets.zero,
                        children: [
                          AppFilterChip(
                            label: 'Semua',
                            selected: !provider.onlyToday,
                            onTap: () => provider.loadHistory(today: false),
                          ),
                          AppFilterChip(
                            label: 'Hari ini',
                            selected: provider.onlyToday,
                            onTap: () => provider.loadHistory(today: true),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSizes.md),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppColors.greenSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        Formatters.rupiah(total),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 11.5,
                          color: AppColors.toyGreen,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSizes.sm),
              Expanded(
                child: Builder(
                  builder: (context) {
                    if (provider.loading && provider.history.isEmpty) {
                      return const LoadingView(message: 'Memuat riwayat penjualan...');
                    }

                    if (provider.history.isEmpty) {
                      if (provider.error != null) {
                        return ErrorView(
                          message: provider.error!,
                          onRetry: () => provider.loadHistory(today: provider.onlyToday),
                        );
                      }
                      return EmptyState(
                        title: 'Belum ada transaksi',
                        message: provider.onlyToday
                            ? 'Belum ada penjualan hari ini. Mulai transaksi baru dari halaman kasir.'
                            : 'Transaksi yang berhasil akan muncul di sini.',
                        icon: Icons.receipt_long_outlined,
                        actionLabel: 'Buka kasir',
                        onAction: () => context.go('/pos'),
                      );
                    }

                    return RefreshIndicator(
                      color: AppColors.navy,
                      onRefresh: () => provider.loadHistory(today: provider.onlyToday),
                      child: ListView.separated(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(
                          AppSizes.pagePadding,
                          AppSizes.sm,
                          AppSizes.pagePadding,
                          AppSizes.xxl,
                        ),
                        itemCount: provider.history.length,
                        separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
                        itemBuilder: (context, index) {
                          final sale = provider.history[index];
                          return _SaleTile(
                            sale: sale,
                            onTap: () => context.push('/receipt/${sale.id}'),
                          );
                        },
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
}

class _SaleTile extends StatelessWidget {
  const _SaleTile({required this.sale, required this.onTap});

  final Sale sale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSizes.md),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.blueSoft,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(Icons.receipt_long_rounded, color: AppColors.skyBlue, size: 20),
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        sale.invoiceNumber,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                          letterSpacing: -0.1,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        sale.paymentLabel,
                        style: const TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${Formatters.dateTime(sale.soldAt)} · ${sale.totalQuantity} item',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  sale.customerName ?? 'Umum',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Formatters.rupiah(sale.total),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                  letterSpacing: -0.2,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Icon(Icons.chevron_right_rounded, size: 17, color: AppColors.textSecondary),
            ],
          ),
        ],
      ),
    );
  }
}
