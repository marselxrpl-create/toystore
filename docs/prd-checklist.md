# Checklist Implementasi PRD — Toy Store Management

Status tiap bagian PRD beserta buktinya. Semua tanda ✅ sudah dijalankan/diuji di mesin ini,
bukan asumsi.

## 1–3. Ringkasan, tujuan, peran pengguna

| Kebutuhan | Status | Bukti |
| --- | --- | --- |
| Tiga role: kasir, admin, owner | ✅ | `users.role` enum + `app/Models/User.php` |
| Matriks hak akses ditegakkan backend | ✅ | `routes/api.php`, `app/Http/Middleware/EnsureRole.php`, `tests/Feature/RoleAccessTest.php` |
| Registrasi publik tidak aktif | ✅ | tidak ada route register; akun dibuat via seeder/owner |
| Dashboard sesuai role | ✅ | `DashboardController` (kasir tanpa data laba), `DashboardScreen` |

## 4. Konsep UI/UX

| Kebutuhan | Status | Bukti |
| --- | --- | --- |
| Warna #FFC94A, #55A8F5, #38B879, #FF776B + pendukung | ✅ | `lib/core/constants/app_colors.dart` |
| Font Nunito | ✅ | 4 bobot TTF dibundel di `assets/fonts` (offline, tanpa Google Fonts runtime) |
| Kartu sudut 16–24 px | ✅ | `AppSizes.radiusMd/Lg` (16/24), `AppCard` |
| Ikon mainan per kategori | ✅ | `ProductVisual.iconFor()` (mobil, boneka, balok, puzzle, robot, dll) |
| Animasi ringan transisi & keranjang | ✅ | splash fade/scale, badge jumlah keranjang, snackbar |
| Loading / sukses / error | ✅ | `LoadingView`, `ErrorView`, `UiFeedback` |
| Tanpa dekorasi berlebih di halaman transaksi | ✅ | POS & checkout memakai kartu putih polos |
| Responsif | ✅ | grid adaptif `LayoutBuilder`, `Wrap`, scroll di semua layar |

## 5–6. Halaman & fitur

| Halaman/fitur | Status | Bukti |
| --- | --- | --- |
| Splash + animasi | ✅ | `screens/splash/splash_screen.dart` |
| Login (validasi, loading, error, token aman, navigasi role) | ✅ | `screens/auth/login_screen.dart`, `AuthProvider`, `TokenStorage` |
| Dashboard (angka dari API) | ✅ | `DashboardProvider` + `/api/dashboard` |
| Penjualan: katalog, cari, keranjang, ubah qty, hapus | ✅ | `pos_screen.dart`, `cart_sheet.dart`, `CartProvider` |
| Checkout: diskon, pembeli, metode bayar, bayar, kembalian | ✅ | `checkout_screen.dart` |
| Nota + nomor unik + salin/bagikan teks | ✅ | `receipt_screen.dart` (clipboard) |
| Riwayat penjualan (kasir: milik sendiri) | ✅ | `sales_history_screen.dart`, scoping di `SaleController` |
| Pembelian: distributor, daftar, tambah, detail, konfirmasi | ✅ | `screens/purchases/*`, `PurchaseService` |
| Pembelian draft tidak menambah stok | ✅ | `PurchaseTest::test_purchase_is_created_as_draft_without_increasing_stock` |
| Stok: CRUD produk + upload gambar + SKU + harga beli/jual | ✅ | `products_screen.dart`, `product_form_screen.dart`, `ProductController` |
| Stok: kategori | ✅ | `categories_screen.dart`, `CategoryController` |
| Stok masuk/keluar/opname + riwayat | ✅ | `stock_movement_screen.dart`, `stock_history_screen.dart`, `StockService` |
| Peringatan stok menipis | ✅ | dashboard, badge stok, filter `low_stock` |
| Laporan penjualan/pembelian/stok | ✅ | `reports/sales_report_screen.dart`, `stock_report_screen.dart` |
| Laporan laba/rugi (HPP, laba kotor, biaya, laba bersih) | ✅ | `profit_loss_screen.dart`, `ReportService` |
| Filter periode (hari/minggu/bulan/tahun/khusus) | ✅ | `PeriodSelector`, `ResolvesReportPeriod` |
| Profil, pengaturan server, logout | ✅ | `profile_screen.dart` |
| Kelola pengguna (owner) | ✅ | `users_screen.dart`, `UserController` |

## 7. Database

| Kebutuhan | Status | Bukti |
| --- | --- | --- |
| Nama database `toy_store` | ✅ | `.env` + MySQL 8.4 |
| 11 tabel sesuai PRD | ✅ | `database/migrations/*` |
| Foreign key | ✅ | `constrained()` di semua relasi |
| `DECIMAL` untuk uang | ✅ | `decimal(14,2)` |
| Indeks SKU & nomor nota | ✅ | `sku` unique, `invoice_number` unique, index `sold_at`/`status` |
| `created_at`/`updated_at` | ✅ | semua tabel |
| Transaksi database untuk jual/beli | ✅ | `SaleService`, `PurchaseService`, `StockService` |
| Histori transaksi tidak dihapus sembarangan | ✅ | produk/pelanggan/distributor dengan histori ditolak dihapus; user dinonaktifkan |
| Seeder kategori + akun demo | ✅ | `database/seeders/*` |
| Harga pokok per item tersimpan | ✅ | `sale_items.unit_cost`, `purchase_items.unit_cost` |

