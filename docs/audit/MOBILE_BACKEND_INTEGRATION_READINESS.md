# WKM Mobile — Backend Integration Readiness Audit

**Tanggal Audit:** 9 Desember 2026  
**Repository Mobile:** `D:\Kuliah - Semester 3 - 2026\PBL\WKM\mobile-frontend` (branch: `refactor/feature-based-mvvm-views`)  
**Repository Backend:** `D:\Kuliah - Semester 3 - 2026\PBL\WKM\backend-build` (branch: `build`)  
**Sifat Dokumen:** Audit READ-ONLY persiapan integrasi Flutter dengan Customer API (Tahap 1–3.2).

---

## 1. Ringkasan Eksekutif & Status Kesiapan

Aplikasi Flutter `mobile-frontend` saat ini sudah memiliki struktur **Feature-Based MVVM** yang rapi (`models`, `repositories`, `viewmodels`, `views`), validasi UI form, keranjang/checkout, QRIS UI, tracking pesanan, profil, alamat, serta test suite widget/unit lokal. Namun, **100% layer data pada `mobile-frontend` masih berjalan secara lokal/simulasi in-memory** tanpa HTTP client, tanpa penyimpanan token sesi, dan belum terhubung ke `backend-build`.

Di sisi lain, `backend-build` sudah selesai mengimplementasikan dan menguji **Customer Account & Catalog API (Tahap 2 + Security Hardening)** serta **Customer Orders, Midtrans Sandbox QRIS, Cashier Payment, dan Webhook (Tahap 3 + Tahap 3.1)**.

**Kesimpulan Kesiapan:** Backend API sudah siap untuk diintegrasikan di jalur lokal/pengembangan, sedangkan `mobile-frontend` membutuhkan penambahan dependency jaringan/storage/QR, pembuatan API service + token manager, pembaruan model & repository agar sesuai kontrak JSON aktual backend, serta penyesuaian alur checkout, promo, password policy, OTP reset password, dan polling status pembayaran/pesanan.

---

## 2. Kondisi Aktual Flutter (`mobile-frontend`)

### 2.1 Struktur Folder & Arsitektur MVVM

Aplikasi mengikuti pola **Feature-Based MVVM** menggunakan `ChangeNotifier` bawaan Flutter dan `AnimatedBuilder` (tanpa package state management eksternal):

- **Entry & Navigasi Utama:**
  - `lib/main.dart`: `MyApp` -> `SplashScreen` -> `OnboardingPage` atau `MainNavigation` (`IndexedStack` dengan 4 tab: `DashboardScreen`, `MenuScreen`, `OrdersScreen`, `ProfileScreen`).
  - `lib/data/order_store.dart`: Singleton wrapper di atas `OrderRepository` + `OrderViewModel` yang dipakai bersama lintas halaman.
  - `lib/theme/wkm_style.dart` & `lib/widgets/*`: Komponen tema (`WkmColors`, tombol, card, skeleton, `WkmBottomNav`, `WkmCartIcon`).
- **Modul Fitur (`lib/features/<feature>/{models,repositories,viewmodels,views}`):**
  - `splash` & `onboarding`: Pengecekan sesi demo lokal (`AuthViewModel.hasActiveSession`) lalu navigasi `Navigator.push` / `pushReplacement` / `pushAndRemoveUntil`.
  - `auth`: `AuthUser`, `AuthRepository`, `AuthViewModel`, `LoginPage`, `RegisterPage`, `ForgotPasswordPage`, `ResetPasswordPage`, `ResetSuccessPage`.
  - `dashboard`: `DashboardRepository`, `DashboardViewModel`, `DashboardScreen`, `PromoDetailScreen`.
  - `menu`: `Menu`, `MenuRepository`, `MenuViewModel`, `MenuDetailViewModel`, `MenuScreen`, `MenuDetailScreen`.
  - `search`: `SearchRepository`, `SearchViewModel`, `SearchScreen`.
  - `orders`: `CartItem`, `Order`, `OrderRepository`, `OrderViewModel`, `TrackingViewModel`, `CartScreen`, `CheckoutScreen`, `PaymentCodeScreen`, `OrderSuccessScreen`, `OrdersScreen`, `OrderDetailScreen`, `TrackingScreen`.
  - `profile`: `Profile`, `ProfileMenuItem`, `ProfileRepository`, `ProfileViewModel`, `ProfileScreen`, `EditProfileScreen`.
  - `address`: `Address`, `AddressRepository`, `AddressViewModel` (`shared` singleton), `AddressScreen`.
  - `notification`: `NotificationModel`, `NotificationRepository`, `NotificationViewModel` (`shared` singleton), `NotificationScreen`.
  - `help`: `HelpItem`, `HelpRepository`, `HelpViewModel`, `HelpScreen`.

### 2.2 Dependency pada `pubspec.yaml`

Saat ini `pubspec.yaml` (`sdk: ^3.13.0`) hanya memiliki:
- `flutter` (SDK)
- `cupertino_icons: ^1.0.8`
- `google_fonts: ^9.0.0`
- Dev: `flutter_test`, `flutter_lints: ^6.0.0`

