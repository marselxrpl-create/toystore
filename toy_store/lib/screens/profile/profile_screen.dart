import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/ui_feedback.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_page_header.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;

    final activityItems = <_MenuData>[
      _MenuData(
        icon: Icons.receipt_long_rounded,
        color: AppColors.skyBlue,
        background: AppColors.blueSoft,
        title: 'Riwayat Penjualan',
        subtitle: 'Lihat nota yang pernah dibuat',
        onTap: () => context.push('/sales-history'),
      ),
      if (auth.isOwner) ...[
        _MenuData(
          icon: Icons.receipt_rounded,
          color: AppColors.primaryDark,
          background: AppColors.yellowSoft,
          title: 'Biaya Operasional',
          subtitle: 'Catat pengeluaran toko',
          onTap: () => context.push('/expenses'),
        ),
        _MenuData(
          icon: Icons.manage_accounts_rounded,
          color: AppColors.purple,
          background: AppColors.purpleSoft,
          title: 'Kelola Pengguna',
          subtitle: 'Atur akun owner, admin, dan kasir',
          onTap: () => context.push('/users'),
        ),
      ],
      if (auth.canManageMasterData) ...[
        _MenuData(
          icon: Icons.local_shipping_rounded,
          color: AppColors.toyGreen,
          background: AppColors.greenSoft,
          title: 'Data Distributor',
          subtitle: 'Kelola pemasok barang',
          onTap: () => context.go('/suppliers'),
        ),
        _MenuData(
          icon: Icons.inventory_2_rounded,
          color: AppColors.coralRed,
          background: AppColors.redSoft,
          title: 'Pembelian',
          subtitle: 'Draft dan riwayat pembelian',
          onTap: () => context.go('/purchases'),
        ),
      ],
    ];

    final settingsItems = <_MenuData>[
      _MenuData(
        icon: Icons.dns_rounded,
        color: AppColors.textSecondary,
        background: AppColors.surfaceMuted,
        title: 'Alamat Server API',
        subtitle: auth.baseUrl,
        onTap: () => _editServer(context, auth),
      ),
      _MenuData(
        icon: Icons.info_rounded,
        color: AppColors.textSecondary,
        background: AppColors.surfaceMuted,
        title: 'Tentang Aplikasi',
        subtitle: 'Toy Store Management v1.0.0',
        onTap: () => _showAbout(context),
      ),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.pagePadding,
                AppSizes.md,
                AppSizes.pagePadding,
                AppSizes.xxl,
              ),
              children: [
                const AppPageHeader(
                  eyebrow: 'Akun saya',
                  title: 'Profil',
                  subtitle: 'Kelola identitas dan pengaturan aplikasi',
                ),
                const SizedBox(height: AppSizes.lg),
                _ProfileHero(auth: auth, name: user?.name ?? '-', email: user?.email ?? '-'),
                const SizedBox(height: AppSizes.md),
                AppCard(
                  padding: const EdgeInsets.all(AppSizes.lg),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.blueSoft,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(Icons.shield_outlined, size: 18, color: AppColors.skyBlue),
                      ),
                      const SizedBox(width: AppSizes.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Hak akses ${auth.role.label}', style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 3),
                            Text(
                              auth.role.description,
                              style: const TextStyle(
                                fontSize: 12,
                                height: 1.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.xl),
                const AppSectionTitle(title: 'Aktivitas', subtitle: 'Menu yang sering Anda gunakan'),
                const SizedBox(height: AppSizes.md),
                _MenuGroup(items: activityItems),
                const SizedBox(height: AppSizes.xl),
                const AppSectionTitle(title: 'Pengaturan', subtitle: 'Preferensi dan informasi aplikasi'),
                const SizedBox(height: AppSizes.md),
                _MenuGroup(items: settingsItems),
                const SizedBox(height: AppSizes.xl),
                OutlinedButton.icon(
                  onPressed: () => _logout(context, auth),
                  icon: const Icon(Icons.logout_rounded, size: 18, color: AppColors.coralRed),
                  label: const Text(
                    'Keluar dari akun',
                    style: TextStyle(color: AppColors.coralRed),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.redSoft,
                    side: BorderSide(color: AppColors.coralRed.withValues(alpha: 0.2)),
                    minimumSize: const Size.fromHeight(50),
                  ),
                ),
                const SizedBox(height: AppSizes.md),
                const Text(
                  'Toy Store Management · v1.0.0',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _logout(BuildContext context, AuthProvider auth) async {
    final confirmed = await UiFeedback.confirm(
      context,
      title: 'Keluar dari akun?',
      message: 'Token sesi di perangkat akan dihapus. Anda perlu login kembali untuk membuka aplikasi.',
      confirmLabel: 'Keluar',
      destructive: true,
    );

    if (!confirmed || !context.mounted) return;

    await auth.logout();
    if (!context.mounted) return;
    context.go('/login');
  }

  Future<void> _editServer(BuildContext context, AuthProvider auth) async {
    final controller = TextEditingController(text: auth.baseUrl);

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Alamat Server API', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Base URL'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: AppColors.textSecondary)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (result != null && result.trim().isNotEmpty) {
      await auth.updateBaseUrl(result);
      if (!context.mounted) return;
      UiFeedback.success(context, 'Alamat server diperbarui: ${auth.baseUrl}');
    }
  }

  void _showAbout(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Toy Store Management', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        content: const Text(
          'Aplikasi manajemen toko mainan untuk mengelola produk, stok, penjualan, pembelian, dan laporan.\n\n'
          'Flutter 3.50 · Laravel 13 · MySQL 8.4\nVersi 1.0.0',
          style: TextStyle(fontSize: 13, height: 1.5),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({required this.auth, required this.name, required this.email});

  final AuthProvider auth;
  final String name;
  final String email;

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'T';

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
            right: -36,
            top: -46,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 18,
            bottom: -34,
            child: Icon(
              Icons.toys_rounded,
              size: 108,
              color: Colors.white.withValues(alpha: 0.05),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSizes.xl),
            child: Row(
              children: [
                Container(
                  width: 66,
                  height: 66,
                  decoration: BoxDecoration(
                    gradient: AppColors.goldGradient,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.16),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                ),
                const SizedBox(width: AppSizes.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 19,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFFB9C4D6),
                        ),
                      ),
                      const SizedBox(height: AppSizes.md),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.verified_rounded, size: 11, color: AppColors.navy),
                            const SizedBox(width: 4),
                            Text(
                              auth.role.label,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.navy,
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

class _MenuData {
  const _MenuData({
    required this.icon,
    required this.color,
    required this.background,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

class _MenuGroup extends StatelessWidget {
  const _MenuGroup({required this.items});

  final List<_MenuData> items;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var index = 0; index < items.length; index++) ...[
            _MenuRow(item: items[index]),
            if (index < items.length - 1)
              const Padding(
                padding: EdgeInsets.only(left: 64),
                child: Divider(height: 1),
              ),
          ],
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.item});

  final _MenuData item;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: item.onTap,
      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.lg, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: item.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(item.icon, color: item.color, size: 18),
            ),
            const SizedBox(width: AppSizes.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      letterSpacing: -0.1,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    item.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary, size: 19),
          ],
        ),
      ),
    );
  }
}
