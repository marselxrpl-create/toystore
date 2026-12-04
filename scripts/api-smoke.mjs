#!/usr/bin/env node
// Smoke test API Toy Store Management.
// Jalankan: node scripts/api-smoke.mjs  (butuh `php artisan serve` di port 8000)

const BASE = process.env.API_BASE ?? 'http://127.0.0.1:8000/api';

let pass = 0;
let fail = 0;
const failures = [];

function check(name, condition, detail = '') {
  if (condition) {
    pass += 1;
    console.log(`  PASS  ${name}`);
  } else {
    fail += 1;
    failures.push(name);
    console.log(`  FAIL  ${name}${detail ? ' -> ' + detail : ''}`);
  }
}

async function api(path, { method = 'GET', token, body } = {}) {
  const res = await fetch(`${BASE}${path}`, {
    method,
    headers: {
      Accept: 'application/json',
      ...(body ? { 'Content-Type': 'application/json' } : {}),
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    body: body ? JSON.stringify(body) : undefined,
  });

  const text = await res.text();
  let json = null;
  try {
    json = text ? JSON.parse(text) : null;
  } catch {
    json = { raw: text };
  }

  return { status: res.status, body: json };
}

async function login(email) {
  const res = await api('/login', {
    method: 'POST',
    body: { email, password: 'password', device_name: 'smoke-test' },
  });

  if (res.status !== 200) {
    throw new Error(`Login ${email} gagal: ${res.status} ${JSON.stringify(res.body)}`);
  }

  return res.body.token;
}

async function main() {
  console.log('\n[1] Autentikasi & role');
  const owner = await login('owner@toystore.test');
  const admin = await login('admin@toystore.test');
  const kasir = await login('kasir@toystore.test');
  check('login 3 role berhasil', !!owner && !!admin && !!kasir);

  const badLogin = await api('/login', {
    method: 'POST',
    body: { email: 'owner@toystore.test', password: 'passwordsalah' },
  });
  check('login password salah ditolak 422', badLogin.status === 422, `status ${badLogin.status}`);

  const noToken = await api('/products');
  check('tanpa token ditolak 401', noToken.status === 401, `status ${noToken.status}`);

  const me = await api('/me', { token: kasir });
  check('GET /me mengembalikan role kasir', me.body?.user?.role === 'kasir', JSON.stringify(me.body));

  console.log('\n[2] Dashboard per role');
  const dashOwner = await api('/dashboard', { token: owner });
  check('owner dashboard 200', dashOwner.status === 200);
  check('owner dashboard punya statistik produk', typeof dashOwner.body?.stats?.products === 'number');
  check('owner dashboard punya data laba', typeof dashOwner.body?.profit?.net_profit === 'number');
  check('angka dashboard dari database (produk > 0)', (dashOwner.body?.stats?.products ?? 0) > 0);

  const dashKasir = await api('/dashboard', { token: kasir });
  check('kasir dashboard 200', dashKasir.status === 200);
  check('kasir tidak menerima data laba/rugi', dashKasir.body?.profit === undefined);

  console.log('\n[3] Hak akses backend (bukan hanya UI)');
  const kasirCreateProduct = await api('/products', {
    token: kasir,
    method: 'POST',
    body: { category_id: 1, name: 'Produk Ilegal', sku: 'ILL-001', purchase_price: 1000, selling_price: 2000 },
  });
  check('kasir dilarang menambah produk (403)', kasirCreateProduct.status === 403, `status ${kasirCreateProduct.status}`);

  const kasirProfit = await api('/reports/profit-loss', { token: kasir });
  check('kasir dilarang membuka laba/rugi (403)', kasirProfit.status === 403, `status ${kasirProfit.status}`);

  const adminProfit = await api('/reports/profit-loss', { token: admin });
  check('admin dilarang membuka laba/rugi (403)', adminProfit.status === 403, `status ${adminProfit.status}`);

  const kasirUsers = await api('/users', { token: kasir });
  check('kasir dilarang mengelola pengguna (403)', kasirUsers.status === 403, `status ${kasirUsers.status}`);

  const ownerUsers = await api('/users', { token: owner });
  check('owner dapat melihat daftar pengguna', ownerUsers.status === 200 && Array.isArray(ownerUsers.body?.data));

  console.log('\n[4] Produk & kategori');
  const products = await api('/products?per_page=100', { token: kasir });
  check('daftar produk terbaca', products.status === 200 && products.body?.data?.length > 0);

  const search = await api('/products?search=Boneka', { token: owner });
  const searchNames = (search.body?.data ?? []).map((p) => `${p.name} ${p.sku}`.toLowerCase());
  check('pencarian produk by nama/SKU', searchNames.length > 0 && searchNames.every((n) => n.includes('boneka')));

  const categories = await api('/categories', { token: owner });
  check('daftar kategori terbaca (8 kategori seed)', (categories.body?.data ?? []).length >= 8);

  console.log('\n[5] Transaksi penjualan & stok');
  const target = products.body.data.find((p) => p.stock > 5);
  const beforeStock = target.stock;

  const sale = await api('/sales', {
    token: kasir,
    method: 'POST',
    body: {
      customer_name: 'Pembeli Uji Otomatis',
      payment_method: 'cash',
      discount: 5000,
      items: [{ product_id: target.id, quantity: 2 }],
    },
  });

  check('penjualan tersimpan 201', sale.status === 201, `status ${sale.status} ${JSON.stringify(sale.body).slice(0, 200)}`);
  check('nomor nota unik terbentuk', /^INV-\d{8}-\d{4}$/.test(sale.body?.data?.invoice_number ?? ''), sale.body?.data?.invoice_number);
  check('total dihitung backend (bukan dari klien)', sale.body?.data?.total === target.selling_price * 2 - 5000, `total=${sale.body?.data?.total}`);

  const afterSale = await api(`/products/${target.id}`, { token: kasir });
  check('stok berkurang sesuai jumlah', afterSale.body?.data?.stock === beforeStock - 2, `${beforeStock} -> ${afterSale.body?.data?.stock}`);

  const movement = await api(`/stock-movements?product_id=${target.id}`, { token: admin });
  const saleMovement = (movement.body?.data ?? []).find((m) => m.reference_type === 'sale');
  check('pergerakan stok tercatat dengan referensi nota', !!saleMovement && saleMovement.type === 'out');

  const tooMany = await api('/sales', {
    token: kasir,
    method: 'POST',
    body: { payment_method: 'cash', items: [{ product_id: target.id, quantity: 99999 }] },
  });
  check('stok tidak cukup ditolak 422', tooMany.status === 422, `status ${tooMany.status}`);
  const afterFail = await api(`/products/${target.id}`, { token: kasir });
  check('transaksi gagal tidak mengubah stok', afterFail.body?.data?.stock === afterSale.body?.data?.stock);

  const emptyCart = await api('/sales', { token: kasir, method: 'POST', body: { payment_method: 'cash', items: [] } });
  check('keranjang kosong ditolak 422', emptyCart.status === 422);

  const kasirSales = await api('/sales', { token: kasir });
  check('kasir melihat riwayat penjualan', kasirSales.status === 200 && kasirSales.body?.data?.length > 0);

  console.log('\n[6] Pembelian: draft lalu konfirmasi');
  const suppliers = await api('/suppliers', { token: admin });
  const supplier = suppliers.body?.data?.[0];
  check('daftar distributor terbaca', !!supplier);

  const stockBeforePurchase = (await api(`/products/${target.id}`, { token: admin })).body.data.stock;

  const draft = await api('/purchases', {
    token: admin,
    method: 'POST',
    body: {
      supplier_id: supplier.id,
      notes: 'Uji otomatis restock',
      items: [{ product_id: target.id, quantity: 5, unit_cost: 10000 }],
    },
  });
  check('pembelian dibuat sebagai draft', draft.status === 201 && draft.body?.data?.status === 'draft');

  const stockAfterDraft = (await api(`/products/${target.id}`, { token: admin })).body.data.stock;
  check('draft belum menambah stok', stockAfterDraft === stockBeforePurchase, `${stockBeforePurchase} -> ${stockAfterDraft}`);

  const confirm = await api(`/purchases/${draft.body.data.id}/confirm`, { token: admin, method: 'POST' });
  check('konfirmasi pembelian berhasil', confirm.status === 200 && confirm.body?.data?.status === 'completed', `status ${confirm.status}`);

  const stockAfterConfirm = (await api(`/products/${target.id}`, { token: admin })).body.data.stock;
  check('stok bertambah setelah konfirmasi', stockAfterConfirm === stockBeforePurchase + 5, `${stockBeforePurchase} -> ${stockAfterConfirm}`);

  const reConfirm = await api(`/purchases/${draft.body.data.id}/confirm`, { token: admin, method: 'POST' });
  check('konfirmasi ganda ditolak (stok tidak dobel)', reConfirm.status === 422, `status ${reConfirm.status}`);

  console.log('\n[7] Laporan');
  const profit = await api('/reports/profit-loss?period=month', { token: owner });
  const p = profit.body?.data;
  check('laporan laba/rugi 200', profit.status === 200);
  check('rumus laba kotor = penjualan bersih - HPP', p && Math.abs(p.gross_profit - (p.net_sales - p.hpp)) < 0.01, JSON.stringify({ net: p?.net_sales, hpp: p?.hpp, gross: p?.gross_profit }));
  check('rumus laba bersih = laba kotor - biaya operasional', p && Math.abs(p.net_profit - (p.gross_profit - p.operational_cost)) < 0.01);
  check('HPP berasal dari unit_cost item penjualan', (p?.hpp ?? 0) > 0);
  check('grafik harian tersedia', Array.isArray(p?.daily) && p.daily.length > 0);

  const salesReport = await api('/reports/sales?period=month', { token: admin });
  check('laporan penjualan untuk admin', salesReport.status === 200 && salesReport.body?.data?.transactions > 0);

  const customWrong = await api('/reports/sales?period=custom&date_from=2026-01-10&date_to=2026-01-01', { token: admin });
  check('rentang tanggal terbalik ditolak 422', customWrong.status === 422, `status ${customWrong.status}`);

  const stockReport = await api('/reports/stock?period=month', { token: admin });
  check('laporan stok & stok menipis', stockReport.status === 200 && Array.isArray(stockReport.body?.data?.low_stock));

  console.log('\n[8] Logout');
  const logout = await api('/logout', { token: kasir, method: 'POST' });
  check('logout 200', logout.status === 200);
  const afterLogout = await api('/dashboard', { token: kasir });
  check('token lama tidak berlaku setelah logout (401)', afterLogout.status === 401, `status ${afterLogout.status}`);

  console.log(`\nHasil: ${pass} lulus, ${fail} gagal`);
  if (fail > 0) {
    console.log('Gagal:', failures.join(' | '));
    process.exit(1);
  }
}

main().catch((error) => {
  console.error('ERROR:', error.message);
  process.exit(1);
});