Belum ada dependency HTTP client, persistent secure storage token, env/config loader, maupun QR code renderer.

### 2.3 Kondisi Setiap Fitur Saat Ini

| Fitur | Kondisi Aktual (Berjalan Lokal vs Simulasi) |
|---|---|
| **Auth (Login, Register, Lupa Password, Logout)** | Seluruh method `AuthRepository` (`login`, `register`, `sendResetLink`, `resetPassword`) hanya memakai `Future.delayed` dan membuat `AuthUser(username, email)` di memori. Tidak ada Bearer token, tidak ada `name`/`phone` saat registrasi, dan reset password tidak memakai input 6-digit OTP. |
| **Session Persistence** | Tidak ada penyimpanan sesi persisten. `SplashScreen` mengecek `_currentUser` di memori yang selalu `null` saat cold start. |
| **Profil & Edit Profil** | `ProfileRepository.instance` in-memory singleton (`_defaultProfile`). `EditProfileScreen` menggabungkan ubah profil + field `password` opsional dalam satu form tanpa `currentPassword`, dan perubahan tidak dikirim ke server. |
| **Alamat** | `AddressRepository` in-memory dengan 1 alamat mock awal (`Valentino`, `Malang`). `DashboardScreen` menampilkan alamat utama atau fallback `'Sawojajar'`. |
| **Menu & Kategori** | `MenuRepository` hardcode 7 item dengan asset lokal (`assets/images/*.png`) dan 4 kategori (`Semua`, `Kopi`, `Non-Kopi`, `Makanan`). Tidak ada `id` DB, stok, maupun status ketersediaan. |
| **Pencarian** | `SearchRepository` mengambil daftar menu dari `MenuRepository` lokal; filter & sorting berjalan sepenuhnya client-side. |
| **Dashboard & Promo** | `DashboardScreen` & `PromoDetailScreen` men-hardcode promo `Paket Hemat Kenyang` (Rp25.000, normal Rp32.000, komposisi `Es Jeruk + Ayam Geprek + Sambal Matah`), dimasukkan ke cart sebagai item teks biasa tanpa `promoId`. |
| **Cart & Checkout** | `OrderRepository` mengelola `_cart` di memori. `CheckoutScreen` memilih `Dine-in` / `Take Away`, nomor meja, catatan, dan 3 metode bayar (`QRIS`, `E-Wallet Langsung`, `Bayar Kasir`). Harga dihitung murni client-side (termasuk `+Rp5.000` untuk `extraShot`, tanpa perhitungan pajak toko). |
| **Pembayaran QRIS & Kasir** | `PaymentCodeScreen` menggambar QR static vector (`_QrisPainter`), countdown 15 menit lokal, dan tombol `"SAYA SUDAH BAYAR"` langsung memanggil `markOrderPaid()` lokal setelah delay 1,2 detik. |
| **Riwayat, Detail & Tracking** | `OrderRepository` mencampur `_orders` sesi saat ini dengan 5 `_sampleOrders` (`WK-001`..`WK-011`). `TrackingScreen` memajukan status sendiri dengan `Timer.periodic(8s)` dan tombol simulasi manual (`Sedang Diproses -> Siap Diantar -> Selesai`). |
| **Notifikasi** | `NotificationRepository` berisi 3 item statis hardcoded dengan status baca in-memory. |
| **Bantuan (Help)** | `HelpRepository` berisi 6 FAQ statis lokal (aman tetap lokal, namun isi teks perlu disesuaikan jika metode bayar/OTP berubah). |

---

## 3. Kondisi Aktual Customer API (`backend-build`)

Berdasarkan inspeksi langsung pada `src/routes/customer.routes.ts`, `src/controllers/customer-*.controller.ts`, `src/models/{customer,customer-address,menu,promo,payment}.model.ts`, `src/validators/customer-*.validator.ts`, dan `src/utils/midtrans.ts`:

### 3.1 Autentikasi & Keamanan

- **Skema Auth:** `Authorization: Bearer <token>` (`customer_sessions`, berlaku 30 hari, token di-hash SHA-256 di DB). Terpisah total dari cookie Staff `wk_session`.
- **Bypass CSRF:** `src/app.ts` mengizinkan `/api/customer` dan `/api/customer/*` tanpa `Origin` check Web POS.
- **Kebijakan Password (`validateNewPassword`):** Minimal 8 karakter, wajib huruf besar, huruf kecil, angka, simbol, dan **tidak boleh mengandung spasi**.
- **Rate Limit & Lockout:** Login dibatasi IP (`30/10m`), identifier/akun (`12/10m`), dan lockout DB (`423`, 60 detik setelah 5 gagal). Request OTP dibatasi IP (`10/10m`) dan per email (`5/10m`); reset OTP dibatasi IP (`30/10m`), email (`10/10m`), dan maks 5 percobaan per OTP (`429`).

### 3.2 Daftar Endpoint Customer API Tersedia

