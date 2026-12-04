import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui_feedback.dart';
import '../../providers/report_provider.dart';
import '../../repositories/report_repository.dart';
import '../../widgets/app_card.dart';
import '../../widgets/info_row.dart';
import '../../widgets/month_year_picker.dart';
import '../../widgets/period_selector.dart';
import '../../widgets/section_header.dart';
import '../../widgets/state_views.dart';

class StockReportScreen extends StatefulWidget {
  const StockReportScreen({super.key});

  @override
  State<StockReportScreen> createState() => _StockReportScreenState();
}

class _StockReportScreenState extends State<StockReportScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final provider = context.read<ReportProvider>();
    await provider.loadPurchases();
    if (!mounted) return;
    await provider.loadStock();
    if (!mounted) return;
    await provider.loadStockHistory();
  }

  Future<void> _changeRange(ReportRange range) async {
    final provider = context.read<ReportProvider>();

    if (range == ReportRange.custom) {
      final now = DateTime.now();
      final from = await UiFeedback.pickDate(context, initial: now.subtract(const Duration(days: 30)));
      if (from == null || !mounted) return;
      final to = await UiFeedback.pickDate(context, initial: now, last: now);
      if (to == null || !mounted) return;

      await provider.setRange(ReportRange.custom, from: from, to: to);
    } else {
      await provider.setRange(range);
    }

    if (!mounted) return;
    await provider.loadPurchases();
    if (!mounted) return;
    await provider.loadStock();
    if (!mounted) return;
    await provider.loadStockHistory();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReportProvider>();
    final purchases = provider.purchases;
    final stock = provider.stock;
    final history = provider.stockHistory;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Stok'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today_rounded),
            tooltip: 'Pilih bulan/tahun',
            onPressed: () async {
              final provider = context.read<ReportProvider>();
              final picked = await showMonthYearPicker(context, initial: provider.customFrom);
              if (picked == null || !mounted) return;
              provider.setMonthYear(picked.year, picked.month);
              if (!mounted) return;
              await provider.loadPurchases();
              if (!mounted) return;
              await provider.loadStock();
              if (!mounted) return;
              await provider.loadStockHistory();
            },
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Catat pergerakan stok',
            onPressed: () => context.push('/stock/movement'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
            child: PeriodSelector(
              selected: provider.range,
              onChanged: _changeRange,
              customLabel: provider.usingCustomRange
                  ? '${Formatters.shortDate(provider.customFrom!)} - ${Formatters.shortDate(provider.customTo!)}'
                  : null,
            ),
          ),
          const SizedBox(height: AppSizes.md),
          Expanded(
            child: provider.loading && purchases == null && stock == null
                ? const LoadingView(message: 'Memuat laporan...')
                : ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSizes.pagePadding,
                      0,
                      AppSizes.pagePadding,
                      AppSizes.xxl,
                    ),
                    children: [
                      if (history != null)
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SectionHeader(
                                title: 'Ringkasan Riwayat Stok',
                                subtitle: Formatters.date(history.period.from) +
                                    ' - ' +
                                    Formatters.date(history.period.to),
                              ),
                              const SizedBox(height: AppSizes.md),
                              InfoRow(label: 'Jumlah pergerakan stok', value: '${history.transactions}'),
                              InfoRow(label: 'Barang terjual (nilai)', value: Formatters.rupiah(history.totalSales)),
                              const Divider(height: AppSizes.xl),
                              const SectionHeader(title: 'Pergerakan per jenis'),
                              const SizedBox(height: AppSizes.sm),
                              if (history.byMovementType.isEmpty)
                                const Text('Belum ada pergerakan.')
                              else
                                for (final row in history.byMovementType)
                                  InfoRow(
                                    label: '${row.label} (${row.movements}x)',
                                    value: '${row.total.toInt()} pcs',
                                    valueColor: row.type == 'in'
                                        ? AppColors.toyGreen
                                        : row.type == 'out'
                                            ? AppColors.coralRed
                                            : AppColors.skyBlue,
                                  ),
                              const Divider(height: AppSizes.xl),
                              const SectionHeader(title: 'Produk teratas'),
                              const SizedBox(height: AppSizes.sm),
                              if (history.topProducts.isEmpty)
                                const Text('Belum ada produk.')
                              else
                                for (var i = 0; i < history.topProducts.length; i++)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 22,
                                          height: 22,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: i == 0 ? AppColors.sunnyYellow : AppColors.background,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            '${i + 1}',
                                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
                                          ),
                                        ),
                                        const SizedBox(width: AppSizes.sm),
                                        Expanded(
                                          child: Text(
                                            history.topProducts[i].productName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                          ),
                                        ),
                                        Text(
                                          '${history.topProducts[i].quantity} pcs',
                                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                                        ),
                                      ],
                                    ),
                                  ),
                            ],
                          ),
                        ),
                      const SizedBox(height: AppSizes.lg),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionHeader(title: 'Pembelian'),
                            const SizedBox(height: AppSizes.md),
                            if (purchases == null)
                              const Text('Data pembelian belum tersedia.')
                            else ...[
                              InfoRow(label: 'Total pembelian', value: Formatters.rupiah(purchases.totalPurchases)),
                              InfoRow(label: 'Jumlah transaksi', value: '${purchases.transactionCount}'),
                              InfoRow(label: 'Stok masuk', value: '${purchases.stockIn} pcs'),
                              InfoRow(label: 'Stok keluar', value: '${purchases.stockOut} pcs'),
                              InfoRow(label: 'Penyesuaian', value: '${purchases.stockAdjustment} pcs'),
                              const Divider(height: AppSizes.xl),
                              if (purchases.bySupplier.isEmpty)
                                const Text('Belum ada pembelian pada periode ini.')
                              else
                                for (final supplier in purchases.bySupplier)
                                  InfoRow(
                                    label: '${supplier.supplier} (${supplier.purchases}x)',
                                    value: Formatters.rupiah(supplier.total),
                                  ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSizes.lg),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionHeader(title: 'Kondisi persediaan'),
                            const SizedBox(height: AppSizes.md),
                            if (stock == null)
                              const Text('Data stok belum tersedia.')
                            else ...[
                              InfoRow(label: 'Jumlah produk', value: '${stock.products}'),
                              InfoRow(label: 'Total stok', value: '${stock.totalStock} pcs'),
                              InfoRow(label: 'Nilai persediaan (harga beli)', value: Formatters.rupiah(stock.inventoryValue)),
                              InfoRow(
                                label: 'Stok menipis',
                                value: '${stock.lowStockCount} produk',
                                valueColor: AppColors.coralRed,
                              ),
                              InfoRow(
                                label: 'Stok habis',
                                value: '${stock.outOfStockCount} produk',
                                valueColor: AppColors.coralRed,
                              ),
                              const Divider(height: AppSizes.xl),
                              const SectionHeader(title: 'Perlu restock'),
                              const SizedBox(height: AppSizes.sm),
                              if (stock.lowStock.isEmpty)
                                const Text('Semua stok aman.')
                              else
                                for (final item in stock.lowStock)
                                  InfoRow(
                                    label: '${item.name} (min ${item.minStock})',
                                    value: '${item.stock} pcs',
                                    valueColor: AppColors.coralRed,
                                  ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSizes.lg),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionHeader(title: 'Pergerakan stok harian'),
                            const SizedBox(height: AppSizes.md),
                            if (stock == null || stock.history.isEmpty)
                              const Text('Belum ada pergerakan stok.')
                            else
                              for (final point in stock.history)
                                InfoRow(
                                  label:
                                      '${Formatters.date(point.date)} · ${point.type == 'in' ? 'masuk' : point.type == 'out' ? 'keluar' : 'penyesuaian'}',
                                  value: '${point.quantity} pcs',
                                ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