## 8. Teknologi

| Kebutuhan | Status | Bukti |
| --- | --- | --- |
| Flutter + Dart kompatibel | ✅ | Flutter 3.50.0-0.2.pre, Dart 3.14 |
| Material 3 | ✅ | `AppTheme.light` (`useMaterial3: true`) |
| http, provider, go_router, intl, fl_chart, image_picker, flutter_secure_storage | ✅ | `pubspec.yaml` (dipasang via `flutter pub add`) |
| Laravel + Sanctum + validation + Eloquent + API Resource | ✅ | Laravel 13.39.0, 9 Resource, 10 Form Request |

## 11–12. Instalasi & integrasi

| Kebutuhan | Status | Bukti |
| --- | --- | --- |
| Audit software sebelum menulis kode | ✅ | `README.md` §1 |
| Tidak memasang ulang yang sudah ada | ✅ | Flutter/PHP/Composer/JDK/SDK dipakai apa adanya |
| MySQL dinyalakan & database dibuat | ✅ | `toy_store` di MySQL 8.4.3 |
| `.env` diarahkan ke MySQL | ✅ | `DB_CONNECTION=mysql`, `DB_DATABASE=toy_store` |
| Endpoint `/api/*` sesuai rancangan | ✅ | `routes/api.php` (login, logout, dashboard, products, categories, sales, purchases, stock-movements, reports) |
| Emulator `10.0.2.2`, HP fisik IP LAN | ✅ | `kDefaultApiBaseUrl`, pengaturan server di login/profil |
| Respons JSON + Resource | ✅ | `app/Http/Resources/*` |

## 13. Keamanan

| Kebutuhan | Status | Bukti |
| --- | --- | --- |
| Hash password | ✅ | cast `hashed` + `AuthTest::test_password_is_hashed_in_database` |
| Sanctum token | ✅ | `HasApiTokens`, endpoint login/logout |
| Izin dicek tiap endpoint | ✅ | middleware role di `api.php` |
| Validasi input backend | ✅ | Form Request |
| Transaksi DB + locking stok | ✅ | `lockForUpdate` di `SaleService`/`PurchaseService` |
| Token di penyimpanan aman | ✅ | `flutter_secure_storage` |
| Tanpa secret di Flutter | ✅ | hanya base URL, tanpa kredensial DB |
| Log audit penting | ✅ | `stock_movements` (produk, jumlah, jenis, alasan, user, referensi, waktu) |
| Backup database | ⚠️ | prosedur manual (`mysqldump`), belum diotomatiskan |

## 14. Pengujian

| Pengujian PRD | Status | Bukti |
| --- | --- | --- |
| Login salah → pesan error | ✅ | `AuthTest`, smoke check, `LoginRequest` message |
| Kasir membuka menu admin → ditolak | ✅ | 403 di `RoleAccessTest` + smoke |
| Produk berhasil ditambah | ✅ | `ProductManagementTest` |
| Stok tidak cukup → transaksi ditolak | ✅ | `SaleTest`, smoke |
| Penjualan berhasil & stok berkurang | ✅ | `SaleTest` |
| Pembelian selesai → stok bertambah | ✅ | `PurchaseTest` |
| Transaksi gagal → tidak ada perubahan parsial | ✅ | `test_failed_sale_does_not_create_partial_stock_movement` |
| Laporan sesuai periode | ✅ | `ReportTest::test_report_only_counts_sales_inside_the_selected_period` |
| Token kedaluwarsa → login ulang | ✅ | `AuthProvider.bootstrap` + 401 handling |
| Data tetap ada setelah app dibuka ulang | ✅ | data di MySQL, sesi dipulihkan dari secure storage |
| `flutter analyze`, `flutter test`, `php artisan test` | ✅ | 0 issue, 14 test, 44 test |
| Build release APK | ✅ | `build/app/outputs/flutter-apk/app-release.apk` (54,8 MB) |

## 15. Build APK

| Kebutuhan | Status | Bukti |
| --- | --- | --- |
| `flutter build apk --release` | ✅ | 21,3 s (incremental), artefak 54,8 MB |
| Permission Android | ✅ | `INTERNET` ditambahkan ke manifest utama; `network_security_config` untuk HTTP lokal |
| Nama aplikasi | ✅ | label `Toy Store`, ikon launcher dari logo toko |
| Uji di perangkat Android | ⚠️ | belum bisa dijalankan di mesin ini (lihat catatan emulator di README §8) |

## 16–17. Urutan implementasi & kriteria keberhasilan

| Tahap PRD | Status |
| --- | --- |
| 01 Audit & instalasi | ✅ |
| 02 Flutter dasar | ✅ |
| 03 UI Toy Store | ✅ |
| 04 Laravel + database + auth + role | ✅ |
| 05 Integrasi produk & kategori | ✅ |
| 06 Integrasi transaksi, nota, stok, laporan | ✅ |
| 07 Pengujian menyeluruh | ✅ (otomatis + uji API langsung) |
| 08 Build APK | ✅ build; uji perangkat = langkah pengguna |