| Domain | Method & Path | Auth | Ringkasan Request & Response Aktual |
|---|---|---|---|
| **Auth** | `POST /api/customer/auth/register` | Public | Body: `{ username, email, password, name?, phone? }` -> `201 { token, expiresAt, user }` (`name` default ke `username`; `phone` opsional string `''`). |
| **Auth** | `POST /api/customer/auth/login` | Public | Body: `{ identifier \| email \| username, password }` -> `200 { token, expiresAt, user }`. |
| **Auth** | `POST /api/customer/auth/logout` | Bearer | Hapus sesi saat ini -> `204`. |
| **Auth** | `POST /api/customer/auth/password` | Bearer | Body: `{ currentPassword, newPassword }` -> `204` (mencabut sesi lain). |
| **Auth** | `POST /api/customer/auth/forgot-password` | Public | Body: `{ email }` -> `200 { message }` (+ `devOtp`, `expiresInMinutes` hanya bila `NODE_ENV=development` & `ALLOW_DEV_OTP=true`; `OTP_HMAC_SECRET` wajib terpasang atau `503`). |
| **Auth** | `POST /api/customer/auth/reset-password` | Public | Body: `{ email, otpCode, newPassword }` -> `200 { message }` (mencabut seluruh sesi aktif). |
| **Profil** | `GET /api/customer/me` | Bearer | `200 { user: { id, name, username, email, phone, status, createdAt } }`. |
| **Profil** | `PATCH /api/customer/me` | Bearer | Body: `{ name, username, email, phone }` (keempat field wajib tervalidasi) -> `200 { user }`. |
| **Alamat** | `GET /api/customer/addresses` | Bearer | `200 { addresses: [...] }` (`isPrimary DESC`). |
| **Alamat** | `POST /api/customer/addresses` | Bearer | Body: `{ label, recipientName, phoneNumber, fullAddress, isPrimary? }` (`phoneNumber` wajib) -> `201 { address }`. |
| **Alamat** | `PUT /api/customer/addresses/:id` | Bearer | Body sama seperti `POST` -> `200 { address }` (`404` jika bukan milik akun). |
| **Alamat** | `DELETE /api/customer/addresses/:id` | Bearer | `204` (auto-promote alamat tersisa jika primary terhapus). |
| **Alamat** | `PATCH /api/customer/addresses/:id/primary` | Bearer | `200 { address }`. |
| **Katalog** | `GET /api/customer/menus?category=&q=` | Public | `200 { menu: [{ id, name, category, price, description, image, isAvailable, stock, popular }] }` (`costPrice` dihilangkan). |
| **Katalog** | `GET /api/customer/menus/:id` | Public | `200 { item }` atau `404`. |
| **Katalog** | `GET /api/customer/categories` | Public | `200 { categories: [{ id, label, count }] }`. |
| **Promo** | `GET /api/customer/promos` | Public | `200 { promos: [{ id, title, subtitle, description, image, normalPrice, promoPrice, discountAmount, discountPercent, isAvailable, startsAt, endsAt, items: [...] }] }`. |
| **Promo** | `GET /api/customer/promos/:id` | Public | `200 { promo }` (`prm-hemat-kenyang`: `normalPrice: 30000`, `promoPrice: 25000`, `discountAmount: 5000`, `discountPercent: 17`, `items`: Nasi Goreng Kampung Wong Kito + Es Teh Manis Jumbo Wong Kito). |
| **Order** | `POST /api/customer/orders` | Bearer | Header opsional `Idempotency-Key`. Body: `{ orderType: 'dine_in' \| 'takeaway', paymentMethod: 'qris' \| 'cash', tableNumber?, addressId?, notes?, items?: [{ menuItemId, quantity, notes? }], promos?: [{ promoId, quantity, notes? }] }` -> `201 { order }` (atau `200 { order, idempotent: true }`). |
| **Order** | `GET /api/customer/orders` | Bearer | `200 { orders: CustomerOrderView[] }` (maks 100 terbaru; otomatis mengeksekusi sweep order kedaluwarsa). |
| **Order** | `GET /api/customer/orders/:id` | Bearer | `200 { order: CustomerOrderView }` (`404` jika bukan milik akun). |
| **Order** | `POST /api/customer/orders/:id/cancel` | Bearer | Hanya untuk `pending` + `unpaid` -> `200 { order }` (QRIS mengecek status Midtrans terlebih dulu sebelum cancel lokal). |

*(Catatan: Tidak ada endpoint `/api/customer/notifications` di `backend-build`; `/api/notifications` hanya untuk cookie sesi Staff/POS.)*

---

## 4. Tabel Kompatibilitas

