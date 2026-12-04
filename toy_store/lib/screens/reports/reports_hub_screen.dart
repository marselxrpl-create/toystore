import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui_feedback.dart';
import '../../models/analytics.dart';
import '../../models/reports.dart';
import '../../providers/auth_provider.dart';
import '../../providers/report_provider.dart';
import '../../repositories/report_repository.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_page_header.dart';
import '../../widgets/loading_skeleton.dart';
import '../../widgets/period_selector.dart';
import '../../widgets/sales_bar_chart.dart';
import '../../widgets/stat_tile.dart';

class ReportsHubScreen extends StatefulWidget {
  const ReportsHubScreen({super.key});

  @override
  State<ReportsHubScreen> createState() => _ReportsHubScreenState();
}

class _ReportsHubScreenState extends State<ReportsHubScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAll());
  }

  Future<void> _loadAll() async {
    final provider = context.read<ReportProvider>();
    final isOwner = context.read<AuthProvider>().isOwner;

    await provider.loadSales();
    if (!mounted) return;
    await provider.loadStock();
    if (!mounted) return;
    if (isOwner) {
      await provider.loadProfitLoss();
    }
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
    await _loadAll();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final provider = context.watch<ReportProvider>();
    final sales = provider.sales;
    final stock = provider.stock;
    final profit = auth.isOwner ? provider.profitLoss : null;
    final initialLoading = provider.loading && sales == null && stock == null;

    final entries = _entries(auth.isOwner);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
            child: RefreshIndicator(
              color: AppColors.navy,
              onRefresh: _loadAll,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.pagePadding,
                  AppSizes.md,
                  AppSizes.pagePadding,
                  AppSizes.xxl,
                ),
                children: [
                  AppPageHeader(
                    eyebrow: 'Analitik toko',
                    title: 'Laporan',
                    subtitle: 'Pantau penjualan, stok, dan kesehatan keuangan toko',
                    actions: [
                      AppIconButton(
                        icon: Icons.refresh_rounded,
                        tooltip: 'Muat ulang laporan',
                        onPressed: _loadAll,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.lg),
                  PeriodSelector(
                    selected: provider.range,
                    onChanged: _changeRange,
                    customLabel: provider.usingCustomRange
                        ? '${Formatters.shortDate(provider.customFrom!)} - ${Formatters.shortDate(provider.customTo!)}'
                        : null,
                  ),
                  const SizedBox(height: AppSizes.lg),
                  _SummaryHero(sales: sales, loading: initialLoading),
                  const SizedBox(height: AppSizes.md),
                  _KpiGrid(
                    sales: sales,
                    stock: stock,
                    profit: profit,
                    isOwner: auth.isOwner,
                    loading: initialLoading,
                  ),
                  const SizedBox(height: AppSizes.xl),
                  _RevenueChartCard(sales: sales, stock: stock, loading: initialLoading),
                  const SizedBox(height: AppSizes.xl),
                  AppSectionTitle(
                    title: 'Laporan penjualan',
                    subtitle: 'Omzet, diskon, metode bayar, dan produk terlaris',
                  ),
                  const SizedBox(height: AppSizes.md),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 720;
                      final spacing = AppSizes.md;
                      final width = wide ? (constraints.maxWidth - spacing) / 2 : constraints.maxWidth;

                      return Wrap(
                        spacing: spacing,
                        runSpacing: spacing,
                        children: [
                          for (final entry in entries)
                            SizedBox(
                              width: width,
                              child: _ReportEntryCard(entry: entry),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: AppSizes.xl),
                  _StockInsightCard(stock: stock, loading: initialLoading),
                  if (provider.error != null) ...[
                    const SizedBox(height: AppSizes.lg),
                    Container(
                      padding: const EdgeInsets.all(AppSizes.md),
                      decoration: BoxDecoration(
                        color: AppColors.redSoft,
                        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline_rounded, size: 17, color: AppColors.coralRed),
                          const SizedBox(width: AppSizes.sm),
                          Expanded(
                            child: Text(
                              provider.error!,
                              style: const TextStyle(fontSize: 11.5, color: AppColors.coralRed),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSizes.lg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<_ReportEntry> _entries(bool isOwner) {
    return [
      if (isOwner) ...[
        _ReportEntry(
          title: 'Laba / Rugi',
          subtitle: 'HPP, laba kotor, biaya operasional, dan laba bersih',
          icon: Icons.insights_rounded,
          color: AppColors.toyGreen,
          background: AppColors.greenSoft,
          path: '/reports/profit-loss',
          ownerOnly: true,
          tag: 'Keuangan',
        ),
        _ReportEntry(
          title: 'Biaya Operasional',
          subtitle: 'Catat listrik, gaji, dan biaya toko lainnya',
          icon: Icons.receipt_rounded,
          color: AppColors.primaryDark,
          background: AppColors.yellowSoft,
          path: '/expenses',
          ownerOnly: true,
          tag: 'Keuangan',
        ),
      ],
      _ReportEntry(
        title: 'Laporan Penjualan',
        subtitle: 'Omzet, diskon, metode bayar, dan produk terlaris',
        icon: Icons.point_of_sale_rounded,
        color: AppColors.skyBlue,
        background: AppColors.blueSoft,
        path: '/reports/sales',
        ownerOnly: false,
        tag: 'Penjualan',
      ),
      _ReportEntry(
        title: 'Pembelian & Stok',
        subtitle: 'Pembelian per distributor dan pergerakan stok',
        icon: Icons.local_shipping_rounded,
        color: AppColors.purple,
        background: AppColors.purpleSoft,
        path: '/reports/purchases',
        ownerOnly: false,
        tag: 'Persediaan',
      ),
      _ReportEntry(
        title: 'Riwayat Penjualan',
        subtitle: 'Semua nota yang pernah dibuat kasir',
        icon: Icons.history_rounded,
        color: AppColors.coralRed,
        background: AppColors.redSoft,
        path: '/sales-history',
        ownerOnly: false,
        tag: 'Transaksi',
      ),
    ].where((entry) => !entry.ownerOnly || isOwner).toList(growable: false);
  }
}

class _ReportEntry {
  const _ReportEntry({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.background,
    required this.path,
    required this.ownerOnly,
    required this.tag,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color background;
  final String path;
  final bool ownerOnly;
  final String tag;
}

class _SummaryHero extends StatelessWidget {
  const _SummaryHero({required this.sales, required this.loading});

  final SalesReport? sales;
  final bool loading;

  String _periodLabel() {
    if (sales == null) return 'Ringkasan periode';
    return '${Formatters.date(sales!.period.from)} - ${Formatters.date(sales!.period.to)}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.navyGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppColors.floatingShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -50,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 22,
            bottom: 18,
            child: Icon(
              Icons.insights_rounded,
              size: 92,
              color: Colors.white.withValues(alpha: 0.05),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSizes.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.calendar_month_rounded, size: 11, color: AppColors.primary),
                          const SizedBox(width: 4),
                          Text(
                            _periodLabel(),
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w500,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.md),
                const Text(
                  'Penjualan bersih',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFFB9C4D6),
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 2),
                if (loading && sales == null)
                  const Shimmer(child: SkeletonBox(width: 190, height: 34, radius: 10))
                else
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      Formatters.rupiah(sales?.netSales ?? 0),
                      style: const TextStyle(
                        fontSize: 31,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1.1,
                        color: Colors.white,
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.receipt_long_rounded, size: 13, color: AppColors.primary),
                    const SizedBox(width: 5),
                    Text(
                      '${sales?.transactions ?? 0} transaksi',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFFD7DFEA),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: AppSizes.md),
                    Container(width: 1, height: 12, color: Colors.white.withValues(alpha: 0.2)),
                    const SizedBox(width: AppSizes.md),
                    Expanded(
                      child: Text(
                        'Rata-rata ${Formatters.rupiah(sales?.averagePerTransaction ?? 0)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFFD7DFEA),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({
    required this.sales,
    required this.stock,
    required this.profit,
    required this.isOwner,
    required this.loading,
  });

  final SalesReport? sales;
  final StockReport? stock;
  final ProfitLossReport? profit;
  final bool isOwner;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final tiles = <Widget>[
      StatTile(
        label: 'Transaksi',
        value: '${sales?.transactions ?? 0}',
        icon: Icons.receipt_long_rounded,
        color: AppColors.skyBlue,
        background: AppColors.blueSoft,
      ),
      StatTile(
        label: 'Diskon diberikan',
        value: Formatters.rupiah(sales?.discount ?? 0),
        icon: Icons.percent_rounded,
        color: AppColors.primaryDark,
        background: AppColors.yellowSoft,
      ),
      StatTile(
        label: isOwner ? 'Laba kotor' : 'Nilai persediaan',
        value: Formatters.rupiah(isOwner ? (profit?.grossProfit ?? 0) : (stock?.inventoryValue ?? 0)),
        icon: isOwner ? Icons.trending_up_rounded : Icons.inventory_2_rounded,
        color: isOwner ? AppColors.toyGreen : AppColors.purple,
        background: isOwner ? AppColors.greenSoft : AppColors.purpleSoft,
      ),
      StatTile(
        label: 'Stok menipis',
        value: '${stock?.lowStockCount ?? 0}',
        icon: Icons.warning_amber_rounded,
        color: AppColors.coralRed,
        background: AppColors.redSoft,
        footnote: '${stock?.outOfStockCount ?? 0} produk habis',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 10.0;
        final columns = constraints.maxWidth < 520 ? 2 : 4;
        final width = (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final tile in tiles)
              SizedBox(
                width: width,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 126),
                  child: tile,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _RevenueChartCard extends StatelessWidget {
  const _RevenueChartCard({
    required this.sales,
    required this.stock,
    required this.loading,
  });

  final SalesReport? sales;
  final StockReport? stock;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final topProducts = sales?.topProducts ?? const [];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 820;

        final chartCard = AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppSectionTitle(
                title: 'Tren omzet',
                subtitle: 'Pergerakan penjualan pada periode terpilih',
              ),
              const SizedBox(height: AppSizes.lg),
              if (loading && sales == null)
                const Shimmer(child: SkeletonBox(height: 190, radius: AppSizes.radiusMd))
              else
                SalesBarChart(points: sales?.daily ?? const [], height: 200),
            ],
          ),
        );

        final topCard = AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppSectionTitle(
                title: 'Produk teratas',
                subtitle: 'Paling banyak terjual',
              ),
              const SizedBox(height: AppSizes.md),
              if (loading && sales == null)
                const Shimmer(
                  child: Column(
                    children: [
                      SkeletonBox(height: 36, radius: 10),
                      SizedBox(height: 8),
                      SkeletonBox(height: 36, radius: 10),
                      SizedBox(height: 8),
                      SkeletonBox(height: 36, radius: 10),
                    ],
                  ),
                )
              else if (topProducts.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSizes.lg),
                  child: Text(
                    'Belum ada produk terjual pada periode ini.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                )
              else
                for (var index = 0; index < topProducts.take(4).length; index++) ...[
                  _TopProductRow(rank: index + 1, product: topProducts[index]),
                  if (index < topProducts.take(4).length - 1) const SizedBox(height: 12),
                ],
              const SizedBox(height: AppSizes.md),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.inventory_2_outlined, size: 14, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${stock?.totalStock ?? 0} pcs stok · ${stock?.products ?? 0} produk',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

        if (!wide) {
          return Column(
            children: [
              chartCard,
              const SizedBox(height: AppSizes.md),
              topCard,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: chartCard),
            const SizedBox(width: AppSizes.md),
            Expanded(flex: 2, child: topCard),
          ],
        );
      },
    );
  }
}

class _TopProductRow extends StatelessWidget {
  const _TopProductRow({required this.rank, required this.product});

  final int rank;
  final TopProduct product;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: rank == 1 ? AppColors.primary : AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Text(
            '$rank',
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: rank == 1 ? AppColors.navy : AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: AppSizes.sm),
        Expanded(
          child: Text(
            product.productName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '${product.quantity} pcs',
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _ReportEntryCard extends StatelessWidget {
  const _ReportEntryCard({required this.entry});

  final _ReportEntry entry;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      // Laporan berada di dalam shell (memakai navbar), sedangkan halaman
      // keuangan/transaksi dibuka sebagai halaman tersendiri dengan tombol kembali.
      onTap: () => entry.path.startsWith('/reports/')
          ? context.go(entry.path)
          : context.push(entry.path),
      padding: const EdgeInsets.all(AppSizes.lg),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: entry.background,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(entry.icon, color: entry.color, size: 21),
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
                        entry.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                          letterSpacing: -0.2,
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
                        entry.tag,
                        style: const TextStyle(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  entry.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.sm),
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(Icons.arrow_forward_rounded, size: 15, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _StockInsightCard extends StatelessWidget {
  const _StockInsightCard({required this.stock, required this.loading});

  final StockReport? stock;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final items = stock?.lowStock ?? const [];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSectionTitle(
            title: 'Perlu perhatian',
            subtitle: 'Produk yang perlu segera di-restock',
            actionLabel: 'Laporan stok',
            onAction: () => context.go('/reports/purchases'),
          ),
          const SizedBox(height: AppSizes.md),
          if (loading && stock == null)
            const Shimmer(
              child: Column(
                children: [
                  SkeletonBox(height: 34, radius: 10),
                  SizedBox(height: 8),
                  SkeletonBox(height: 34, radius: 10),
                ],
              ),
            )
          else if (items.isEmpty)
            Container(
              padding: const EdgeInsets.all(AppSizes.md),
              decoration: BoxDecoration(
                color: AppColors.greenSoft,
                borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle_rounded, size: 17, color: AppColors.toyGreen),
                  SizedBox(width: AppSizes.sm),
                  Expanded(
                    child: Text(
                      'Semua stok dalam kondisi aman.',
                      style: TextStyle(fontSize: 12, color: AppColors.toyGreen),
                    ),
                  ),
                ],
              ),
            )
          else
            for (var index = 0; index < items.take(4).length; index++) ...[
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: items[index].stock <= 0 ? AppColors.coralRed : AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSizes.sm),
                  Expanded(
                    child: Text(
                      items[index].name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'min ${items[index].minStock}',
                    style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                  ),
                  const SizedBox(width: AppSizes.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: items[index].stock <= 0 ? AppColors.redSoft : AppColors.yellowSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      items[index].stock <= 0 ? 'Habis' : '${items[index].stock} pcs',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: items[index].stock <= 0 ? AppColors.coralRed : AppColors.primaryDark,
                      ),
                    ),
                  ),
                ],
              ),
              if (index < items.take(4).length - 1) const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}
