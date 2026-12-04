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
import '../../widgets/section_header.dart';
import '../../widgets/state_views.dart';

class PurchaseReportScreen extends StatefulWidget {
  const PurchaseReportScreen({super.key});

  @override
  State<PurchaseReportScreen> createState() => _PurchaseReportScreenState();
}

class _PurchaseReportScreenState extends State<PurchaseReportScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<ReportProvider>().loadPurchases(),
    );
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
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReportProvider>();
    final report = provider.purchases;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pembelian & Stok'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today_rounded),
            tooltip: 'Pilih bulan/tahun',
            onPressed: () async {
              final picked = await showMonthYearPicker(context, initial: context.read<ReportProvider>().customFrom);
              if (picked == null || !mounted) return;
              await context.read<ReportProvider>().loadPurchasesMonth(picked.year, picked.month);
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
                ? const LoadingView(message: 'Menghitung laporan pembelian...')
                : report == null
                    ? ErrorView(
                        message: provider.error ?? 'Laporan belum tersedia.',
                        onRetry: provider.loadPurchases,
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
                                const SectionHeader(title: 'Ringkasan pembelian'),
                                const SizedBox(height: AppSizes.md),
                                InfoRow(label: 'Jumlah pembelian', value: '${report.transactionCount}'),
                                InfoRow(
                                  label: 'Total pembelian',
                                  value: Formatters.rupiah(report.totalPurchases),
                                  emphasized: true,
                                  valueColor: AppColors.coralRed,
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
                                const SectionHeader(title: 'Pembelian per distributor'),
                                const SizedBox(height: AppSizes.md),
                                if (report.bySupplier.isEmpty)
                                  const Text('Belum ada pembelian pada periode ini.')
                                else
                                  for (final supplier in report.bySupplier)
                                    InfoRow(
                                      label: '${supplier.supplier} (${supplier.purchases}x)',
                                      value: Formatters.rupiah(supplier.total),
                                    ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSizes.lg),
                          AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SectionHeader(title: 'Pergerakan stok'),
                                const SizedBox(height: AppSizes.md),
                                InfoRow(label: 'Stok masuk', value: '${report.stockIn}'),
                                InfoRow(label: 'Stok keluar', value: '${report.stockOut}'),
                                InfoRow(label: 'Penyesuaian', value: '${report.stockAdjustment}'),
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