| Fitur Flutter | Kondisi Sekarang | Endpoint Backend | Kesesuaian | Pekerjaan yang Dibutuhkan |
|---|---|---|---|---|
| **Login** | Mock delay; validasi hanya format email; tidak menyimpan token | `POST /api/customer/auth/login` | **Mismatch sedang** | Tambah API call, terima `identifier` (email/username), simpan `token` & `user` ke secure storage, tangani `401`/`403`/`423`/`429`. |
| **Register** | Mock delay; hanya kirim `username`, `email`, `password` (min 6) | `POST /api/customer/auth/register` | **Mismatch tinggi** | Tambah field `name` (opsional/disarankan) & `phone` (opsional), sesuaikan aturan password (8 char, huruf besar, kecil, angka, simbol, tanpa spasi), simpan token sesi. |
| **Forgot & Reset Password** | Simulasi link; `ResetPasswordPage` tidak memiliki input OTP 6 digit & cek simbol password | `POST /api/customer/auth/forgot-password`, `POST /api/customer/auth/reset-password` | **Mismatch tinggi** | Tambah field `otpCode` (6 digit) di `ResetPasswordPage`, perbarui teks UX dari "link reset" ke "kode OTP", perkuat validator password, tangani `400`/`429`/`503` (opsi dev tampilkan petunjuk jika mode dev mengembalikan `devOtp` untuk QA saja). |
| **Splash / Session Guard** | Cek `_currentUser` in-memory | `GET /api/customer/me` | **Mismatch tinggi** | Muat token dari secure storage saat startup, validasi via `GET /api/customer/me`; hapus token & arahkan ke login bila `401`. |
| **Logout** | Reset in-memory lokal | `POST /api/customer/auth/logout` | **Mismatch rendah** | Panggil API logout (best-effort) dengan Bearer token, lalu bersihkan secure storage & seluruh state lokal (`Profile`, `Address`, `OrderStore`, `Search`). |
| **Profil & Edit Profil** | Singleton lokal; `EditProfileScreen` punya field password opsional tanpa `currentPassword` & tanpa `phone` | `GET /api/customer/me`, `PATCH /api/customer/me`, `POST /api/customer/auth/password` | **Mismatch tinggi** | Tambah field `phone` di model `Profile` & form `EditProfileScreen`; pisahkan alur ubah profil (`PATCH /me`) dengan alur ubah password (`POST /auth/password` yang mewajibkan `currentPassword`). |
| **Alamat** | List in-memory dengan 1 mock default | `GET/POST/PUT/DELETE/PATCH primary /api/customer/addresses` | **Sesuai (model hampir sama)** | Ganti `AddressRepository` menjadi async API-backed; tambah `fromJson`/`toJson`, loading/error state, dan sinkronisasi alamat utama dari server. |
| **Menu & Kategori** | 7 item hardcoded + asset lokal; 4 kategori Title Case; tanpa `id` & `stock` | `GET /api/customer/menus`, `GET /api/customer/menus/:id`, `GET /api/customer/categories` | **Mismatch tinggi** | Tambah `id`, `isAvailable`, `stock`, `popular` di model `Menu`; ganti gambar ke `Image.network` + fallback placeholder; ambil kategori dinamis dari `/categories`; tampilkan status habis/stok terbatas. |
| **Pencarian** | Filter lokal di `SearchViewModel` | `GET /api/customer/menus?category=&q=` | **Mismatch sedang** | Ambil katalog dari repository terintegrasi (atau query endpoint dengan `category` & `q`), perbarui filter kategori agar dinamis mengikuti API (`kopi`, `non-kopi`, `makanan`, `cemilan`, `signature`). |
| **Dashboard & Promo** | Promo hardcoded (`Es Jeruk + Ayam Geprek`, normal Rp32.000); cart item biasa tanpa `promoId` | `GET /api/customer/promos`, `GET /api/customer/promos/:id` | **Mismatch kritis** | Buat model `Promo` & `PromoItem`, ambil dari API, tampilkan komposisi aktual (`Nasi Goreng Kampung Wong Kito` + `Es Teh Manis Jumbo Wong Kito`, normal Rp30.000, diskon 17%), dan dukung tipe promo pada `CartItem` (`promoId`). |
| **Menu Detail & Add to Cart** | Tambah `+Rp5.000` `extraShot` di harga lokal | `POST /api/customer/orders` (hanya `menuItemId`, `quantity`, `notes`) | **Mismatch tinggi** | Sesuaikan opsi kustomisasi (`sugarLevel`, `temperature`, `note`) ke string `notes` pesanan, dan hilangkan modifier harga `+5000` yang tidak ada di backend (atau jadikan catatan gratis/menu terpisah). |
| **Checkout** | Punya opsi `'E-Wallet Langsung'`; tidak kirim `promos`/`menuItemId`; tanpa pajak 10% & `Idempotency-Key` | `POST /api/customer/orders` | **Mismatch kritis** | Hapus opsi `'E-Wallet Langsung'`; map `'Dine-in'`->`'dine_in'`, `'Take Away'`->`'takeaway'`, `'QRIS'`->`'qris'`, `'Bayar Kasir'`->`'cash'`; kirim `items` & `promos` berbasis ID; hitung/tampilkan estimasi pajak toko atau tampilkan total server; kirim `Idempotency-Key`; tangani `409` (stok/promo/maks 3 order/idempotent in-flight) & `429`/`502`/`503`. |
| **Pembayaran QRIS** | QR painter statis; tombol `"SAYA SUDAH BAYAR"` menandai lunas lokal | Data `order.payment` + polling `GET /api/customer/orders/:id` + `POST .../cancel` | **Mismatch kritis** | Tampilkan QR asli dari `payment.qrImageUrl` atau render `payment.qrString`; sinkronkan countdown dari `payment.remainingSeconds`/`expiresAt`; ganti fungsi tombol `"Saya Sudah Bayar"` menjadi pengecekan status ke `GET /api/customer/orders/:id` + polling berkala; hubungkan pembatalan ke `POST .../cancel`. |
| **Pembayaran Kasir** | Langsung dianggap `'Lunas'` di `OrderRepository.checkout()` | `POST /api/customer/orders` (`cash`) -> `GET /api/customer/orders/:id` | **Mismatch tinggi** | Tampilkan status `'Menunggu Pembayaran Kasir'` + countdown `30` menit (`payment.remainingSeconds`) di `OrderSuccessScreen` / `OrderDetailScreen`, baru berubah `'Lunas'` setelah kasir mengonfirmasi di POS/Kasir. |
| **Riwayat, Detail & Tracking** | 5 `_sampleOrders` hardcoded; `TrackingViewModel` pakai timer 8s mengubah status lokal | `GET /api/customer/orders`, `GET /api/customer/orders/:id` | **Mismatch kritis** | Hapus `_sampleOrders` & mutasi status lokal; map enum backend (`pending`, `accepted`, `processing`, `ready`, `completed`, `cancelled`, `unpaid`/`paid`); ganti timer simulasi tracking dengan polling `GET /api/customer/orders/:id`; tambahkan filter/tab untuk dibatalkan & kedaluwarsa serta akses ulang pembayaran pending. |
| **Notifikasi** | 3 item hardcoded lokal | Belum ada endpoint customer (`/api/notifications` khusus Staff) | **Gap arsitektur** | Sinkronkan notifikasi pelanggan dari polling status `GET /api/customer/orders` + `GET /api/customer/promos` (atau minta penambahan endpoint khusus customer bila dibutuhkan nanti). |

