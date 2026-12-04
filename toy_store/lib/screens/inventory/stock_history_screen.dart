import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/formatters.dart';
import '../../models/stock_movement.dart';
import '../../providers/auth_provider.dart';
import '../../providers/stock_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_fields.dart';
import '../../widgets/state_views.dart';

class StockHistoryScreen extends StatefulWidget {
  const StockHistoryScreen({super.key});

  @override
  State<StockHistoryScreen> createState() => _StockHistoryScreenState();
}

class _StockHistoryScreenState extends State<StockHistoryScreen> {
  final _scrollController = ScrollController();
  String _type = '';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
        context.read<StockProvider>().loadMore();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final productId = int.tryParse(GoRouterState.of(context).uri.queryParameters['productId'] ?? '');
      context.read<StockProvider>().load(productId: productId);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StockProvider>();
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Stok'),
        actions: [
          if (auth.isAdmin)
            IconButton(
              onPressed: () => context.push('/stock/movement'),
              icon: const Icon(Icons.add_rounded),
              tooltip: 'Catat pergerakan stok',
            ),
        ],
      ),
      body: Column(
        children: [
          AppFilterChipBar(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
            children: [
              for (final filter in const [
                ('', 'Semua'),
                ('in', 'Masuk'),
                ('out', 'Keluar'),
                ('adjustment', 'Penyesuaian'),
              ])
                AppFilterChip(
                  label: filter.$2,
                  selected: _type == filter.$1,
                  onTap: () {
                    setState(() {
                      _type = filter.$1;
                    });
                    provider.load(type: filter.$1);
                  },
                ),
            ],
          ),
          const SizedBox(height: AppSizes.sm),
          Expanded(
            child: Builder(
              builder: (context) {
                if (provider.loading && provider.movements.isEmpty) {
                  return const LoadingView(message: 'Memuat riwayat stok...');
                }

                if (provider.movements.isEmpty) {
                  if (provider.error != null) {
                    return ErrorView(
                      message: provider.error!,
                      onRetry: () => provider.load(type: _type),
                    );
                  }
                  return const EmptyState(
                    title: 'Belum ada pergerakan stok',
                    message: 'Pergerakan stok dari penjualan, pembelian, dan penyesuaian akan muncul di sini.',
                    icon: Icons.swap_vert_rounded,
                  );
                }

                return RefreshIndicator(
                  color: AppColors.skyBlue,
                  onRefresh: () => provider.load(type: _type),
                  child: ListView.separated(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 0, AppSizes.pagePadding, AppSizes.xxl),
                    itemCount: provider.movements.length,
                    separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
                    itemBuilder: (context, index) => _MovementTile(movement: provider.movements[index]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MovementTile extends StatelessWidget {
  const _MovementTile({required this.movement});

  final StockMovement movement;

  @override
  Widget build(BuildContext context) {
    final incoming = movement.isIncoming;
    final color = incoming ? AppColors.toyGreen : AppColors.coralRed;

    return AppCard(
      padding: const EdgeInsets.all(AppSizes.md),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: incoming ? AppColors.greenSoft : AppColors.redSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              incoming ? Icons.south_west_rounded : Icons.north_east_rounded,
              color: color,
              size: 18,
            ),
          ),
          const SizedBox(width: AppSizes.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  movement.productName ?? 'Produk #${movement.productId}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 1),
                Text(
                  '${movement.typeLabel} · ${movement.reason ?? 'tanpa catatan'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  '${Formatters.dateTime(movement.createdAt)} · ${movement.userName ?? '-'}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Text(
            '${movement.quantity > 0 ? '+' : ''}${movement.quantity}',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: color),
          ),
        ],
      ),
    );
  }
}
