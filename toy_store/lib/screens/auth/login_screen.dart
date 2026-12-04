import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/ui_feedback.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_card.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit({bool allowServerPrompt = true}) async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final success = await auth.login(_emailController.text.trim(), _passwordController.text);

    if (!mounted) return;

    if (success) {
      UiFeedback.success(context, 'Selamat datang, ${auth.user?.name ?? ''}!');
      context.go('/dashboard');
      return;
    }

    UiFeedback.error(context, auth.error ?? 'Login gagal. Periksa email dan password.');

    // Server tidak terjangkau (alamat API salah atau Laravel/MySQL belum jalan).
    // Langsung tawarkan perbaikan alamat agar pengguna bisa lanjut login tanpa
    // harus mencari tombol Server sendiri.
    if (allowServerPrompt && auth.connectionFailed) {
      final changed = await _openServerSettings();
      if (!mounted || !changed) return;
      await _submit(allowServerPrompt: false);
    }
  }

  /// Mengembalikan true bila alamat API benar-benar diubah pengguna.
  Future<bool> _openServerSettings() async {
    final auth = context.read<AuthProvider>();
    final controller = TextEditingController(text: auth.baseUrl);

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Alamat API Laravel', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Base URL',
                hintText: 'http://10.0.2.2:8000/api',
              ),
            ),
            const SizedBox(height: AppSizes.md),
            const Text(
              'Web/desktop: http://127.0.0.1:8000/api\n'
              'Emulator Android: http://10.0.2.2:8000/api\n'
              'HP fisik: http://IP-LAN-komputer:8000/api',
              style: TextStyle(fontSize: 11.5, height: 1.5, color: AppColors.textSecondary),
            ),
          ],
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
      final before = auth.baseUrl;
      await auth.updateBaseUrl(result);
      if (!mounted) return false;
      if (auth.baseUrl == before) return false;
      UiFeedback.info(context, 'Alamat API: ${auth.baseUrl}');
      return true;
    }

    return false;
  }

  void _fillDemo(String email) {
    _emailController.text = email;
    _passwordController.text = 'password';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.yellowSoft, AppColors.background],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding, vertical: AppSizes.xl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: AppSizes.xl),
                    AppCard(
                      padding: const EdgeInsets.all(AppSizes.xl),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text('Masuk ke toko', style: Theme.of(context).textTheme.titleLarge),
                            const SizedBox(height: 4),
                            Text(
                              'Gunakan akun yang diberikan owner toko.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: AppSizes.xl),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Email',
                                hintText: 'nama@toystore.test',
                                prefixIcon: Icon(Icons.alternate_email_rounded, size: 20),
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) return 'Email wajib diisi.';
                                if (!value.contains('@')) return 'Format email tidak valid.';
                                return null;
                              },
                            ),
                            const SizedBox(height: AppSizes.md),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscure,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                              decoration: InputDecoration(
                                labelText: 'Password',
                                prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(() => _obscure = !_obscure),
                                  icon: Icon(
                                    _obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                                    size: 20,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) return 'Password wajib diisi.';
                                if (value.length < 6) return 'Password minimal 6 karakter.';
                                return null;
                              },
                            ),
                            const SizedBox(height: AppSizes.lg),
                            FilledButton(
                              onPressed: auth.busy ? null : _submit,
                              child: auth.busy
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.textPrimary),
                                    )
                                  : const Text('Masuk'),
                            ),
                            const SizedBox(height: AppSizes.md),
                            TextButton.icon(
                              onPressed: _openServerSettings,
                              icon: const Icon(Icons.dns_rounded, size: 16, color: AppColors.textSecondary),
                              label: Text(
                                'Server: ${auth.baseUrl}',
                                style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSizes.lg),
                    _buildDemoAccounts(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: AppColors.textPrimary.withValues(alpha: 0.08),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Image.asset('assets/images/logo.png', width: 72, height: 72),
        ),
        const SizedBox(height: AppSizes.lg),
        Text(
          'Toy Store Management',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        const Text(
          'Kelola produk, kasir, stok, dan laporan toko mainan',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _buildDemoAccounts() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Akun demo (password: password)',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSizes.sm),
        Wrap(
          spacing: AppSizes.sm,
          runSpacing: AppSizes.sm,
          children: [
            _demoChip('Owner', 'owner@toystore.test', AppColors.purple),
            _demoChip('Admin', 'admin@toystore.test', AppColors.skyBlue),
            _demoChip('Kasir', 'kasir@toystore.test', AppColors.toyGreen),
          ],
        ),
      ],
    );
  }

  Widget _demoChip(String label, String email, Color color) {
    return ActionChip(
      avatar: CircleAvatar(
        radius: 8,
        backgroundColor: color.withValues(alpha: 0.18),
        child: Icon(Icons.person_rounded, size: 10, color: color),
      ),
      label: Text(label),
      onPressed: () => _fillDemo(email),
      backgroundColor: Colors.white,
      side: const BorderSide(color: AppColors.border),
    );
  }
}