---

## 5. Daftar Data Mock / Hardcoded yang Harus Diganti

1. `lib/features/auth/repositories/auth_repository.dart`: seluruh simulasi `login`, `register`, `sendResetLink`, `resetPassword`, `_currentUser` in-memory.
2. `lib/features/profile/repositories/profile_repository.dart`: `_defaultProfile` (`Pelanggan Wong Kito`) dan penyimpanan in-memory.
3. `lib/features/address/repositories/address_repository.dart`: `_defaultAddresses()` (`id: '1'`, `Valentino`, `Malang, Jawa Timur`) + `DashboardScreen` fallback `'Sawojajar'` (`lib/features/dashboard/views/dashboard_screen.dart`).
4. `lib/features/menu/repositories/menu_repository.dart`: daftar `_menus` (7 item statis + `assets/images/*.png`) dan `_categories` statis.
5. `lib/features/dashboard/views/dashboard_screen.dart` & `promo_detail_screen.dart`: banner & detail promo `Paket Hemat Kenyang` (`Rp32.000`, `22%`, `Es Jeruk + Ayam Geprek + Sambal Matah`).
6. `lib/features/orders/repositories/order_repository.dart`: `_sampleOrders` (`WK-001`..`WK-011`), `_orderCounter`, `markOrderPaid`, `updateOrderStatus` lokal, dan mock `checkout()` lokal.
7. `lib/features/orders/views/checkout_screen.dart`: opsi pembayaran `'E-Wallet Langsung'` (harus dihapus karena ditolak backend).
8. `lib/features/orders/views/payment_screen.dart`: `_QrisPainter` vector dummy, `NMID` statis, timer lokal statis 15 menit, dan simulasi `"Saya Sudah Bayar"`.
9. `lib/features/orders/viewmodels/tracking_viewmodel.dart` & `tracking_screen.dart`: timer 8 detik yang memajukan status pesanan secara lokal.
10. `lib/features/notification/repositories/notification_repository.dart`: 3 notifikasi statis (`order-ready`, `order-processing`, `promo-package`).

---

## 6. Ringkasan Mismatch Kritis & Sedang (Request, Response, Tipe, Validasi, Navigasi)

1. **Contract & Payload Checkout (`POST /api/customer/orders`):**
   - Flutter `CartItem` hanya menyimpan `menuName` & `menuImage` (tanpa `menuItemId` atau `promoId`). Backend wajib menerima `menuItemId` (dalam `items`) atau `promoId` (dalam `promos`).
   - Backend hanya menerima `orderType` (`'dine_in' | 'takeaway'`) dan `paymentMethod` (`'qris' | 'cash'`); UI Flutter saat ini masih memakai label display (`'Dine-in'`, `'Take Away'`, `'QRIS'`, `'E-Wallet Langsung'`, `'Bayar Kasir (Cash / Tunai)'`).
   - Flutter menjumlah `extraShot (+Rp5.000)` dan tidak menghitung pajak (`taxRate: 10%`), sementara backend menolak modifikasi harga dari klien dan menghitung `total = subtotal - discount + tax`.
