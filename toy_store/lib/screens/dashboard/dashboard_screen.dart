import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/formatters.dart';
import '../../models/analytics.dart';
import '../../models/dashboard_data.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_page_header.dart';
import '../../widgets/loading_skeleton.dart';
import '../../widgets/sales_bar_chart.dart';
import '../../widgets/stat_tile.dart';
import '../../widgets/state_views.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<DashboardProvider>().load());
  }

  Future<void> _refresh() => context.read<DashboardProvider>().load();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final dashboard = context.watch<DashboardProvider>();
    final data = dashboard.data;

    final isAdmin = auth.isAdmin;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.navy,
          onRefresh: _refresh,
          child: Builder(
            builder: (context) {
              if (data == null && dashboard.loading) {
                return const LoadingSkeleton();
              }

              if (data == null) {
                return ErrorView(
                  message: dashboard.error ?? 'Data dashboard belum tersedia.',
                  onRetry: _refresh,
                );
              }

              return LayoutBuilder(
                builder: (context, constraints) {
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSizes.pagePadding,
                          AppSizes.lg,
                          AppSizes.pagePadding,
                          AppSizes.xxl,
                        ),
                        children: [
                          _Header(name: data.userName, role: auth.role.label),
                          const SizedBox(height: AppSizes.xl),
                          if (auth.isKasir) _KasirHero(data: data),
                          if (isAdmin) _AdminHero(data: data),
                          if (auth.isOwner) _OwnerHero(data: data),
                          const SizedBox(height: AppSizes.lg),
                          _StatGrid(
                            data: data,
                            isKasir: auth.isKasir,
                            showSales: auth.isKasir,
                          ),
                          if (auth.isOwner) ...[
                            const SizedBox(height: AppSizes.md),
                            _ProfitCard(
                              netProfit: data.netProfitMonth ?? 0,
                              grossProfit: data.grossProfitMonth ?? 0,
                              purchasesMonth: data.purchasesMonth,
                              onTap: () => context.go('/reports/profit-loss'),
                            ),
                            const SizedBox(height: AppSizes.lg),
                            _SalesChartCard(chart: data.chart),
                            const SizedBox(height: AppSizes.lg),
                            _BestSellersCard(bestSellers: data.bestSellers, canSeeReports: true),
                          ],
                          if (isAdmin) ...[
                            const SizedBox(height: AppSizes.xl),
                            const AppSectionTitle(
                              title: 'Aksi cepat',
                              subtitle: 'Pekerjaan yang sering dilakukan',
                            ),
                            const SizedBox(height: AppSizes.md),
                            const _QuickActions(),
                          ],
                          const SizedBox(height: AppSizes.xl),
                          _LowStockCard(
                            items: data.lowStockProducts,
                            canManage: auth.canManageMasterData,
                          ),
                          if (isAdmin) ...[
                            const SizedBox(height: AppSizes.lg),
                            _RecentPurchasesCard(purchases: data.recentPurchases),
                          ],
                          const SizedBox(height: AppSizes.lg),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.name, required this.role});

  final String name;
  final String role;

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat pagi';
    if (hour < 15) return 'Selamat siang';
    if (hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'T';

    return AppPageHeader(
      eyebrow: _greeting,
      title: name,
      subtitle: Formatters.date(DateTime.now()),
      actions: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            gradient: AppColors.goldGradient,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.3),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            initial,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
        ),
      ],
      badge: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _RolePill(role: role),
          const SizedBox(width: AppSizes.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.border),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.circle, size: 6, color: AppColors.toyGreen),
                SizedBox(width: 5),
                Text(
                  'Toko aktif',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RolePill extends StatelessWidget {
  const _RolePill({required this.role});

  final String role;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.verified_rounded, size: 11, color: AppColors.primary),
          const SizedBox(width: 4),
          Text(
            role,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _KasirHero extends StatelessWidget {
  const _KasirHero({required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    final stats = data.stats;
    final average = stats.transactionsToday > 0 ? stats.revenueToday / stats.transactionsToday : 0.0;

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
            right: -60,
            top: -50,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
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
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(
                        Icons.storefront_rounded,
                        color: AppColors.primary,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: AppSizes.sm),
                    const Expanded(
                      child: Text(
                        'Siap melayani pembeli?',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFFCBD5E4),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.md),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    Formatters.rupiah(stats.revenueToday),
                    style: const TextStyle(
                      fontSize: 34,
                      height: 1.1,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1.2,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.sm),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${stats.transactionsToday} transaksi hari ini',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.lg),
                Container(
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.12),
                ),
                const SizedBox(height: AppSizes.md),
                Row(
                  children: [
                    Expanded(
                      child: _HeroMetric(
                        label: 'Omzet bulan ini (transaksi Anda)',
                        value: Formatters.rupiah(stats.revenueMonth),
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 30,
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                    const SizedBox(width: AppSizes.lg),
                    Expanded(
                      child: _HeroMetric(
                        label: 'Rata-rata / transaksi',
                        value: Formatters.rupiah(average),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => context.go('/pos'),
                    icon: const Icon(Icons.add_shopping_cart_rounded, size: 17),
                    label: const Text('Transaksi baru'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.navy,
                      minimumSize: const Size.fromHeight(46),
                    ),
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

class _AdminHero extends StatelessWidget {
  const _AdminHero({required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    final stats = data.stats;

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
            right: -46,
            top: -54,
            child: Container(
              width: 168,
              height: 168,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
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
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(
                        Icons.inventory_2_rounded,
                        color: AppColors.primary,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: AppSizes.sm),
                    const Expanded(
                      child: Text(
                        'Kelola stok & pembelian',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFFCBD5E4),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.lg),
                Row(
                  children: [
                    Expanded(
                      child: _AdminMetric(
                        label: 'Stok menipis',
                        value: '${stats.lowStock}',
                        color: AppColors.primaryDark,
                        onTap: () => context.go('/inventory'),
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 40,
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                    Expanded(
                      child: _AdminMetric(
                        label: 'Stok habis',
                        value: '${stats.outOfStock}',
                        color: AppColors.coralRed,
                        onTap: () => context.go('/inventory'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.lg),
                const Divider(height: 1, color: Color(0xFF5A6B85)),
                const SizedBox(height: AppSizes.md),
                Row(
                  children: [
                    Expanded(
                      child: _AdminMetric(
                        label: 'Pembelian terakhir',
                        value: 'Lihat semua',
                        color: AppColors.purple,
                        onTap: () => context.push('/purchases'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => context.push('/purchases/new'),
                    icon: const Icon(Icons.add_shopping_cart_rounded, size: 17),
                    label: const Text('Pembelian baru'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.navy,
                      minimumSize: const Size.fromHeight(46),
                    ),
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

class _OwnerHero extends StatelessWidget {
  const _OwnerHero({required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    final stats = data.stats;
    final average = stats.transactionsToday > 0 ? stats.revenueToday / stats.transactionsToday : 0.0;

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
            right: -46,
            top: -54,
            child: Container(
              width: 168,
              height: 168,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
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
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(
                        Icons.savings_rounded,
                        color: AppColors.primary,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: AppSizes.sm),
                    const Expanded(
                      child: Text(
                        'Keuangan toko',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFFCBD5E4),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.md),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    Formatters.rupiah(stats.revenueToday),
                    style: const TextStyle(
                      fontSize: 34,
                      height: 1.1,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1.2,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.sm),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${stats.transactionsToday} transaksi hari ini',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.lg),
                Container(
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.12),
                ),
                const SizedBox(height: AppSizes.md),
                Row(
                  children: [
                    Expanded(
                      child: _HeroMetric(
                        label: 'Omzet bulan ini',
                        value: Formatters.rupiah(stats.revenueMonth),
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 30,
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                    const SizedBox(width: AppSizes.lg),
                    Expanded(
                      child: _HeroMetric(
                        label: 'Rata-rata / transaksi',
                        value: Formatters.rupiah(average),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => context.go('/reports/sales'),
                    icon: const Icon(Icons.insights_rounded, size: 17),
                    label: const Text('Laporan penjualan'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.navy,
                      minimumSize: const Size.fromHeight(46),
                    ),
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

class _AdminMetric extends StatelessWidget {
  const _AdminMetric({
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w400,
                color: Color(0xFFAEBBD0),
              ),
            ),
            const SizedBox(height: 3),
            Row(
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                    color: color,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: Color(0xFFAEBBD0),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}


class _HeroMetric extends StatelessWidget {
  const _HeroMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w400,
            color: Color(0xFFAEBBD0),
          ),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.3,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}
class _StatGrid extends StatelessWidget {
  const _StatGrid({
    required this.data,
    required this.isKasir,
    required this.showSales,
  });

  final DashboardData data;
  final bool isKasir;
  final bool showSales;

  @override
  Widget build(BuildContext context) {
    final stats = data.stats;

    final tiles = <Widget>[
      if (showSales)
        StatTile(
          label: 'Transaksi hari ini',
          value: '${stats.transactionsToday}',
          icon: Icons.receipt_long_rounded,
          color: AppColors.skyBlue,
          background: AppColors.blueSoft,
        ),
      if (!isKasir)
        StatTile(
          label: 'Produk aktif',
          value: '${stats.products}',
          icon: Icons.toys_rounded,
          color: AppColors.purple,
          background: AppColors.purpleSoft,
        ),
      if (!isKasir)
        StatTile(
          label: 'Kategori',
          value: '${stats.categories}',
          icon: Icons.category_rounded,
          color: AppColors.primaryDark,
          background: AppColors.yellowSoft,
        ),
      StatTile(
        label: 'Stok aman',
        value: '${stats.safeStock}',
        icon: Icons.check_circle_rounded,
        color: AppColors.toyGreen,
        background: AppColors.greenSoft,
      ),
      StatTile(
        label: 'Stok menipis',
        value: '${stats.lowStock}',
        icon: Icons.warning_amber_rounded,
        color: AppColors.primaryDark,
        background: AppColors.yellowSoft,
        onTap: isKasir ? null : () => context.go('/inventory'),
      ),
      StatTile(
        label: 'Stok habis',
        value: '${stats.outOfStock}',
        icon: Icons.remove_shopping_cart_rounded,
        color: AppColors.coralRed,
        background: AppColors.redSoft,
        onTap: isKasir ? null : () => context.go('/inventory'),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 10.0;
        final columns = constraints.maxWidth < 560
            ? 2
            : constraints.maxWidth < 900
                ? 3
                : tiles.length;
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
class _ProfitCard extends StatelessWidget {
  const _ProfitCard({
    required this.netProfit,
    required this.grossProfit,
    required this.purchasesMonth,
    required this.onTap,
  });

  final double netProfit;
  final double grossProfit;
  final double? purchasesMonth;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final positive = netProfit >= 0;

    return AppCard(
      onTap: onTap,
      color: positive ? AppColors.greenSoft : AppColors.redSoft,
      borderColor: positive
          ? AppColors.toyGreen.withValues(alpha: 0.25)
          : AppColors.coralRed.withValues(alpha: 0.25),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: positive ? AppColors.toyGreen : AppColors.coralRed,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              positive ? Icons.payments_rounded : Icons.trending_down_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Laba bersih bulan ini',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    Formatters.rupiah(netProfit),
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                      color: positive ? AppColors.toyGreen : AppColors.coralRed,
                    ),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'Laba kotor ${Formatters.rupiah(grossProfit)} · pembelian ${Formatters.rupiah(purchasesMonth ?? 0)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _SalesChartCard extends StatelessWidget {
  const _SalesChartCard({required this.chart});

  final List<ChartPoint> chart;

  @override
  Widget build(BuildContext context) {
    final total = chart.fold<double>(0, (sum, point) => sum + point.total);
    final average = chart.isEmpty ? 0.0 : total / chart.length;
    ChartPoint? peak;
    for (final point in chart) {
      if (peak == null || point.total > peak.total) peak = point;
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppSectionTitle(
            title: 'Penjualan 7 hari terakhir',
            subtitle: 'Omzet harian dari server',
          ),
          const SizedBox(height: AppSizes.md),
          Wrap(
            spacing: AppSizes.sm,
            runSpacing: AppSizes.sm,
            children: [
              _MiniStat(
                icon: Icons.savings_outlined,
                label: 'Total',
                value: Formatters.rupiah(total),
              ),
              _MiniStat(
                icon: Icons.show_chart_rounded,
                label: 'Rata-rata',
                value: Formatters.rupiah(average),
              ),
              if (peak != null)
                _MiniStat(
                  icon: Icons.bolt_rounded,
                  label: 'Puncak',
                  value: Formatters.shortDate(peak.date),
                ),
            ],
          ),
          const SizedBox(height: AppSizes.lg),
          SalesBarChart(points: chart),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.textSecondary),
          const SizedBox(width: 5),
          Text(
            '$label ',
            style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _BestSellersCard extends StatelessWidget {
  const _BestSellersCard({required this.bestSellers, required this.canSeeReports});

  final List<TopProduct> bestSellers;
  final bool canSeeReports;

  @override
  Widget build(BuildContext context) {
    final maxQuantity = bestSellers.fold<int>(
      0,
      (max, product) => product.quantity > max ? product.quantity : max,
    );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSectionTitle(
            title: 'Produk terlaris',
            subtitle: '30 hari terakhir',
            actionLabel: canSeeReports ? 'Laporan' : null,
            onAction: canSeeReports ? () => context.go('/reports/sales') : null,
          ),
          const SizedBox(height: AppSizes.md),
          if (bestSellers.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSizes.lg),
              child: Text(
                'Belum ada penjualan pada periode ini.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            )
          else
            for (var index = 0; index < bestSellers.length; index++) ...[
              _BestSellerRow(
                rank: index + 1,
                product: bestSellers[index],
                maxQuantity: maxQuantity,
              ),
              if (index < bestSellers.length - 1) const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _BestSellerRow extends StatelessWidget {
  const _BestSellerRow({
    required this.rank,
    required this.product,
    required this.maxQuantity,
  });

  final int rank;
  final TopProduct product;
  final int maxQuantity;

  @override
  Widget build(BuildContext context) {
    final progress = maxQuantity <= 0 ? 0.0 : product.quantity / maxQuantity;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: rank == 1 ? AppColors.primary : AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '$rank',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: rank == 1 ? AppColors.navy : AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: AppSizes.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      product.productName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${product.quantity} pcs',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 4,
                  backgroundColor: AppColors.surfaceMuted,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    rank == 1 ? AppColors.primary : AppColors.navySoft.withValues(alpha: 0.65),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                Formatters.rupiah(product.revenue),
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.toyGreen,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RecentPurchasesCard extends StatelessWidget {
  const _RecentPurchasesCard({required this.purchases});

  final List<RecentPurchase> purchases;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSectionTitle(
            title: 'Pembelian terakhir',
            subtitle: 'Barang masuk terbaru dari distributor',
            actionLabel: 'Lihat semua',
            onAction: () => context.go('/purchases'),
          ),
          const SizedBox(height: AppSizes.md),
          if (purchases.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSizes.md),
              child: Text(
                'Belum ada pembelian yang dikonfirmasi.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            )
          else
            for (var index = 0; index < purchases.length; index++) ...[
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.purpleSoft,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(Icons.local_shipping_rounded, color: AppColors.purple, size: 17),
                  ),
                  const SizedBox(width: AppSizes.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          purchases[index].invoiceNumber,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
                        ),
                        Text(
                          '${purchases[index].supplierName ?? '-'} · ${Formatters.date(purchases[index].purchasedAt)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSizes.sm),
                  Text(
                    Formatters.rupiah(purchases[index].total),
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                ],
              ),
              if (index < purchases.length - 1) const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final actions = [
      (icon: Icons.add_box_rounded, label: 'Produk baru', color: AppColors.skyBlue, path: '/inventory/new'),
      (icon: Icons.local_shipping_rounded, label: 'Pembelian', color: AppColors.purple, path: '/purchases/new'),
      (icon: Icons.add_chart_rounded, label: 'Stok masuk', color: AppColors.toyGreen, path: '/stock/movement'),
      (icon: Icons.category_rounded, label: 'Kategori', color: AppColors.primaryDark, path: '/categories'),
    ];

    return Row(
      children: [
        for (final action in actions)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: action == actions.last ? 0 : AppSizes.sm),
              child: AppCard(
                onTap: () => context.push(action.path),
                padding: const EdgeInsets.symmetric(vertical: AppSizes.md, horizontal: AppSizes.xs),
                child: Column(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: action.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(action.icon, color: action.color, size: 18),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      action.label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _LowStockCard extends StatelessWidget {
  const _LowStockCard({required this.items, required this.canManage});

  final List<LowStockItem> items;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSectionTitle(
            title: 'Stok menipis',
            subtitle: 'Segera lakukan restock',
            actionLabel: canManage ? 'Kelola stok' : null,
            onAction: canManage ? () => context.go('/inventory') : null,
          ),
          const SizedBox(height: AppSizes.md),
          if (items.isEmpty)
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
            for (var index = 0; index < items.length; index++) ...[
              _LowStockRow(item: items[index], canManage: canManage),
              if (index < items.length - 1)
                const Divider(height: 20, color: AppColors.border),
            ],
        ],
      ),
    );
  }
}

class _LowStockRow extends StatelessWidget {
  const _LowStockRow({required this.item, required this.canManage});

  final LowStockItem item;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final empty = item.stock <= 0;

    return InkWell(
      onTap: canManage ? () => context.go('/inventory') : null,
      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: empty ? AppColors.redSoft : AppColors.yellowSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              empty ? Icons.remove_shopping_cart_rounded : Icons.warning_amber_rounded,
              size: 16,
              color: empty ? AppColors.coralRed : AppColors.primaryDark,
            ),
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 12.5,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'SKU ${item.sku} · min ${item.minStock}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: empty ? AppColors.redSoft : AppColors.yellowSoft,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              empty ? 'Habis' : '${item.stock} pcs',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 10,
                color: empty ? AppColors.coralRed : AppColors.primaryDark,
              ),
            ),
          ),
          if (canManage) ...[
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textSecondary),
          ],
        ],
      ),
    );
  }
}
