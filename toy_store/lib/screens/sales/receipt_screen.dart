import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui_feedback.dart';
import '../../models/sale.dart';
import '../../providers/sales_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/info_row.dart';
import '../../widgets/state_views.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ReceiptScreen extends StatefulWidget {
  const ReceiptScreen({super.key, required this.saleId});

  final int saleId;

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen> {
  Sale? _sale;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final provider = context.read<SalesProvider>();
    final cached = provider.history.where((sale) => sale.id == widget.saleId).firstOrNull;

    if (cached != null && cached.items.isNotEmpty) {
      setState(() {
        _sale = cached;
        _loading = false;
      });
      return;
    }

    try {
      final sale = await provider.detail(widget.saleId);
      if (!mounted) return;
      setState(() {
        _sale = sale;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<Uint8List> _buildPdf(Sale sale) async {
    final doc = pw.Document();
    final small = pw.TextStyle(fontSize: 8);
    final bold = pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold);

    doc.addPage(
      pw.Page(
        pageFormat: const PdfPageFormat(80 * PdfPageFormat.mm, 200 * PdfPageFormat.mm,
            marginAll: 6 * PdfPageFormat.mm),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Center(
              child: pw.Text('TOY STORE MANAGEMENT',
                  style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
            ),
            pw.SizedBox(height: 4),
            pw.Text('Nota: ${sale.invoiceNumber}', style: small),
            pw.Text('Tanggal: ${Formatters.dateTime(sale.soldAt)}', style: small),
            pw.Text('Kasir: ${sale.cashierName ?? '-'}', style: small),
            pw.Text('Pembeli: ${sale.customerName ?? 'Umum'}', style: small),
            pw.Divider(height: 8),
            for (final item in sale.items) ...[
              pw.Text(item.productName, style: small),
              pw.Text(
                '  ${item.quantity} x ${Formatters.rupiah(item.unitPrice)}   ${Formatters.rupiah(item.subtotal)}',
                style: small,
              ),
            ],
            pw.Divider(height: 8),
            _pdfRow('Subtotal', Formatters.rupiah(sale.subtotal), small),
            _pdfRow('Diskon', Formatters.rupiah(sale.discount), small),
            _pdfRow('Total', Formatters.rupiah(sale.total), bold),
            _pdfRow('Bayar', Formatters.rupiah(sale.paidAmount), small),
            _pdfRow('Kembali', Formatters.rupiah(sale.change), small),
            pw.Divider(height: 8),
            pw.Center(child: pw.Text('Terima kasih sudah berbelanja!', style: small)),
          ],
        ),
      ),
    );

    return doc.save();
  }

  pw.Widget _pdfRow(String label, String value, pw.TextStyle style) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [pw.Text(label, style: style), pw.Text(value, style: style)],
    );
  }

  Future<void> _print(Sale sale) async {
    try {
      final bytes = await _buildPdf(sale);
      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: 'Nota-${sale.invoiceNumber}',
      );
    } catch (error) {
      if (!context.mounted) return;
      UiFeedback.error(context, 'Gagal mencetak nota: $error');
    }
  }

  String _receiptText(Sale sale) {
    final buffer = StringBuffer()
      ..writeln('TOY STORE MANAGEMENT')
      ..writeln('Nota: ${sale.invoiceNumber}')
      ..writeln('Tanggal: ${Formatters.dateTime(sale.soldAt)}')
      ..writeln('Kasir: ${sale.cashierName ?? '-'}')
      ..writeln('Pembeli: ${sale.customerName ?? 'Umum'}')
      ..writeln('------------------------------');

    for (final item in sale.items) {
      buffer.writeln(item.productName);
      buffer.writeln('  ${item.quantity} x ${Formatters.rupiah(item.unitPrice)} = ${Formatters.rupiah(item.subtotal)}');
    }

    buffer
      ..writeln('------------------------------')
      ..writeln('Subtotal : ${Formatters.rupiah(sale.subtotal)}')
      ..writeln('Diskon   : ${Formatters.rupiah(sale.discount)}')
      ..writeln('Total    : ${Formatters.rupiah(sale.total)}')
      ..writeln('Bayar    : ${Formatters.rupiah(sale.paidAmount)} (${sale.paymentLabel})')
      ..writeln('Kembali  : ${Formatters.rupiah(sale.change)}')
      ..writeln('------------------------------')
      ..writeln('Terima kasih sudah berbelanja!');

    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nota Penjualan'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.go('/dashboard'),
        ),
      ),
      body: _loading
          ? const LoadingView(message: 'Menampilkan nota...')
          : _sale == null
              ? ErrorView(message: _error ?? 'Nota tidak ditemukan.', onRetry: _load)
              : _buildReceipt(context, _sale!),
    );
  }

  Widget _buildReceipt(BuildContext context, Sale sale) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 0, AppSizes.pagePadding, AppSizes.xxl),
      children: [
        AppCard(
          child: Column(
            children: [
              Image.asset('assets/images/logo.png', width: 56, height: 56),
              const SizedBox(height: AppSizes.sm),
              const Text(
                'Toy Store Management',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(
                'Nota ${sale.invoiceNumber}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSizes.lg),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.md, vertical: 6),
                decoration: BoxDecoration(
                  color: sale.status == 'completed' ? AppColors.greenSoft : AppColors.redSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  sale.status == 'completed' ? 'Transaksi selesai' : 'Transaksi dibatalkan',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: sale.status == 'completed' ? AppColors.toyGreen : AppColors.coralRed,
                  ),
                ),
              ),
              const Divider(height: AppSizes.xl),
              InfoRow(label: 'Tanggal', value: Formatters.dateTime(sale.soldAt)),
              InfoRow(label: 'Kasir', value: sale.cashierName ?? '-'),
              InfoRow(label: 'Pembeli', value: sale.customerName ?? 'Umum'),
              InfoRow(label: 'Pembayaran', value: sale.paymentLabel),
              const Divider(height: AppSizes.xl),
              for (final item in sale.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.productName,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              '${item.quantity} x ${Formatters.rupiah(item.unitPrice)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        Formatters.rupiah(item.subtotal),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              const Divider(height: AppSizes.xl),
              InfoRow(label: 'Subtotal', value: Formatters.rupiah(sale.subtotal)),
              InfoRow(label: 'Diskon', value: '- ${Formatters.rupiah(sale.discount)}'),
              InfoRow(label: 'Total', value: Formatters.rupiah(sale.total), emphasized: true),
              InfoRow(label: 'Dibayar', value: Formatters.rupiah(sale.paidAmount)),
              InfoRow(label: 'Kembalian', value: Formatters.rupiah(sale.change)),
              const SizedBox(height: AppSizes.md),
              Text(
                'Terima kasih sudah berbelanja di toko mainan kami!',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.lg),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: _receiptText(sale)));
                  if (!context.mounted) return;
                  UiFeedback.success(context, 'Teks nota disalin. Tempel ke WhatsApp atau pesan lain.');
                },
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: const Text('Salin Nota'),
              ),
            ),
            const SizedBox(width: AppSizes.md),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _print(sale),
                icon: const Icon(Icons.print_rounded, size: 18),
                label: const Text('Print Nota'),
              ),
            ),
            const SizedBox(width: AppSizes.md),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => context.go('/pos'),
                icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                label: const Text('Transaksi Lagi'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