2. **Kontrak Data Promo (`GET /api/customer/promos`):**
   - Flutter menampilkan komposisi dan harga coret fiktif (`Rp32.000` / Ayam Geprek + Es Jeruk), bertentangan dengan data PostgreSQL (`Rp30.000` / Nasi Goreng Kampung Wong Kito + Es Teh Manis Jumbo Wong Kito).
3. **Kontrak Password & OTP (`AuthViewModel`, `RegisterPage`, `ForgotPasswordPage`, `EditProfileScreen`):**
   - Validator Flutter: min 6 karakter (login/register) atau min 8 huruf+angka (reset), sedangkan backend `validateNewPassword`: min **8 karakter + huruf besar + huruf kecil + angka + simbol + tanpa spasi**.
   - `RegisterPage` tidak menyediakan `phone` (opsional di backend) dan `name` terpisah.
   - `ResetPasswordPage` tidak menyediakan field `otpCode` (6 digit wajib di backend).
   - `EditProfileScreen` tidak menyediakan `phone` (wajib dikirim pada `PATCH /api/customer/me`) maupun `currentPassword` (wajib pada `POST /api/customer/auth/password`).
4. **Kontrak Status Order & Pembayaran:**
   - Backend menggunakan enum status bahasa Inggris (`pending`, `accepted`, `processing`, `ready`, `completed`, `cancelled`) dan `paymentStatus` (`unpaid` | `paid`), sementara seluruh UI & test Flutter eksisting mencocokkan string Indonesia (`'Sedang Diproses'`, `'Siap Diantar'`, `'Selesai'`, `'Lunas'`, `'Menunggu Pembayaran'`).
   - Status `'cancelled'` dan `'expired'` belum ditangani di tab/kartu `OrdersScreen` maupun `TrackingScreen`.
   - Pembatalan pembayaran QRIS di `PaymentCodeScreen` saat gagal/timeout pada endpoint `/cancel` (`503` bila Midtrans tidak dapat dihubungi) perlu pesan error yang menjaga order tetap ada di riwayat (`OrdersScreen`), bukan mengasumsikan order otomatis terhapus.
5. **Error Handling & HTTP Client:**
   - Saat ini repository melempar/mengembalikan `bool` atau `String?` sederhana tanpa `ApiException(statusCode, message, retryAfter)`. Error spesifik backend seperti `409` (stok habis, maks 3 order aktif, QRIS masih diproses), `423` (akun terkunci), `429` (rate limit), `502`/`503` (Midtrans sandbox gangguan) perlu dipetakan bersih ke ViewModel & UI.

---

## 7. Dependency yang Dibutuhkan di `pubspec.yaml`

Paket minimal yang disarankan ditambahkan saat Tahap Integrasi Mobile dimulai:
1. **`http`** (atau `dio`): Komunikasi REST JSON dengan `backend-build` (mendukung timeout, header `Authorization: Bearer`, dan `Idempotency-Key`). `http` lebih ringan karena sudah mencukupi kebutuhan endpoint REST sederhana + interceptor wrapper buatan sendiri.
2. **`flutter_secure_storage`**: Menyimpan Bearer token sesi pelanggan secara terenkripsi di Android Keystore / Keychain (bukan di memori atau SharedPreferences plaintext).
3. **`qr_flutter`** *(opsional bila merender `payment.qrString` langsung di client; alternatif lain menggunakan `Image.network(payment.qrImageUrl)` dari Midtrans dengan `qr_flutter` sebagai fallback offline/render tajam dari `qrString`)*.
4. *(Opsional untuk testing)* **`mockito` / `mocktail` atau `http/testing.dart` (`MockClient`)**: Sudah tersedia di `package:http/testing.dart` bila menggunakan `http`, untuk mempertahankan seluruh unit/widget test tanpa menyentuh server sungguhan.

Konfigurasi Base URL: gunakan `--dart-define=API_BASE_URL=http://10.0.2.2:4000` (untuk Android Emulator menuju localhost host) via helper `ApiConfig`, tidak di-hardcode mati ke localhost agar mudah diganti untuk device fisik/LAN/staging.

---

## 8. Hasil Pemeriksaan Kualitas (`flutter analyze`, `flutter test`, `backend typecheck`)

| Pemeriksaan | Status | Keterangan |
|---|---|---|
| **Backend `npm run typecheck` (`tsc --noEmit`)** | **Lulus (`0` error)** | Dijalankan langsung pada sesi ini di `backend-build` dan selesai dengan exit code `0`. |
| **`flutter analyze` (`mobile-frontend`)** | **Belum terverifikasi pada sesi ini** | Eksekusi gabungan `task-3003` menggantung tanpa output (~3 jam di sandbox) dan dibatalkan; sesuai instruksi, tidak dijalankan ulang pada tugas penulisan laporan ini. Perlu dijalankan terpisah (`flutter analyze --no-pub`) sebelum mulai coding integrasi. |
| **`flutter test` (`mobile-frontend`)** | **Belum terverifikasi pada sesi ini** | Termasuk dalam `task-3003` yang dibatalkan sebelum selesai. Status historis dari dokumen audit sebelumnya (`69` test) perlu diverifikasi ulang dengan `flutter test --no-pub` saat memulai Tahap Integrasi Mobile. |

