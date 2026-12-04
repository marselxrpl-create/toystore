# Toy Store Management

Aplikasi manajemen toko mainan: **Flutter (Android)** + **Laravel 13 (API)** + **MySQL 8.4**.
Dibangun mengikuti PRD *Toy Store Management v1.0* dengan tema **Playful Premium Toy Store**.

| Bagian | Lokasi |
| --- | --- |
| Aplikasi Android (Flutter) | [`toy_store/`](toy_store) |
| Backend API (Laravel) | [`toy-store-api/`](toy-store-api) |
| Skrip uji integrasi API | [`scripts/api-smoke.mjs`](scripts/api-smoke.mjs) |
| Pembuat logo | [`scripts/make_logo.php`](scripts/make_logo.php) |

---

## 1. Hasil audit lingkungan (Tahap A)

Dijalankan di komputer ini sebelum menulis kode:

| Perangkat | Status | Keterangan |
| --- | --- | --- |
| Flutter | ✅ 3.50.0-0.2.pre (Dart 3.14) | `flutter doctor` tanpa masalah |
| Android SDK | ✅ 36.0.0, build-tools 36.0.0 | semua lisensi diterima |
| JDK | ✅ Temurin 17.0.16 | dipakai Gradle |
| PHP | ✅ 8.3.26 (Laragon) | `pdo_mysql`, `gd`, `zip`, `mbstring`, `intl` aktif |
| Composer | ✅ 2.8.10 | |
| MySQL | ⚠️ 8.4.3 (Laragon) | **server tidak otomatis jalan**, klien tidak ada di PATH |
| Git | ✅ 2.55.0 | |
| Node.js | ✅ 24.18.0 | dipakai skrip uji API |
| Ruang disk | ⚠️ C: hanya ±200 MB bebas | cache Pub & Gradle dipindah ke E: |

Karena MySQL Laragon tidak berjalan otomatis, server dinyalakan manual:

```bash
"C:/laragon/bin/mysql/mysql-8.4.3-winx64/bin/mysqld.exe" \
  --defaults-file="C:/laragon/bin/mysql/mysql-8.4.3-winx64/my.ini"
```

---

## 2. Menjalankan backend

```bash
cd toy-store-api

```

Konfigurasi `.env` sudah menunjuk ke database `toy_store` (MySQL, user `root`, tanpa password).
Untuk membuat ulang data demo:

```bash
php artisan migrate:fresh --seed
```

### Akun demo (password semua: `password`)

| Email | Role | Hak akses |
| --- | --- | --- |
| `owner@toystore.test` | owner | semua fitur + laba/rugi + kelola akun |
| `admin@toystore.test` | admin | produk, kategori, distributor, pembelian, stok, laporan penjualan |
| `kasir@toystore.test` | kasir | transaksi penjualan + riwayat nota sendiri |

---

## 3. Menjalankan aplikasi Flutter

```bash
cd toy_store
flutter pub get
flutter run                       # emulator Android
flutter build apk --release       # APK release
```

Alamat API default: `http://10.0.2.2:8000/api` (emulator Android).
Untuk HP fisik, ubah lewat tombol **Server** di halaman login atau menu Profil →
Alamat Server API, isi `http://IP-LAN-komputer:8000/api`, dan pastikan HP + komputer
berada di jaringan yang sama. Alamat disimpan di secure storage.

### Catatan build di mesin ini

Drive C: hampir penuh, jadi cache diarahkan ke drive E:

```bash
export PUB_CACHE=/e/marsel/project/.freebuff/pub-cache
export GRADLE_USER_HOME='E:\gradle-home'
flutter build apk --release
```

---

## 4. Hasil pengujian

| Pengujian | Perintah | Hasil |
| --- | --- | --- |
| Backend otomatis | `php artisan test` | **44 test lulus** (145 assertion) |
| Analisis statis Flutter | `flutter analyze` | **No issues found** |
| Unit + widget test Flutter | `flutter test` | **14 test lulus** |
| API langsung (HTTP) | `node scripts/api-smoke.mjs` | **43 cek lulus** |
| Integrasi Flutter → Laravel | `dart run tool/api_integration_check.dart` | **24 cek lulus** |

Cakupan yang dibuktikan otomatis:

- login benar/salah, akun nonaktif, logout menghapus token (401 setelah logout);
- kasir ditolak (403) saat mengelola produk, stok, pembelian, pengguna, dan laba/rugi;
- admin ditolak pada laba/rugi & kelola pengguna (owner saja);
- penjualan: harga & total dihitung backend, nota unik, stok berkurang, stok tidak cukup ditolak;
- transaksi gagal tidak menyisakan perubahan stok parsial (rollback);
- pembelian: draft tidak menambah stok, konfirmasi menambah stok, konfirmasi ganda ditolak;
- stok masuk/keluar/opname selalu tercatat di `stock_movements`;
- laporan laba/rugi memakai HPP dari `unit_cost` item terjual (bukan total pembelian) dan
  rumus laba kotor/bersih konsisten;
- filter periode (hari ini, minggu, bulan, tahun, rentang khusus) membatasi data.

---

## 5. Struktur proyek

