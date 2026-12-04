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

class SalesReportScreen extends StatefulWidget {
  const SalesReportScreen({super.key});

  @override
  State<SalesReportScreen> createState() => _SalesReportScreenState();
}

class _SalesReportScreenState extends State<SalesReportScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<ReportProvider>().loadSales());
  }

  Future<void> _changeRange(ReportRange range) async {
    final provider = context.read<ReportProvider>();

    if (range == ReportRange.custom) {
      final now = DateTime.now();
      final from = await UiFeedback.pickDate(context, initial: now.subtract(const Duration(days: 7)));
      if (from == null || !mounted) return;
      final to = await UiFeedback.pickDate(context, initial: now, last: now);
      if (to == null || !mounted) return;

      await provider.setRange(ReportRange.custom, from: from, to: to);
    } else {
      await provider.setRange(range);
    }

    if (!mounted) return;
    await provider.loadSales();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReportProvider>();
    final report = provider.sales;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Penjualan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today_rounded),
            tooltip: 'Pilih bulan/tahun',
            onPressed: () async {
              final picked = await showMonthYearPicker(context, initial: context.read<ReportProvider>().customFrom);
              if (picked == null || !mounted) return;
              await context.read<ReportProvider>().loadSalesMonth(picked.year, picked.month);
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
                ? const LoadingView(message: 'Menghitung laporan penjualan...')
                : report == null
                    ? ErrorView(
                        message: provider.error ?? 'Laporan belum tersedia.',
                        onRetry: provider.loadSales,
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSizes.pagePadding,
                          0,
                          AppSizes.pagePadding,
                          AppSizes.xxl,
                        ),
                        children: [
                          AppCard(
                            child: Column(
                              children: [
                                const SectionHeader(title: 'Ringkasan penjualan'),
                                const SizedBox(height: AppSizes.md),
                                InfoRow(label: 'Jumlah transaksi', value: '${report.transactions}'),
                                InfoRow(label: 'Penjualan kotor', value: Formatters.rupiah(report.grossSales)),
                                InfoRow(label: 'Diskon', value: '- ${Formatters.rupiah(report.discount)}'),
                                InfoRow(
                                  label: 'Penjualan bersih',
                                  value: Formatters.rupiah(report.netSales),
                                  emphasized: true,
                                  valueColor: AppColors.toyGreen,
                                ),
                                InfoRow(
                                  label: 'Rata-rata per transaksi',
                                  value: Formatters.rupiah(report.averagePerTransaction),
                                ),
                                InfoRow(
                                  label: 'Periode',
                                  value:
                                      '${Formatters.date(report.period.from)} - ${Formatters.date(report.period.to)}',
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSizes.lg),
                          AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SectionHeader(title: 'Grafik harian'),
                                const SizedBox(height: AppSizes.lg),
                                SalesBarChart(points: report.daily, height: 200),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSizes.lg),
                          AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SectionHeader(title: 'Metode pembayaran'),
                                const SizedBox(height: AppSizes.md),
                                if (report.byPaymentMethod.isEmpty)
                                  const Text('Belum ada transaksi.')
                                else
                                  for (final method in report.byPaymentMethod)
                                    InfoRow(
                                      label: '${method.label} (${method.transactions}x)',
                                      value: Formatters.rupiah(method.total),
                                    ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSizes.lg),
                          AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SectionHeader(title: 'Produk terlaris'),
                                const SizedBox(height: AppSizes.md),
                                if (report.topProducts.isEmpty)
                                  const Text('Belum ada produk terjual.')
                                else
                                  for (var i = 0; i < report.topProducts.length; i++)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 5),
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
                                              report.topProducts[i].productName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                            ),
                                          ),
                                          Text(
                                            '${report.topProducts[i].quantity} pcs',
                                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                                          ),
                                          const SizedBox(width: AppSizes.sm),
                                          SizedBox(
                                            width: 92,
                                            child: Text(
                                              Formatters.rupiah(report.topProducts[i].revenue),
                                              textAlign: TextAlign.right,
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.toyGreen,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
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