---

## 9. Risiko Integrasi & Mitigasi

1. **Regresi pada 26 file test Flutter eksisting (`test/features/*`, `test/widget/*`):** Banyak widget test menguji state sinkron in-memory (`OrderStore.instance`, `AuthRepository()`, `AddressViewModel.shared`). Mengubah method repository menjadi `async` dan mewajibkan API call tanpa dependency injection / fake repository default akan mematahkan puluhan test lama sekaligus.
   - *Mitigasi:* Gunakan interface/abstraksi repository atau `http.Client` yang bisa di-inject (`MockClient` pada test), dan perbarui test yang memang menguji kontrak baru (seperti penghapusan `E-Wallet Langsung` dan penambahan OTP).
2. **Perbedaan Hostname Android Emulator vs Device Fisik:** `localhost` di Android Emulator mengarah ke emulator sendiri; harus menggunakan `10.0.2.2:4000` (atau IP LAN untuk perangkat fisik).
3. **Keterbatasan Midtrans Sandbox pada Jaringan Lokal:** Seperti ditemukan pada diagnostik jaringan sebelumnya (Tahap 3.2A), koneksi ke `api.sandbox.midtrans.com` di jaringan lokal tertentu mengalami TLS timeout, sedangkan endpoint lokal backend harus dapat menjangkau Sandbox agar `POST /api/customer/orders` (`qris`) mengembalikan `qrString`/`qrImageUrl` nyata.
4. **Pajak Toko (`taxRate: 10%`) & Pembulatan:** Jika keranjang Flutter tidak menampilkan estimasi pajak sebelum user menekan Bayar, user akan melihat lonjakan nominal 10% di layar QRIS/konfirmasi kasir. Sinkronkan info tarif pajak (atau tampilkan rincian `subtotal`, `discount`, `tax`, `total` dari server).
5. **Race & Retry saat Checkout QRIS (`Idempotency-Key` & Batas 3 Order Aktif):** Tanpa manajemen `Idempotency-Key` per percobaan checkout di `OrderViewModel`, ketukan ganda atau retry jaringan dapat menciptakan beberapa order `pending` dan cepat mengenai batas maksimal 3 order aktif (`409`).

---

## 10. Rekomendasi Urutan Implementasi Integrasi Mobile

Kerjakan bertahap agar setiap fase mudah diuji dan tidak mematahkan fitur yang belum tersentuh:

1. **Fase 1 — Infrastruktur HTTP, Konfigurasi, & Session Storage**
   - Tambah `http`, `flutter_secure_storage`, (dan `qr_flutter` jika perlu) ke `pubspec.yaml`.
   - Buat `ApiConfig` (`--dart-define=API_BASE_URL`), `TokenStorage`, dan `ApiClient` (injeksi header `Authorization: Bearer`, `Accept: application/json`, timeout, serta parsing standar error `{ error: ... }` + `Retry-After` menjadi `ApiException`).
2. **Fase 2 — Customer Auth, Session Restore, Profile, & Addresses**
   - Update `AuthUser`, `AuthRepository`, `AuthViewModel`, `SplashScreen`, `LoginPage` (`identifier`), `RegisterPage` (`name`, `phone`, password kuat), `ForgotPasswordPage` + `ResetPasswordPage` (input 6-digit `otpCode`).
   - Update `Profile`, `ProfileRepository`, `ProfileViewModel`, `EditProfileScreen` (tambah `phone`, pisahkan ubah profil `PATCH /me` dan ubah password `POST /auth/password` dengan `currentPassword`).
   - Update `Address`, `AddressRepository`, `AddressViewModel`, `AddressScreen` ke CRUD API `/api/customer/addresses` (async + loading/error state).
3. **Fase 3 — Catalog (Menus, Categories, Search) & Promos**
   - Update `Menu` model (`id`, `isAvailable`, `stock`, `popular`), `MenuRepository` (`/menus`, `/menus/:id`, `/categories`), `MenuScreen` (`Image.network`), `SearchViewModel`, dan `MenuDetailScreen` (hapus kalkulasi harga `+5000` `extraShot` client-side, gabungkan opsi ke `notes`).
   - Buat model `Promo` & `PromoItem`, hubungkan `DashboardScreen` & `PromoDetailScreen` ke `GET /api/customer/promos` & `/promos/:id`, dan dukung penambahan item promo (`promoId`) ke `CartItem`.
