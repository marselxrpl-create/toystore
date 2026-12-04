import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui_feedback.dart';
import '../../models/expense.dart';
import '../../providers/user_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/state_views.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<UserProvider>().loadExpenses());
  }

  Future<void> _addExpense() async {
    final descriptionController = TextEditingController();
    final amountController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var date = DateTime.now();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('Biaya Operasional', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: descriptionController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Keterangan', hintText: 'Contoh: listrik toko'),
                  validator: (value) => value == null || value.trim().isEmpty ? 'Keterangan wajib diisi.' : null,
                ),
                const SizedBox(height: AppSizes.md),
                TextFormField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Jumlah', prefixText: 'Rp '),
                  validator: (value) {
                    final parsed = double.tryParse(value ?? '');
                    if (parsed == null || parsed <= 0) return 'Jumlah harus lebih dari 0.';
                    return null;
                  },
                ),
                const SizedBox(height: AppSizes.md),
                InkWell(
                  onTap: () async {
                    final picked = await UiFeedback.pickDate(context, initial: date);
                    if (picked != null) setDialogState(() => date = picked);
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Tanggal'),
                    child: Row(
                      children: [
                        Expanded(child: Text(Formatters.date(date))),
                        const Icon(Icons.calendar_today_rounded, size: 16, color: AppColors.textSecondary),
                      ],
                    ),
                  ),
                ),
              ],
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
      await context.read<UserProvider>().createExpense(
            description: descriptionController.text.trim(),
            amount: double.parse(amountController.text),
            date: date,
          );
      if (!mounted) return;
      UiFeedback.success(context, 'Biaya operasional tercatat.');
    } catch (error) {
      if (!mounted) return;
      UiFeedback.error(context, '$error');
    }
  }

  Future<void> _delete(Expense expense) async {
    final confirmed = await UiFeedback.confirm(
      context,
      title: 'Hapus biaya?',
      message: '"${expense.description}" akan dihapus dari laporan laba/rugi.',
      confirmLabel: 'Hapus',
      destructive: true,
    );

    if (!confirmed || !mounted) return;

    try {
      await context.read<UserProvider>().deleteExpense(expense.id);
      if (!mounted) return;
      UiFeedback.success(context, 'Biaya dihapus.');
    } catch (error) {
      if (!mounted) return;
      UiFeedback.error(context, '$error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UserProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Biaya Operasional'),
        actions: [
          IconButton(onPressed: _addExpense, icon: const Icon(Icons.add_rounded)),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
            child: AppCard(
              color: AppColors.yellowSoft,
              borderColor: AppColors.primary.withValues(alpha: 0.35),
              child: Row(
                children: [
                  const Icon(Icons.receipt_rounded, color: AppColors.primaryDark, size: 22),
                  const SizedBox(width: AppSizes.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Total biaya tercatat',
                          style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          Formatters.rupiah(provider.expenseTotal),
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSizes.md),
          Expanded(
            child: provider.loading && provider.expenses.isEmpty
                ? const LoadingView(message: 'Memuat biaya operasional...')
                : provider.expenses.isEmpty
                    ? EmptyState(
                        title: 'Belum ada biaya',
                        message: provider.error ?? 'Catat biaya operasional agar laporan laba/rugi lebih akurat.',
                        icon: Icons.receipt_long_outlined,
                        actionLabel: 'Catat biaya',
                        onAction: _addExpense,
                      )
                    : RefreshIndicator(
                        color: AppColors.skyBlue,
                        onRefresh: provider.loadExpenses,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppSizes.pagePadding,
                            0,
                            AppSizes.pagePadding,
                            AppSizes.xxl,
                          ),
                          itemCount: provider.expenses.length,
                          separatorBuilder: (_, _) => const SizedBox(height: AppSizes.sm),
                          itemBuilder: (context, index) {
                            final expense = provider.expenses[index];

                            return AppCard(
                              padding: const EdgeInsets.all(AppSizes.md),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: AppColors.redSoft,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.trending_down_rounded,
                                      color: AppColors.coralRed,
                                      size: 18,
                                    ),
                                  ),
                                  const SizedBox(width: AppSizes.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          expense.description,
                                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                        ),
                                        Text(
                                          '${Formatters.date(expense.expenseDate)} · ${expense.userName ?? '-'}',
                                          style: Theme.of(context).textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    Formatters.rupiah(expense.amount),
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                                  ),
                                  IconButton(
                                    onPressed: () => _delete(expense),
                                    icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.coralRed),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
