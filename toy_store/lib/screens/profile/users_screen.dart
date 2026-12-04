import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/ui_feedback.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/user_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/state_views.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<UserProvider>().loadUsers());
  }

  Future<void> _openForm({User? user}) async {
    final nameController = TextEditingController(text: user?.name ?? '');
    final emailController = TextEditingController(text: user?.email ?? '');
    final passwordController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var role = user?.role ?? UserRole.kasir;
    var isActive = user?.isActive ?? true;

    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(
            user == null ? 'Akun Baru' : 'Edit Akun',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Nama'),
                    validator: (value) => value == null || value.trim().isEmpty ? 'Nama wajib diisi.' : null,
                  ),
                  const SizedBox(height: AppSizes.md),
                  TextFormField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return 'Email wajib diisi.';
                      if (!value.contains('@')) return 'Email tidak valid.';
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSizes.md),
                  TextFormField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: user == null ? 'Password' : 'Password baru (opsional)',
                    ),
                    validator: (value) {
                      if (user == null && (value == null || value.length < 6)) return 'Minimal 6 karakter.';
                      if (value != null && value.isNotEmpty && value.length < 6) return 'Minimal 6 karakter.';
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSizes.md),
                  DropdownButtonFormField<UserRole>(
                    initialValue: role,
                    decoration: const InputDecoration(labelText: 'Role'),
                    items: [
                      for (final item in UserRole.values)
                        DropdownMenuItem(value: item, child: Text(item.label)),
                    ],
                    onChanged: (value) => setDialogState(() => role = value ?? role),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: isActive,
                    onChanged: (value) => setDialogState(() => isActive = value),
                    title: const Text('Akun aktif', style: TextStyle(fontSize: 13)),
                    activeThumbColor: AppColors.toyGreen,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal', style: TextStyle(color: AppColors.textSecondary)),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) Navigator.pop(context, true);
              },
              style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (submitted != true || !mounted) return;

    try {
      final provider = context.read<UserProvider>();

      if (user == null) {
        await provider.createUser(
          name: nameController.text.trim(),
          email: emailController.text.trim(),
          password: passwordController.text,
          role: role,
          isActive: isActive,
        );
      } else {
        await provider.updateUser(
          user.id,
          name: nameController.text.trim(),
          email: emailController.text.trim(),
          password: passwordController.text,
          role: role,
          isActive: isActive,
        );
      }

      if (!mounted) return;
      UiFeedback.success(context, 'Akun pengguna tersimpan.');
    } catch (error) {
      if (!mounted) return;
      UiFeedback.error(context, '$error');
    }
  }

  Future<void> _delete(User user) async {
    final confirmed = await UiFeedback.confirm(
      context,
      title: 'Hapus akun ${user.name}?',
      message: 'Akun yang sudah memiliki transaksi akan dinonaktifkan agar riwayat tetap utuh.',
      confirmLabel: 'Hapus',
      destructive: true,
    );

    if (!confirmed || !mounted) return;

    try {
      await context.read<UserProvider>().deleteUser(user.id);
      if (!mounted) return;
      UiFeedback.success(context, 'Permintaan hapus akun diproses.');
    } catch (error) {
      if (!mounted) return;
      UiFeedback.error(context, '$error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UserProvider>();
    final currentUser = context.watch<AuthProvider>().user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Pengguna'),
        actions: [
          IconButton(onPressed: () => _openForm(), icon: const Icon(Icons.person_add_rounded)),
        ],
      ),
      body: provider.loading && provider.users.isEmpty
          ? const LoadingView(message: 'Memuat pengguna...')
          : provider.users.isEmpty
              ? EmptyState(
                  title: 'Belum ada pengguna',
                  message: provider.error ?? 'Tambahkan akun untuk owner, admin, atau kasir.',
                  icon: Icons.people_outline_rounded,
                  actionLabel: 'Tambah akun',
                  onAction: () => _openForm(),
                )
              : ListView.separated(
              padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 0, AppSizes.pagePadding, AppSizes.xxl),
              itemCount: provider.users.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
              itemBuilder: (context, index) {
                final user = provider.users[index];
                final isCurrent = user.id == currentUser?.id;

                return AppCard(
                  padding: const EdgeInsets.all(AppSizes.md),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: user.isActive ? AppColors.yellowSoft : AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          user.name.substring(0, 1).toUpperCase(),
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                        ),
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
                                    user.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                                  ),
                                ),
                                if (isCurrent) ...[
                                  const SizedBox(width: 6),
                                  const Text(
                                    '(Anda)',
                                    style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
                                  ),
                                ],
                              ],
                            ),
                            Text(user.email, style: Theme.of(context).textTheme.bodySmall),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                _badge(user.role.label, AppColors.blueSoft, AppColors.skyBlue),
                                const SizedBox(width: 4),
                                _badge(
                                  user.isActive ? 'Aktif' : 'Nonaktif',
                                  user.isActive ? AppColors.greenSoft : AppColors.redSoft,
                                  user.isActive ? AppColors.toyGreen : AppColors.coralRed,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        onSelected: (value) {
                          if (value == 'edit') _openForm(user: user);
                          if (value == 'delete') _delete(user);
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(value: 'edit', child: Text('Edit akun')),
                          PopupMenuItem(value: 'delete', child: Text('Hapus akun')),
                        ],
                        icon: const Icon(Icons.more_vert_rounded, size: 18, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _badge(String label, Color background, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(999)),
      child: Text(
        label,
        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}
