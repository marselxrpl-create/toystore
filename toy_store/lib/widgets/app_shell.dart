import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_sizes.dart';
import '../providers/auth_provider.dart';

class _Destination {
  const _Destination({
    required this.path,
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.aliases = const [],
  });

  final String path;
  final String label;
  final IconData icon;
  final IconData activeIcon;

  /// Halaman turunan yang tetap dianggap bagian dari menu ini, misalnya
  /// halaman kategori yang masih termasuk area stok.
  final List<String> aliases;

  bool matches(String location) {
    if (location == path || location.startsWith('$path/')) return true;
    return aliases.any(
      (alias) => location == alias || location.startsWith('$alias/'),
    );
  }
}

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child, required this.location});

  final Widget child;
  final String location;

  /// Menu disusun mengikuti peran pengguna:
  /// kasir hanya melayani penjualan, sedangkan admin dan owner bekerja di
  /// manajemen stok, pembelian, dan laporan.
  List<_Destination> _destinations(AuthProvider auth) {
    return [
      const _Destination(
        path: '/dashboard',
        label: 'Beranda',
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
      ),
      if (auth.isKasir)
        const _Destination(
          path: '/pos',
          label: 'Kasir',
          icon: Icons.point_of_sale_outlined,
          activeIcon: Icons.point_of_sale_rounded,
        ),
      if (auth.canManageMasterData) ...[
        const _Destination(
          path: '/inventory',
          label: 'Stok',
          icon: Icons.inventory_2_outlined,
          activeIcon: Icons.inventory_2_rounded,
          aliases: ['/categories'],
        ),
        const _Destination(
          path: '/purchases',
          label: 'Beli',
          icon: Icons.shopping_bag_outlined,
          activeIcon: Icons.shopping_bag_rounded,
          aliases: ['/suppliers'],
        ),
      ],
      if (auth.canManageMasterData)
        const _Destination(
          path: '/stock/history',
          label: 'Riwayat Stok',
          icon: Icons.history_rounded,
          activeIcon: Icons.history_toggle_off_rounded,
        ),
      if (auth.isOwner)
        const _Destination(
          path: '/reports',
          label: 'Laporan',
          icon: Icons.insights_outlined,
          activeIcon: Icons.insights_rounded,
        ),
      const _Destination(
        path: '/profile',
        label: 'Profil',
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final destinations = _destinations(auth);
    final index = destinations.indexWhere(
      (destination) => destination.matches(location),
    );

    void go(int selected) => context.go(destinations[selected].path);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= AppSizes.desktopBreakpoint;

        if (isDesktop) {
          return Scaffold(
            body: Row(
              children: [
                _SideNavigation(
                  destinations: destinations,
                  selectedIndex: index < 0 ? 0 : index,
                  onSelected: go,
                ),
                const VerticalDivider(width: 1, color: AppColors.border),
                Expanded(child: child),
              ],
            ),
          );
        }

        return Scaffold(
          body: child,
          bottomNavigationBar: _BottomNavigation(
            destinations: destinations,
            selectedIndex: index < 0 ? 0 : index,
            onSelected: go,
          ),
        );
      },
    );
  }
}

class _BottomNavigation extends StatelessWidget {
  const _BottomNavigation({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<_Destination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.05),
            blurRadius: 24,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
          child: Row(
            children: [
              for (var index = 0; index < destinations.length; index++)
                Expanded(
                  child: _BottomNavItem(
                    destination: destinations[index],
                    selected: index == selectedIndex,
                    onTap: () => onSelected(index),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final _Destination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? AppColors.yellowSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: Icon(
                  selected ? destination.activeIcon : destination.icon,
                  key: ValueKey(selected),
                  size: 22,
                  color: selected ? AppColors.navy : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                destination.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.navy : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SideNavigation extends StatelessWidget {
  const _SideNavigation({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<_Destination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: AppSizes.lg),
      child: SafeArea(
        right: false,
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: AppColors.goldGradient,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(
                Icons.toys_rounded,
                color: AppColors.navy,
                size: 24,
              ),
            ),
            const SizedBox(height: AppSizes.xl),
            for (var index = 0; index < destinations.length; index++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: _SideNavItem(
                  destination: destinations[index],
                  selected: index == selectedIndex,
                  onTap: () => onSelected(index),
                ),
              ),
            const Spacer(),
            Tooltip(
              message: 'Toy Store Management',
              child: Container(width: 36, height: 1, color: AppColors.border),
            ),
          ],
        ),
      ),
    );
  }
}

class _SideNavItem extends StatelessWidget {
  const _SideNavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final _Destination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: destination.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 68,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.yellowSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          ),
          child: Column(
            children: [
              Icon(
                selected ? destination.activeIcon : destination.icon,
                size: 21,
                color: selected ? AppColors.navy : AppColors.textSecondary,
              ),
              const SizedBox(height: 4),
              Text(
                destination.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.navy : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
