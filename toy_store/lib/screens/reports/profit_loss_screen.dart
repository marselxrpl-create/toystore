import 'package:flutter/material.dart';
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
import '../../widgets/sales_bar_chart.dart';
import '../../widgets/section_header.dart';
import '../../widgets/state_views.dart';

class ProfitLossScreen extends StatefulWidget {
  const ProfitLossScreen({super.key});

  @override
  State<ProfitLossScreen> createState() => _ProfitLossScreenState();
}

class _ProfitLossScreenState extends State<ProfitLossScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<ReportProvider>().loadProfitLoss());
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
    await provider.loadProfitLoss();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReportProvider>();
    final report = provider.profitLoss;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laba / Rugi'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today_rounded),
            tooltip: 'Pilih bulan/tahun',
            onPressed: () async {
              final picked = await showMonthYearPicker(context, initial: provider.customFrom);
              if (picked == null) return;
              if (!mounted) return;
              await provider.loadProfitLossMonth(picked.year, picked.month);
            },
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
            child: provider.loading && report == null
                ? const LoadingView(message: 'Menghitung laba/rugi...')
                : report == null
                    ? ErrorView(
                        message: provider.error ?? 'Laporan belum tersedia.',
                        onRetry: provider.loadProfitLoss,
                      )
                    : RefreshIndicator(
                        color: AppColors.skyBlue,
                        onRefresh: provider.loadProfitLoss,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(
                            AppSizes.pagePadding,
                            0,
                            AppSizes.pagePadding,
                            AppSizes.xxl,
                          ),
                          children: [
                            _ProfitHero(netProfit: report.netProfit, grossProfit: report.netSales - report.totalPurchases),
                            const SizedBox(height: AppSizes.lg),
                            AppCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SectionHeader(title: 'Rincian pendapatan'),
                                  const SizedBox(height: AppSizes.md),
                                  InfoRow(label: 'Penjualan kotor', value: Formatters.rupiah(report.grossSales)),
                                  InfoRow(label: 'Diskon', value: '- ${Formatters.rupiah(report.discount)}'),
                                  InfoRow(label: 'Retur', value: '- ${Formatters.rupiah(report.returns)}'),
                                  InfoRow(label: 'Penjualan bersih', value: Formatters.rupiah(report.netSales), emphasized: true),
                                  const Divider(height: AppSizes.xl),
                                  const SectionHeader(title: 'Laba kotor'),
                                  const SizedBox(height: AppSizes.sm),
                                  InfoRow(label: 'Total penjualan', value: Formatters.rupiah(report.netSales)),
                                  InfoRow(label: 'Total pembelian', value: '- ${Formatters.rupiah(report.totalPurchases)}'),
                                  InfoRow(
                                    label: 'Laba kotor (hasil penjualan − pembelian)',
                                    value: Formatters.rupiah(report.netSales - report.totalPurchases),
                                    emphasized: true,
                                    valueColor: (report.netSales - report.totalPurchases) >= 0 ? AppColors.toyGreen : AppColors.coralRed,
                                  ),
                                  const Divider(height: AppSizes.xl),
                                  InfoRow(label: 'HPP (info unit terjual)', value: Formatters.rupiah(report.hpp)),
                                  const Divider(height: AppSizes.xl),
                                  InfoRow(label: 'Biaya operasional', value: '- ${Formatters.rupiah(report.operationalCost)}'),
                                  InfoRow(label: 'Laba bersih', value: Formatters.rupiah(report.netProfit), emphasized: true,
                                      valueColor: report.netProfit >= 0 ? AppColors.toyGreen : AppColors.coralRed),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSizes.lg),
                            AppCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SectionHeader(title: 'Ringkasan'),
                                  const SizedBox(height: AppSizes.md),
                                  InfoRow(label: report.netProfit >= 0 ? 'Laba Bersih' : 'Rugi Bersih', value: Formatters.rupiah(report.netProfit.abs()), emphasized: true,
                                      valueColor: report.netProfit >= 0 ? AppColors.toyGreen : AppColors.coralRed),
                                  const SizedBox(height: AppSizes.sm),
                                  InfoRow(label: 'Total Pendapatan', value: Formatters.rupiah(report.netSales)),
                                  InfoRow(label: 'Total Pembelian', value: Formatters.rupiah(report.totalPurchases)),
                                  const Divider(height: AppSizes.xl),
                                  const SectionHeader(title: 'Keterangan'),
                                  const SizedBox(height: AppSizes.md),
                                  Container(
                                    padding: const EdgeInsets.all(AppSizes.md),
                                    decoration: BoxDecoration(color: AppColors.blueSoft, borderRadius: BorderRadius.circular(AppSizes.radiusMd)),
                                    child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      Icon(Icons.info_outline_rounded, size: 18, color: AppColors.skyBlue),
                                      SizedBox(width: AppSizes.sm),
                                      Expanded(child: Text('Rumus laba/rugi: hasil penjualan − total pembelian. Laba kotor adalah penjualan bersih dikurangi total pembelian pada periode ini, lalu dikurangi biaya operasional untuk mendapatkan laba bersih. Jika hasilnya negatif, toko mengalami kerugian.', style: TextStyle(fontSize: 11.5, height: 1.45))),
                                    ]),
                                  ),
                                  const SizedBox(height: AppSizes.lg),
                                  SectionHeader(title: 'Grafik Penjualan', subtitle: 'Perkembangan penjualan hari ini'),
                                  const SizedBox(height: AppSizes.md),
                                  if (report.daily.isEmpty) const Text('Belum ada data penjualan.') else SalesBarChart(points: report.daily, height: 200),
                                  const SizedBox(height: AppSizes.lg),
                                  SectionHeader(title: 'Produk Terlaris', subtitle: '30 hari terakhir'),
                                  const SizedBox(height: AppSizes.md),
                                  if (report.bestSellers.isEmpty) const Text('Belum ada produk terjual.') else ...[for (final product in report.bestSellers) InfoRow(label: '${product.productName} (${product.quantity} pcs)', value: Formatters.rupiah(product.revenue))],
                          ],
                        ),
                      ),
        ],
      ),
    ),
  ),
],
),
);
  }
}

class _ProfitHero extends StatelessWidget {
  const _ProfitHero({required this.netProfit, required this.grossProfit});

  final double netProfit;
  final double grossProfit;

  @override
  Widget build(BuildContext context) {
    final positive = netProfit >= 0;

    return Container(padding: const EdgeInsets.all(AppSizes.xl), decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: positive ? [AppColors.toyGreen, const Color(0xFF2FA469)] : [AppColors.coralRed, const Color(0xFFE85F52)]), borderRadius: BorderRadius.circular(AppSizes.radiusLg)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(positive ? Icons.trending_up_rounded : Icons.trending_down_rounded, color: Colors.white, size: 18),
        const SizedBox(width: 6),
        Text(positive ? 'Toko untung' : 'Toko rugi', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
      ]),
      const SizedBox(height: AppSizes.sm),
      Text(Formatters.rupiah(netProfit), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
      const SizedBox(height: 2),
      Text('Laba bersih · laba kotor ${Formatters.rupiah(grossProfit)}', style: const TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w600)),
    ],));
  }
}