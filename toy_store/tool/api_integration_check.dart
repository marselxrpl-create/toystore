// Verifikasi integrasi lapisan API aplikasi Flutter terhadap server Laravel.
//
// Jalankan di folder toy_store (server Laravel harus hidup):
//   dart run tool/api_integration_check.dart
//
// Skrip ini memakai ApiClient, repository, dan model yang sama dengan aplikasi,
// sehingga membuktikan kontrak JSON, token Sanctum, dan aturan stok bekerja.

import 'dart:io';

import 'package:toy_store/core/services/api_client.dart';
import 'package:toy_store/models/user.dart';
import 'package:toy_store/repositories/auth_repository.dart';
import 'package:toy_store/repositories/catalog_repository.dart';
import 'package:toy_store/repositories/dashboard_repository.dart';
import 'package:toy_store/repositories/purchase_repository.dart';
import 'package:toy_store/repositories/report_repository.dart';
import 'package:toy_store/repositories/sales_repository.dart';

int pass = 0;
int fail = 0;
final List<String> failures = [];

void check(String name, bool condition, [String detail = '']) {
  if (condition) {
    pass++;
    stdout.writeln('  PASS  $name');
  } else {
    fail++;
    failures.add(name);
    stdout.writeln('  FAIL  $name${detail.isEmpty ? '' : ' -> $detail'}');
  }
}

Future<void> main() async {
  final baseUrl = Platform.environment['API_BASE'] ?? 'http://127.0.0.1:8000/api';
  final api = ApiClient(baseUrl: baseUrl);

  stdout.writeln('\nIntegrasi Flutter -> Laravel ($baseUrl)');

  try {
    stdout.writeln('\n[1] Login lewat AuthRepository');
    final auth = AuthRepository(api);
    final ownerLogin = await auth.login('owner@toystore.test', 'password');
    check('login owner mengembalikan token', ownerLogin.token.isNotEmpty);
    check('role owner terbaca', ownerLogin.user.role == UserRole.owner);

    api.token = ownerLogin.token;
    final me = await auth.me();
    check('GET /me memakai token tersimpan', me.email == 'owner@toystore.test');

    stdout.writeln('\n[2] Katalog');
    final catalog = CatalogRepository(api);
    final products = await catalog.products(perPage: 50);
    check('produk termuat dari API', products.data.isNotEmpty, 'total=${products.total}');
    check('harga & stok terisi', products.data.first.sellingPrice > 0);

    final categories = await catalog.categories();
    check('kategori termuat', categories.length >= 8, 'jumlah=${categories.length}');

    stdout.writeln('\n[3] Dashboard');
    final dashboard = await DashboardRepository(api).load();
    check('statistik dashboard dari server', dashboard.stats.products > 0);
    check('grafik penjualan tersedia', dashboard.chart.isNotEmpty);
    check('laba bersih bulan ini tersedia untuk owner', dashboard.netProfitMonth != null);

    stdout.writeln('\n[4] Transaksi penjualan');
    final kasirApi = ApiClient(baseUrl: baseUrl);
    final kasirLogin = await AuthRepository(kasirApi).login('kasir@toystore.test', 'password');
    kasirApi.token = kasirLogin.token;
    check('login kasir berhasil', kasirLogin.user.role == UserRole.kasir);

    final target = products.data.firstWhere((product) => product.stock > 3);
    final stockBefore = target.stock;

    final sale = await SalesRepository(kasirApi).create(
      items: [(productId: target.id, quantity: 2)],
      paymentMethod: 'cash',
      discount: 1000,
    );

    check('nota dibuat dengan nomor unik', sale.invoiceNumber.startsWith('INV-'), sale.invoiceNumber);
    check('total dihitung server', sale.total == target.sellingPrice * 2 - 1000, 'total=${sale.total}');

    final afterSale = await catalog.product(target.id);
    check('stok berkurang di server', afterSale.stock == stockBefore - 2, '$stockBefore -> ${afterSale.stock}');

    var stockError = '';
    try {
      await SalesRepository(kasirApi).create(
        items: [(productId: target.id, quantity: 100000)],
        paymentMethod: 'cash',
      );
    } on ApiException catch (error) {
      stockError = error.detail;
    }
    check('penjualan melebihi stok ditolak server', stockError.isNotEmpty, stockError);

    stdout.writeln('\n[5] Pembelian');
    final purchaseApi = ApiClient(baseUrl: baseUrl);
    final adminLogin = await AuthRepository(purchaseApi).login('admin@toystore.test', 'password');
    purchaseApi.token = adminLogin.token;

    final suppliers = await CatalogRepository(purchaseApi).suppliers();
    check('distributor termuat', suppliers.isNotEmpty);

    final purchaseRepo = PurchaseRepository(purchaseApi);
    final draft = await purchaseRepo.create(
      supplierId: suppliers.first.id,
      items: [(productId: target.id, quantity: 4, unitCost: target.purchasePrice)],
      notes: 'Uji integrasi Flutter',
    );
    check('pembelian tersimpan sebagai draft', draft.isDraft);

    final stockAfterDraft = (await CatalogRepository(purchaseApi).product(target.id)).stock;
    check('draft belum menambah stok', stockAfterDraft == afterSale.stock, '${afterSale.stock} -> $stockAfterDraft');

    final confirmed = await purchaseRepo.confirm(draft.id);
    check('konfirmasi pembelian berhasil', confirmed.isCompleted);

    final stockAfterConfirm = (await CatalogRepository(purchaseApi).product(target.id)).stock;
    check('stok bertambah setelah konfirmasi', stockAfterConfirm == stockAfterDraft + 4, '$stockAfterDraft -> $stockAfterConfirm');

    stdout.writeln('\n[6] Laporan');
    final reports = ReportRepository(api);
    final profit = await reports.profitLoss(ReportRange.month);
    check('laporan laba/rugi termuat', profit.transactions >= 0);
    check(
      'rumus laba kotor konsisten',
      (profit.grossProfit - (profit.netSales - profit.hpp)).abs() < 0.01,
      'net=${profit.netSales} hpp=${profit.hpp} gross=${profit.grossProfit}',
    );
    check(
      'rumus laba bersih konsisten',
      (profit.netProfit - (profit.grossProfit - profit.operationalCost)).abs() < 0.01,
    );

    final salesReport = await reports.sales(ReportRange.month);
    check('laporan penjualan termuat', salesReport.transactions > 0);

    final stockReport = await reports.stock(ReportRange.month);
    check('laporan stok termuat', stockReport.products > 0);
  } on ApiException catch (error) {
    fail++;
    failures.add('ApiException: ${error.detail}');
    stderr.writeln('\nERROR API: ${error.detail} (status ${error.statusCode})');
  } catch (error) {
    fail++;
    failures.add('Exception: $error');
    stderr.writeln('\nERROR: $error');
  }

  stdout.writeln('\nHasil integrasi: $pass lulus, $fail gagal');
  if (fail > 0) {
    stdout.writeln('Gagal: ${failures.join(' | ')}');
    exitCode = 1;
  }
}