```
toy_store/                     Flutter
├── lib/core/                  warna, ukuran, tema, ApiClient, secure storage, formatter
├── lib/models/                user, product, category, sale, purchase, stock, reports
├── lib/repositories/          pemanggilan endpoint bertipe
├── lib/providers/             state management (provider)
├── lib/screens/               splash, auth, dashboard, sales, purchases, inventory,
│                              reports, profile
├── lib/widgets/               kartu, badge stok, chart, cart sheet, shell navigasi
├── tool/api_integration_check.dart
└── assets/                    logo.png, app_icon.png, font Nunito

toy-store-api/                 Laravel
├── app/Http/Controllers       auth, dashboard, master data, transaksi, laporan
├── app/Http/Requests          validasi form
├── app/Http/Middleware        EnsureRole
├── app/Http/Resources         format respons JSON
├── app/Models                 Eloquent + relasi
├── app/Services               SaleService, PurchaseService, StockService, ReportService
├── database/migrations        skema sesuai PRD §7
├── database/seeders           akun, kategori, produk, distributor, transaksi demo
└── tests/Feature              44 feature test
```

---

## 6. Keputusan desain penting

- **Stok & uang dihitung backend.** Flutter hanya mengirim `product_id` dan `quantity`;
  harga, subtotal, diskon, dan validasi stok diputuskan Laravel.
- **Transaksi database.** `SaleService` memakai `DB::transaction` + `lockForUpdate`
  sehingga dua kasir tidak bisa menjual stok yang sama dan kegagalan membatalkan semuanya.
- **HPP dari `sale_items.unit_cost`** yang disalin saat transaksi, sehingga laporan lama
  tetap benar walau harga beli produk berubah.
- **Pembelian dua tahap**: draft → konfirmasi. Stok baru bertambah saat konfirmasi.
- **Audit stok**: setiap perubahan (penjualan, pembelian, manual) menulis `stock_movements`
  berisi produk, jumlah, jenis, alasan, pengguna, dan referensi transaksi.
- **Hak akses di backend**: middleware `role:owner,admin` dan `role:owner` pada route,
  bukan hanya menyembunyikan tombol di Flutter.
- **Token di secure storage** (Android Keystore), bukan SharedPreferences biasa.

---

## 7. Modul yang tersedia

- Splash animasi + login (validasi, indikator loading, pesan error, simpan token).
- Dashboard sesuai role: omzet harian/bulanan, jumlah produk/kategori, stok aman/menipis/habis,
  grafik 7 hari, produk terlaris, kartu laba bersih (owner).
- Kasir: katalog + pencarian + filter kategori, keranjang (tambah/kurang/hapus), checkout
  (diskon, metode bayar, uang diterima, kembalian), nota + salin teks nota, riwayat penjualan.
- Stok: daftar & pencarian produk, filter stok menipis, tambah/edit produk + upload gambar,
  detail produk, kategori, stok masuk/keluar/opname, riwayat stok.
- Pembelian: distributor, daftar pembelian (draft/selesai), tambah pembelian, detail +
  konfirmasi.
- Laporan: penjualan (grafik, metode bayar, produk terlaris), pembelian & stok,
  laba/rugi (HPP, laba kotor, biaya operasional, laba bersih), biaya operasional.
- Profil: hak akses, pengaturan alamat server, kelola pengguna (owner), logout.

---

## 8. Batasan yang perlu diketahui

1. **Uji di perangkat Android belum bisa dijalankan di mesin ini.** AVD `Pixel_9` terdaftar,
   tetapi folder system image-nya kosong (`system-images/android-36/google_apis_playstore/x86_64`
   hanya berisi `.installer`), sehingga emulator menolak boot dengan pesan
   *“This AVD's configuration is missing a kernel file”*. Percobaan memasang image baru ke
   drive E: (via `sdkmanager --sdk_root`) dihentikan karena unduhan berjalan ±16 MB/menit
   (image ±1,2 GB) dan drive C: hanya menyisakan ±2,5 GB.

   **Cara menguji APK di HP Android** (langkah yang tersisa untuk pengguna):

   ```bash
   # 1. pastikan server Laravel & MySQL jalan di komputer
   cd toy-store-api && php artisan serve --host=0.0.0.0 --port=8000

   # 2. cari IP LAN komputer, misal 192.168.1.10
   ipconfig

   # 3. pasang APK ke HP yang terhubung USB (USB debugging aktif)
   adb install -r toy_store/build/app/outputs/flutter-apk/app-release.apk
   ```

   Di aplikasi: halaman Login → tombol **Server** → isi `http://192.168.1.10:8000/api` →
   login `kasir@toystore.test` / `password`. HP dan komputer harus di jaringan Wi-Fi yang sama.

   Agar emulator bisa dipakai lagi: buka Android Studio → Device Manager → Pixel_9 →
   *Download* system image yang hilang (butuh ±1,5 GB ruang di C:).
2. APK release ditandatangani dengan **debug keystore** bawaan Flutter (cocok untuk tugas/uji).
   Untuk Google Play, buat keystore release sendiri lalu konfigurasi `android/app/build.gradle.kts`.
3. Nota dapat **disalin sebagai teks** (untuk dikirim via WhatsApp). Ekspor PDF/Excel dan cetak
   langsung ke printer belum diaktifkan — PRD memang mengizinkannya sebagai tahap lanjutan.
4. Server API masih HTTP untuk pengembangan lokal. Untuk produksi gunakan HTTPS.
#   t o y s t o r e  
 