4. **Fase 4 — Checkout, Pembayaran (QRIS + Kasir), Orders, Tracking, & Notifikasi**
   - Hapus `'E-Wallet Langsung'` dari `CheckoutScreen`; petakan `orderType` (`dine_in`/`takeaway`) dan `paymentMethod` (`qris`/`cash`).
   - Hubungkan `OrderRepository.checkout()` ke `POST /api/customer/orders` dengan `Idempotency-Key`; tampilkan rincian `subtotal`, `discount`, `tax`, `total` dari server; tangani error `409`/`429`/`502`/`503`.
   - Perbarui `PaymentCodeScreen` untuk menampilkan `qrImageUrl` / `qrString` asli + countdown dari `remainingSeconds`, mengganti simulasi `"Saya Sudah Bayar"` dengan cek status / polling `GET /api/customer/orders/:id`, dan menghubungkan tombol batal ke `POST /api/customer/orders/:id/cancel`.
   - Perbarui `OrdersScreen`, `OrderDetailScreen`, dan `TrackingScreen` agar memakai polling `GET /api/customer/orders` & `GET /api/customer/orders/:id` (hapus `_sampleOrders` dan timer simulasi mutasi status lokal), serta sintesis notifikasi pelanggan dari perubahan status order & promo.
5. **Fase 5 — Verifikasi & Regresi**
   - Jalankan `flutter analyze` dan perbarui serta jalankan seluruh unit/widget test dengan `MockClient` + uji end-to-end terhadap `backend-build` lokal.

---

## 11. Daftar File Mobile yang Kemungkinan Perlu Diubah / Ditambah

**File Baru yang Disarankan:**
- `lib/core/config/api_config.dart`
- `lib/core/network/api_client.dart` & `api_exception.dart`
- `lib/core/storage/token_storage.dart`
- `lib/features/dashboard/models/promo.dart`
- `lib/features/dashboard/repositories/promo_repository.dart` *(atau gabung ke `DashboardRepository`)*

**File Eksisting yang Perlu Diperbarui:**
- [pubspec.yaml](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/pubspec.yaml)
- [main.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/main.dart) & [splash_screen.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/splash/views/splash_screen.dart)
- Auth: [auth_user.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/auth/models/auth_user.dart), [auth_repository.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/auth/repositories/auth_repository.dart), [auth_viewmodel.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/auth/viewmodels/auth_viewmodel.dart), [login_page.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/auth/views/login_page.dart), [register_page.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/auth/views/register_page.dart), [forgot_password_page.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/auth/views/forgot_password_page.dart)
- Profile & Address: [profile.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/profile/models/profile.dart), [profile_repository.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/profile/repositories/profile_repository.dart), [profile_viewmodel.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/profile/viewmodels/profile_viewmodel.dart), [profile_screen.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/profile/views/profile_screen.dart), [edit_profile_screen.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/profile/views/edit_profile_screen.dart), [address.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/address/models/address.dart), [address_repository.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/address/repositories/address_repository.dart), [address_viewmodel.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/address/viewmodels/address_viewmodel.dart), [address_screen.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/address/views/address_screen.dart)
- Catalog, Dashboard & Search: [menu.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/menu/models/menu.dart), [menu_repository.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/menu/repositories/menu_repository.dart), [menu_viewmodel.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/menu/viewmodels/menu_viewmodel.dart), [menu_detail_viewmodel.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/menu/viewmodels/menu_detail_viewmodel.dart), [menu_screen.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/menu/views/menu_screen.dart), [menu_detail_screen.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/menu/views/menu_detail_screen.dart), [dashboard_repository.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/dashboard/repositories/dashboard_repository.dart), [dashboard_viewmodel.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/dashboard/viewmodels/dashboard_viewmodel.dart), [dashboard_screen.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/dashboard/views/dashboard_screen.dart), [promo_detail_screen.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/dashboard/views/promo_detail_screen.dart), [search_repository.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/search/repositories/search_repository.dart), [search_viewmodel.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/search/viewmodels/search_viewmodel.dart)
- Orders, Checkout, Payment, Tracking & Notifications: [order_store.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/data/order_store.dart), [cart_item.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/orders/models/cart_item.dart), [order.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/orders/models/order.dart), [order_repository.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/orders/repositories/order_repository.dart), [order_viewmodel.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/orders/viewmodels/order_viewmodel.dart), [tracking_viewmodel.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/orders/viewmodels/tracking_viewmodel.dart), [checkout_screen.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/orders/views/checkout_screen.dart), [payment_screen.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/orders/views/payment_screen.dart), [order_success_screen.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/orders/views/order_success_screen.dart), [orders_screen.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/orders/views/orders_screen.dart), [order_detail_screen.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/orders/views/order_detail_screen.dart), [tracking_screen.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/orders/views/tracking_screen.dart), [notification_repository.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/notification/repositories/notification_repository.dart), [notification_viewmodel.dart](file:///d:/Kuliah%20-%20Semester%203%20-%202026/PBL/WKM/mobile-frontend/lib/features/notification/viewmodels/notification_viewmodel.dart)
- Test suite (`test/features/*`, `test/widget/*`) menyesuaikan perubahan kontrak repository & UI.
