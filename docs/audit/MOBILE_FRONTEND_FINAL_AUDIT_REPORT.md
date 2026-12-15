# Laporan Final Quality Assurance, Audit Kepatuhan UAS & Penyempurnaan — WKM Mobile

**Aplikasi:** Warkop Wong Kito (WKM) Mobile (`mobile_user`)  
**Branch Git:** `refactor/feature-based-mvvm-views` (basis commit `9d956f2`, tanpa commit/push/merge)  
**Target Perangkat QA:** Android Emulator `emulator-5554` (`1080x2400`) + Flutter Static Analysis & Automated Test Suite  
**Cakupan Audit:** UI/UX, Visual QA emulator, arsitektur Feature-Based MVVM, business logic & alur end-to-end, validasi input, kepatuhan UAS Pemrograman Mobile, serta evaluasi jujur integrasi Web, Backend, PostgreSQL, dan AI.

---

## 1. Executive Summary

Pemeriksaan menyeluruh dilakukan terhadap seluruh proyek `mobile-frontend` pasca-refaktor Feature-Based MVVM, termasuk lanjutan Visual QA langsung pada Android Emulator (`emulator-5554`), audit alur pengguna end-to-end, audit pemisahan tanggung jawab MVVM, peninjauan read-only terhadap repositori `backend/`, `backend-build/`, dan skema PostgreSQL `database-audit/` untuk menilai status integrasi nyata, serta penambahan test otomatis terarah.

**Hasil utama:**
- **Stabilitas & Build:** Aplikasi berhasil dibangun (`flutter build apk --debug`) dan berjalan lancar di emulator Android `emulator-5554` dari `SplashScreen` hingga siklus transaksi lengkap dan logout.
- **Kualitas Kode & Pengujian:** `flutter analyze` menghasilkan **0 issue** (`No issues found!`) dan `flutter test` lulus **76 dari 76 test** (69 test sebelumnya + 7 test baru pada 3 file widget test) across **26 file test** dan **57 file `lib/`**.
- **Perbaikan Final yang Diterapkan:** Ditemukan dan diperbaiki 8 isu nyata dari hasil Visual QA emulator & audit kode (sinkronisasi alamat live di header `DashboardScreen`, kesetaraan lebar/alignment 3 kartu rekomendasi Dashboard, penghapusan hardcode sorotan menu di View, penguatan kontras scrim + penghapusan tombol tutup ganda + perbaikan thumbnail `PromoDetailScreen`, penghapusan SnackBar yang menutupi tombol checkout saat pindah dari `MenuDetailScreen`/`PromoDetailScreen` ke `CartScreen`, penghapusan ikon AI menyesatkan pada `TrackingScreen`, perbaikan navigasi `Profile -> Riwayat Pesanan` agar langsung membuka tab `Riwayat` di `MainNavigation`, serta penyelarasan validasi form `OutlineInputBorder` pada `ForgotPasswordPage`, `ResetPasswordPage`, `RegisterPage`, dan styling tombol/input `AddressScreen`).
- **Kejujuran Evaluasi Integrasi & UAS:** Dari sisi **UI/UX, navigasi, validasi, struktur MVVM, dan pengujian lokal**, aplikasi sudah matang dan konsisten. Namun dari sisi **integrasi Backend/PostgreSQL nyata, persistensi lintas restart, serta AI**, statusnya masih **Belum terpenuhi** karena `pubspec.yaml` belum memiliki dependency HTTP client (`http`/`dio`) maupun penyimpanan lokal (`shared_preferences`/`flutter_secure_storage`/`sqflite`), seluruh data mobile masih simulasi in-memory, dan backend `wongkito_db` saat ini baru melayani dashboard staff web (`OWN-xxx`/`KSR-xxx`), belum memiliki endpoint registrasi/login/order pelanggan untuk mobile.

---

## 2. Metodologi & Ruang Lingkup Pemeriksaan

1. **Verifikasi Kondisi Awal:** Memastikan branch aktif tetap `refactor/feature-based-mvvm-views` dan baseline awal (`flutter analyze` bersih, 69 test awal lulus).
2. **Audit Statis & Kode Feature-Based MVVM:** Memeriksa seluruh 57 file di `lib/` mencakup `theme/`, `widgets/`, `data/`, dan 11 fitur (`splash`, `onboarding`, `auth`, `dashboard`, `menu`, `search`, `orders`, `profile`, `address`, `notification`, `help`).
3. **Visual QA pada Android Emulator (`emulator-5554`):** Menginstal APK debug dan menjalankan seluruh skenario nyata pada resolusi `1080x2400`, menangkap serta memeriksa screenshot sebelum dan sesudah perbaikan (`docs/audit/qa_screenshots/`).
4. **Perbaikan Terarah Tanpa Rewrite:** Memperbaiki seluruh cacat visual, inkonsistensi validasi, navigasi, dan kebocoran data/tampilan tanpa mengubah aturan harga/promo, tanpa menghapus fitur/test lama, dan tanpa menambah dependency baru.
5. **Penambahan Test Terarah & Regresi Penuh:** Menulis 3 file widget test baru untuk mengunci perbaikan Dashboard, navigasi Profil -> Riwayat, ikon Tracking non-AI, serta validasi UI Auth, lalu menjalankan `flutter analyze`, `flutter test`, build APK ulang, dan re-capture emulator.
6. **Audit Lintas-Sistem (Read-Only):** Memeriksa `backend/`, `backend-build/`, dan `database-audit/columns_202611260847.csv` secara read-only untuk memverifikasi kondisi nyata API, PostgreSQL (`wongkito_db`), dan fitur analitik AI.

---

## 3. Inventarisasi File & Struktur Feature-Based MVVM

Total source code di `mobile-frontend/lib/` berjumlah **57 file** yang terorganisasi sebagai berikut:

| Direktori / Fitur | Models | Repositories | ViewModels | Views | Utilitas / Shared |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Root & Shared | — | — | — | `main.dart` (`MyApp`, `MainNavigation`) | `theme/wkm_style.dart`, `data/order_store.dart`, `widgets/` (3 file) |
| `address` | `address.dart` | `address_repository.dart` | `address_viewmodel.dart` | `address_screen.dart` | — |
| `auth` | `auth_user.dart` | `auth_repository.dart` | `auth_viewmodel.dart` | `login_page.dart`, `register_page.dart`, `forgot_password_page.dart` | — |
| `dashboard` | — | `dashboard_repository.dart` | `dashboard_viewmodel.dart` | `dashboard_screen.dart`, `promo_detail_screen.dart` | — |
| `help` | `help_item.dart` | `help_repository.dart` | `help_viewmodel.dart` | `help_screen.dart` | — |
| `menu` | `menu.dart` | `menu_repository.dart` | `menu_viewmodel.dart`, `menu_detail_viewmodel.dart` | `menu_screen.dart`, `menu_detail_screen.dart` | — |
| `notification` | `notification.dart` | `notification_repository.dart` | `notification_viewmodel.dart` | `notification_screen.dart` | — |
| `onboarding` | — | — | — | `onboarding_screen.dart` | — |
| `orders` | `cart_item.dart`, `order.dart` | `order_repository.dart` | `order_viewmodel.dart`, `tracking_viewmodel.dart` | `cart_screen.dart`, `checkout_screen.dart`, `payment_screen.dart`, `order_success_screen.dart`, `orders_screen.dart`, `order_detail_screen.dart`, `tracking_screen.dart` | — |
| `profile` | `profile.dart`, `profile_menu_item.dart` | `profile_repository.dart` | `profile_viewmodel.dart` | `profile_screen.dart`, `edit_profile_screen.dart` | — |
| `search` | — | `search_repository.dart` | `search_viewmodel.dart` | `search_screen.dart` | — |
| `splash` | — | — | — | `splash_screen.dart` | — |

Sedangkan `test/` kini memiliki **26 file test** (23 file existing + 3 file baru) dengan **76 kasus uji** (`dashboard_polish_test.dart`, `profile_navigation_and_tracking_test.dart`, `auth_validation_ui_test.dart`).

---

## 4. Arsitektur MVVM & Diagram Alur Data Aplikasi

```mermaid
flowchart TD
    V["Views (Screens & Widgets)"] -->|"User Actions / Commands"| VM["ViewModels (ChangeNotifier)"]
    VM -->|"notifyListeners() / AnimatedBuilder"| V
    VM -->|"CRUD & Query Calls"| R["Repositories (In-Memory Demo Sources)"]
    R -->|"Domain Entities"| M["Models (Menu, CartItem, Order, AuthUser, Address, Profile, Notification)"]
    OS["OrderStore.instance (Shared OrderViewModel)"] <-->|"Cart, Checkout, Tab Pesanan, Badge"| V
    AVM["AddressViewModel.shared"] <-->|"Alamat Utama Header & Daftar Alamat"| V
    NVM["NotificationViewModel.shared"] <-->|"Badge Lonceng & Read State"| V
    PR["ProfileRepository.instance"] <-->|"Sinkronisasi Nama & Email Login/Edit"| VM
```

---

## 5. Evaluasi Pemisahan Tanggung Jawab Feature-Based MVVM

- **Views:** Seluruh 21 file view bertugas merender UI, mengatur state visual lokal (seperti `obscureText`, animasi, `ScrollController`), dan mendelegasikan aksi bisnis/validasi ke ViewModel. Pada tahap final, sisa hardcode menu sorotan di `DashboardScreen._buildAiAssistant` dipindahkan ke `DashboardRepository.getHighlightMenu()` -> `DashboardViewModel.highlightMenu` dan metode View diubah namanya menjadi `_buildHighlightCard`.
- **ViewModels:** Semua 10 ViewModel memperluas `ChangeNotifier` dengan tanggung jawab terpisah (`AuthViewModel` untuk validasi & alur akun simulasi; `OrderViewModel` untuk cart/checkout/tab riwayat; `TrackingViewModel` untuk progres 4 langkah pesanan; `DashboardViewModel`, `MenuViewModel`, `MenuDetailViewModel`, `SearchViewModel`, `AddressViewModel`, `NotificationViewModel`, `ProfileViewModel`, `HelpViewModel`).
- **Repositories & Shared State:** `DashboardRepository` dan `SearchRepository` sekarang menerima opsional `MenuRepository?` di konstruktor agar lebih mudah di-inject/diuji sambil tetap mempertahankan pemakaian `const MenuRepository` fallback default. `OrderStore.instance`, `AddressViewModel.shared`, `NotificationViewModel.shared`, `AuthRepository`, dan `ProfileRepository.instance` konsisten di-reset saat `logout()`.
- **Catatan Arsitektural Terbuka:** `AuthViewModel` masih diinstansiasi per halaman (`SplashScreen`, `LoginPage`, `RegisterPage`, `ForgotPasswordPage`, `ResetPasswordPage`, `ProfileScreen`) dan berbagi status sesi lewat static `AuthRepository._currentUser`; saat migrasi ke REST API + token nanti, sebaiknya diangkat menjadi `AuthSession` / provider tunggal tingkat aplikasi.

---

## 6. Pemetaan Seluruh Layar & Alur Pengguna End-to-End

Aplikasi memiliki **24 kelas layar** (pada 21 file `views/`) ditambah shell `MainNavigation` (`IndexedStack` 4 tab: `Beranda`, `Menu`, `Pesanan`, `Profil`):

1. **Onboarding & Auth Flow:**
   - `SplashScreen` -> memeriksa sesi demo; jika belum login ke `OnboardingScreen` (3 slide dengan tombol `Selanjutnya`, `Lewati`, `Mulai Sekarang`), lalu ke `LoginPage`.
   - `LoginPage` -> validasi email & kata sandi -> simulasi delay -> `MainNavigation`.
   - `RegisterPage` -> validasi Nama Pengguna, Email, Kata Sandi, Konfirmasi -> `MainNavigation`.
   - `ForgotPasswordPage` -> validasi email -> `ResetPasswordPage` (checklist 3 syarat password + konfirmasi cocok) -> `ResetSuccessPage` -> kembali ke `LoginPage`.
2. **Eksplorasi Menu & Promo:**
   - `DashboardScreen` -> header lokasi sinkron dengan `AddressViewModel.shared`, tombol Cart & Notifikasi dengan badge, Search bar ke `SearchScreen`, banner promo ke `PromoDetailScreen`, filter chip kategori (`Semua`, `Kopi`, `Non-Kopi`, `Makanan`), 3 kartu rekomendasi (`Kopi Susu`, `Matcha Latte`, `Pisang Goreng Keju`), serta kartu `Sorotan: Kopi Susu`.
   - `PromoDetailScreen` -> ringkasan isi paket + diskon + tombol `Ambil Promo` (menambah `Paket Hemat Kenyang` Rp25.000 ke keranjang).
   - `MenuScreen` -> shortcut search ke `SearchScreen`, filter kategori + info katalog lokal (`Muat Ulang`), grid/list menu menuju `MenuDetailScreen`.
   - `SearchScreen` -> query teks real-time, riwayat pencarian terbaru (hanya dari pencarian yang dijalankan), bottom sheet `Filter & Urutkan` (kategori, urutan harga/relevansi, rentang harga), tombol `Reset Filter`, dan CTA `Lihat Semua Menu` saat hasil kosong.
3. **Kustomisasi, Keranjang, Checkout & Pelacakan:**
   - `MenuDetailScreen` -> wajib pilih Level Gula & Suhu, opsional Extra Shot (+Rp5.000), pilih Dine-in (beserta nomor meja) atau Take Away, atur kuantitas, validasi inline dekat bagian yang belum dipilih, masuk ke `OrderStore`.
   - `CartScreen` -> merge item identik (menu + opsi + catatan), edit catatan item, ubah qty, hapus dengan `Urungkan`, menuju `CheckoutScreen`.
   - `CheckoutScreen` -> ubah jenis pesan/meja, catatan dapur, pilih `QRIS` / `E-Wallet Langsung` / `Bayar Kasir (Cash / Tunai)`, dialog konfirmasi `Buat Pesanan?`.
   - `PaymentCodeScreen` -> QRIS mockup + timer 15 menit, tombol `SAYA SUDAH BAYAR`, `Simpan QR`, `Batalkan Pesanan` (mengembalikan item ke keranjang), serta penanganan error inline jika gagal.
   - `OrderSuccessScreen` -> ringkasan `#WK-101`, `Lihat Status Pesanan` (`TrackingScreen`), `Lihat Riwayat Pesanan`, `Kembali ke Home`.
   - `OrdersScreen` -> tab `Dalam Proses` & `Riwayat`, menuju `OrderDetailScreen` atau `TrackingScreen` (dengan simulasi lanjut status `Sedang Diproses` -> `Siap Diantar` -> `Selesai`).
4. **Profil, Alamat, Notifikasi, Bantuan & Logout:**
   - `ProfileScreen` -> `Edit Profil` (`EditProfileScreen`), `Alamat` (`AddressScreen` dengan CRUD + `Jadikan Utama`), `Riwayat Pesanan` (sekarang langsung mengaktifkan tab `Riwayat` di `Pesanan`), `Notifikasi` (`NotificationScreen`), `Bantuan` (`HelpScreen`), dan `Keluar` (dialog konfirmasi `Konfirmasi Keluar` -> reset sesi demo -> `LoginPage`).

---

## 7. Temuan Visual QA Android Emulator (`emulator-5554`)

Seluruh alur diuji langsung pada APK debug di `emulator-5554` (`1080x2400`). Artefak visual tersimpan di `docs/audit/qa_screenshots/` (41 screenshot QA awal + 11 screenshot verifikasi pasca-perbaikan `postfix_*.png`).

**Temuan visual pra-perbaikan yang berhasil ditangkap dan diselesaikan:**
1. **Form validasi `ForgotPasswordPage`, `ResetPasswordPage`, & `RegisterPage`** (`04b`, `05b`, `07b`): Teks error merah sempat terperangkap *di dalam* kotak border oranye akibat pembungkus `Container` + `InputBorder.none`, tidak seragam dengan `LoginPage`. Sesudah perbaikan (`postfix_04b`, `postfix_05b`, `postfix_07b`), border berubah menjadi merah (`errorBorder`) dan teks error tampil rapi *di bawah* field.
2. **Asimetri kartu rekomendasi Dashboard** (`08_dashboard.png`, `ui_dash2.xml`): Penggunaan `Padding(right: 10)` di dalam setiap `Expanded` membuat kartu ke-3 lebih lebar 10px dan lebih tinggi (`1191..1723` vs `1203..1711`). Setelah diganti `SizedBox(width: 10)` antar `Expanded` dan `CrossAxisAlignment.start`, ketiga kartu pada `ui_dash_final2.xml` sejajar presisi (`[37, 1191][355, 1708]`, `[381, 1191][699, 1708]`, `[725, 1191][1043, 1708]`).
3. **Header `PromoDetailScreen` & Thumbnail Paket** (`09_promo_detail.png`): Gradien atas lemah di belakang teks putih `'Detail Promo'`, ada dua tombol tutup (`<` dan `X`), dan thumbnail `Ayam Geprek`/`Sambal Matah` memakai `Onboarding3.png`. Setelah diperbaiki (`postfix_09_promo_detail.png`), gradien lebih gelap dan terbaca jelas, hanya satu tombol kembali, serta memakai `ayam_geprek.png`.
4. **SnackBar menutup tombol `Lanjut Checkout` di `CartScreen`** (`13_cart.png`): Saat user menekan ikon keranjang sesaat setelah menambah item di `MenuDetailScreen`, SnackBar tetap mengambang menutupi CTA di `CartScreen`. Sekarang SnackBar langsung disembunyikan (`hideCurrentSnackBar()`) saat navigasi ke `CartScreen` (`postfix_13_cart.png`).
5. **Ikon AI menyesatkan di `TrackingScreen`** (`17_tracking.png`): Kartu `'Estimasi Waktu'` memakai `Icons.smart_toy` dan `Icons.auto_awesome` padahal estimasi hanya teks statis. Diganti menjadi `Icons.schedule_outlined` (`postfix_17_tracking.png`).
6. **Navigasi `Riwayat Pesanan` dari `ProfileScreen`**: Sebelumnya menghancurkan `MainNavigation` dan mendarat di tab `Dalam Proses`. Kini langsung memanggil `OrderStore.instance.viewModel.selectOrderTab(1)` dan `onNavigateTab(2)` sehingga membuka tab `Pesanan -> Riwayat` secara mulus (`postfix_18b_profile_to_riwayat.png`).
7. **Warna tombol & border dialog `AddressScreen`** (`22_address.png`, `22b_address_dialog.png`): Tombol `'Edit'` sebelumnya memakai ungu default Material; input dialog memakai radius default `4`. Kini tombol `'Edit'` dan `'Jadikan Utama'` memakai `WkmColors.orange` (`postfix_22_address.png`) dan input memakai radius `10` (`postfix_22b_address_dialog.png`).

---

## 8. Daftar Perbaikan yang Dilakukan pada Tahap Final

| File | Perubahan | Dampak |
| :--- | :--- | :--- |
| `lib/features/dashboard/repositories/dashboard_repository.dart` | Tambah konstruktor opsional `MenuRepository?` dan `getHighlightMenu()` | Mengeliminasi data menu terduplikasi di View |
| `lib/features/dashboard/viewmodels/dashboard_viewmodel.dart` | Tambah getter `highlightMenu` | ViewModel menjadi satu-satunya sumber data Dashboard |
| `lib/features/dashboard/views/dashboard_screen.dart` | Bungkus alamat header dengan `AnimatedBuilder(animation: AddressViewModel.shared)`, ganti padding kartu dengan `SizedBox(width: 10)` antar `Expanded`, rename `_buildAiAssistant` -> `_buildHighlightCard` memakai `viewModel.highlightMenu` | Header alamat update live, 3 kartu sejajar simetris, nol hardcode sorotan menu |
| `lib/features/dashboard/views/promo_detail_screen.dart` | Perkuat scrim gradien atas (`alpha: 0.68`), hapus tombol `X` duplikat, ganti thumbnail Ayam Geprek & Sambal Matah ke `assets/images/ayam_geprek.png`, panggil `hideCurrentSnackBar()` saat buka Cart | Kontras header jelas, UI tidak ganda, thumbnail sesuai |
| `lib/features/search/repositories/search_repository.dart` | Tambah konstruktor opsional `MenuRepository?` | Mendukung dependency injection bersih |
| `lib/features/menu/views/menu_detail_screen.dart` | Panggil `hideCurrentSnackBar()` pada ikon Cart & tombol `Lihat Keranjang`, bersihkan `_validationError` lewat `setState` saat valid | Tidak ada SnackBar menutupi `Lanjut Checkout` di `CartScreen` |
| `lib/features/orders/views/tracking_screen.dart` | Ganti `Icons.smart_toy` + `Icons.auto_awesome` dengan `Icons.schedule_outlined` | Menghilangkan kesan AI palsu pada kartu estimasi |
| `lib/features/profile/views/profile_screen.dart` | `case 'order_history'` memilih tab `1` (`Riwayat`) lalu memanggil `widget.onNavigateTab!(2)` jika tersedia | Navigasi riwayat cepat tanpa me-reset `MainNavigation` |
| `lib/features/auth/views/forgot_password_page.dart` | Pakai `OutlineInputBorder` (`enabledBorder`, `focusedBorder`, `errorBorder`) konsisten dengan `LoginPage` + `TextInputAction.done` di field terakhir `ResetPasswordPage` | Error validasi tampil rapi di luar border merah |
| `lib/features/auth/views/register_page.dart` | Pakai `OutlineInputBorder` konsisten + `TextInputAction.next` / `done` | Validasi 4 field konsisten & tidak terpotong border oranye |
| `lib/features/address/views/address_screen.dart` | Terapkan `foregroundColor: WkmColors.orange` pada `Edit`/`Jadikan Utama` + `borderRadius: 10` pada `_buildTextField` | Konsistensi warna & radius WKM |

---

## 9. Validasi Input, Edge Case & State Consistency

- **Auth (`AuthViewModel`, `LoginPage`, `RegisterPage`, `ForgotPasswordPage`, `ResetPasswordPage`):** Regex email (`^[^@\s]+@[^@\s]+\.[^@\s]+$`), username non-kosong, kata sandi minimal 6 karakter (login/register) atau 8 karakter huruf+angka (reset), serta kesamaan konfirmasi password. Seluruh field sudah mendukung submit keyboard dan error inline konsisten.
- **Kustomisasi & Keranjang (`MenuDetailScreen`, `CartScreen`, `OrderRepository`):** Item wajib memilih Level Gula & Suhu; penolakan disertai pesan inline dekat pilihan yang kosong; item dengan menu + opsi + catatan identik digabung kuantitasnya; hapus item menyediakan aksi `Urungkan`; batal QRIS mengembalikan item ke keranjang; checkout ganda ditolak jika keranjang kosong.
- **Tracking & Status (`TrackingViewModel`, `OrdersScreen`):** Tab `Dalam Proses` mencakup seluruh status non-`Selesai` (termasuk `Siap Diantar`), sehingga tidak pernah kehilangan pesanan di tengah alur. Pesanan contoh statis ditandai `isMockHistory = true` dan dibedakan dari pesanan live sesi aktif.
- **Logout Reset (`ProfileScreen`, `AuthViewModel.logout()`):** Mengosongkan sesi auth, mereset `OrderStore`, `ProfileRepository`, `AddressViewModel`, dan `NotificationViewModel`, sehingga user berikutnya memulai sesi bersih.

---

## 10. Evaluasi Kepatuhan Desain Sistem WKM

Design system pada `lib/theme/wkm_style.dart` diterapkan merata pada seluruh layar:
- **Palet Utama:** `WkmColors.orange` (`#F79F1A`), `WkmColors.background` (`#FAF9F9`), `WkmColors.dark` (`#1A1C1C`), `WkmColors.muted`, `WkmColors.border`.
- **Palet Semantik:** `success` / `successSoft`, `danger` / `dangerSoft`, `warningSoft` / `warningBorder`, `qrisRed`, `progress`.
- **Tipografi:** `Poppins` untuk judul/heading dan `Inter` untuk teks isi, label form, dan metadata harga.
- **Komponen Bersama:** `wkmCardDecoration`, `wkmPrimaryButton`, `wkmOutlineButton`, `wkmBackButton`, `WkmCartIcon`, `WkmBottomNav`, `WkmShimmer` & skeleton terpakai konsisten.

---

## 11. Audit Kejujuran Integrasi Sistem (Web, Backend, Database, AI)

Pemeriksaan read-only pada repositori induk `WKM` membuktikan kondisi faktual berikut:

1. **Mobile Frontend (`mobile-frontend/`):**
   - `pubspec.yaml` hanya memuat `flutter`, `cupertino_icons: ^1.0.8`, `google_fonts: ^9.0.0`, `flutter_test`, dan `flutter_lints: ^6.0.0`.
   - **Belum ada** library HTTP client (`http`/`dio`) ataupun local storage (`shared_preferences`, `flutter_secure_storage`, `sqflite`).
   - Seluruh data menu, profil, alamat, notifikasi, autentikasi, pembayaran QRIS, dan tracking adalah **simulasi lokal in-memory** (data kembali ke kondisi awal bila aplikasi dimatikan/restart).
2. **Backend Express (`backend/` & `backend-build/`):**
   - `backend/src/server.ts` memiliki prototype endpoint `/api/auth/register`, `/api/auth/login`, `/api/auth/me` (tabel `users`), `/api/owner/test`, `/api/health/db`.
   - `backend-build/` adalah implementasi Express + PostgreSQL (`pg`) yang terhubung ke database `wongkito_db` (`staff_accounts`, `staff_sessions`, `menu_items`, `stock_items`, `orders`, `store_settings`, `attendance`), namun endpoint auth & CRUD yang aktif (`OWN-xxx`/`KSR-xxx` melalui `staff_accounts`) ditujukan untuk **Web Dashboard Owner & Kasir**. Belum tersedia API publik/pelanggan (`/api/customer/auth`, daftar menu publik dengan kustomisasi mobile, maupun pembuatan order pelanggan dengan alamat/pembayaran digital).
3. **Database PostgreSQL (`database-audit/columns_202611260847.csv`):**
   - Database `wongkito_db` nyata ada untuk ekosistem web (`menu_items`, `orders`, `stock_items`, `staff_accounts`, `staff_sessions`, `store_settings`, `attendance`), namun **belum terhubung ke aplikasi mobile** dan belum memiliki tabel akun pelanggan mobile (`customer_accounts` / `customer_addresses`) atau field kustomisasi kopi mobile secara terstruktur.
4. **Klaim AI (`backend-build/src/controllers/ai-analysis.controller.ts` & `sales-analytics.service.ts`):**
   - Endpoint `/api/dashboard/ai-analysis` di backend hanya menjalankan **analitik agregasi penjualan & stok deterministik berbasis query SQL** khusus role Owner (tanpa integrasi LLM/model AI eksternal).
   - Pada aplikasi mobile sendiri **tidak ada fitur AI maupun integrasi model AI** (tanda AI fiktif sebelumnya di Dashboard dan Tracking telah dibersihkan agar UI jujur).

---

## 12. Audit Kepatuhan UAS Pemrograman Mobile & Modul Praktikum

| Aspek Penilaian UAS / Praktikum | Status Kepatuhan | Bukti Aktual & Catatan Evaluasi |
| :--- | :--- | :--- |
| Desain UI/UX Konsisten & Responsif (20+ Layar) | **Terpenuhi** | 24 kelas layar pada 21 file views + `MainNavigation` (4 tab), terverifikasi visual di `emulator-5554` (`1080x2400`) tanpa overflow |
| Navigasi Multi-Halaman & Shell Tab State | **Terpenuhi** | `IndexedStack` 4 tab (`main.dart`), deep navigasi ke detail/checkout/tracking/alamat/notifikasi/profil bekerja konsisten |
| Validasi Form & Penanganan Input Pengguna | **Terpenuhi** | Validasi email, password, konfirmasi, username, alamat (nama/telepon/alamat/label), nomor meja, opsi wajib menu detail |
| Arsitektur Bersih Feature-Based MVVM | **Terpenuhi** | Pemisahan `models/`, `repositories/`, `viewmodels/` (`ChangeNotifier`), `views/` di seluruh 11 fitur |
| Pengujian Otomatis (`analyze`, unit, widget test) | **Terpenuhi** | `flutter analyze` 0 issue; `flutter test` **76/76 lulus** across 26 file test |
| Integrasi Backend API (HTTP Request / Auth Nyata) | **Belum terpenuhi** | Tidak ada `http`/`dio` atau service API di `mobile-frontend`; seluruh data auth/menu/order masih simulasi lokal |
| Integrasi Database PostgreSQL (`wongkito_db`) | **Belum terpenuhi** | `mobile-frontend` tidak berkomunikasi dengan `backend-build`; skema `wongkito_db` saat ini berorientasi Web Owner/Kasir |
| Persistensi Data Lokal Lintas Restart Aplikasi | **Belum terpenuhi** | Tidak ada `shared_preferences`/`sqflite`/`flutter_secure_storage`; state tersimpan di RAM dan reset saat app dihentikan |
| Implementasi AI / Smart Feature Nyata | **Belum terpenuhi** | Tidak ada model/endpoint AI pada mobile; analitik `/api/dashboard/ai-analysis` di backend web adalah SQL agregasi deterministik |
| Performa Runtime pada Perangkat / Emulator Fisik Nyata | **Terpenuhi sebagian** | Terverifikasi mulus di Android Emulator (`emulator-5554`), **Belum dapat diverifikasi** di perangkat fisik riil atau jaringan produksi |

---

## 13. Rangkuman Pengujian & Verifikasi Pasca-Perbaikan

- **`flutter analyze` (pada `mobile-frontend/`):** `No issues found! (ran in 8.4s)`
- **`flutter test` (dengan `NO_PROXY=127.0.0.1,localhost` pada `mobile-frontend/`):** `00:28 +76: All tests passed!` (seluruh 76 test pada 26 file test lulus tanpa ada test yang di-skip, diubah untuk diloloskan, atau dihapus).
- **Build & Visual QA Pasca-Perbaikan (`emulator-5554`):**
  - `flutter build apk --debug` -> `√ Built build\app\outputs\flutter-apk\app-debug.apk`
  - `adb install -r` -> `Success`
  - Verifikasi langsung via screenshot pasca-perbaikan (`postfix_04b`, `postfix_05b`, `postfix_07b`, `postfix_08`, `postfix_09`, `10c_search_applied`, `postfix_13_cart`, `postfix_17_tracking`, `postfix_18b_profile_to_riwayat`, `postfix_22_address`, `postfix_22b_address_dialog`) mengonfirmasi seluruh perbaikan tampil bersih sesuai desain WKM.

---

## 14. Analisis Keamanan & Kesiapan Produksi

Untuk masuk ke tahap integrasi produksi/UAS penuh, aspek berikut wajib ditangani terlebih dahulu:
1. **Autentikasi & Sesi Pelanggan:** Simulasi login/reset password saat ini menerima sembarang kredensial valid tanpa verifikasi server, tanpa hashing/token JWT/cookie aman, dan tanpa pembatasan sesi.
2. **Validasi Harga & Order di Server:** Total harga, ongkos/diskon promo (`Paket Hemat Kenyang`), serta status pembayaran QRIS (`markOrderPaid` simulasi client) wajib dihitung dan diverifikasi oleh server Express sebelum status berubah menjadi `Lunas` / `Sedang Diproses`.
3. **Penyimpanan Token Aman:** Saat token otentikasi ditambahkan, wajib menggunakan `flutter_secure_storage` (bukan memori plain).
4. **Environment Configuration:** Base URL backend perlu dikelola via `--dart-define` / config environment yang bersih untuk dev/staging/prod.

---

## 15. Rekomendasi Prioritas Pengembangan Lanjutan

1. **Prioritas 1 — Kontrak Backend Customer (`backend-build` + PostgreSQL):** Tambah tabel/endpoint pelanggan (`POST /api/customer/register`, `POST /api/customer/login`, `GET /api/public/menus`, `POST /api/customer/orders`, `GET /api/customer/orders`) tanpa merusak endpoint Web Staff (`OWN-xxx`/`KSR-xxx`).
2. **Prioritas 2 — Layer API Client & Persistensi di `mobile-frontend`:** Tambahkan `dio`/`http` + `flutter_secure_storage` + `shared_preferences`, refactor `AuthRepository`, `MenuRepository`, `OrderRepository`, `AddressRepository`, dan `ProfileRepository` agar memanggil API nyata dengan fallback error state yang jujur.
3. **Prioritas 3 — Penyempurnaan UX Pembayaran & Sync:** Sinkronisasi status pesanan berkala (polling/SSE/WebSocket) dari dapur kasir web ke `TrackingScreen` mobile, serta konfirmasi pembayaran QRIS nyata via webhook/payment gateway.

---

## 16. Jawaban Ringkas atas 15 Pertanyaan Evaluasi

1. **Apakah UI/UX aplikasi sudah matang dan konsisten?** Ya, pada cakupan tampilan lokal dan sistem desain WKM, 24 kelas layar sudah konsisten warna, tipografi, skeleton, validasi border merah di luar input, serta bebas overflow pada `emulator-5554`.
2. **Apakah seluruh layar dan alur end-to-end berfungsi?** Seluruh alur lokal (`Splash -> Onboarding -> Login/Register/Forgot Password -> Dashboard/Menu/Search/Promo -> MenuDetail -> Cart -> Checkout -> QRIS/Bayar -> OrderSuccess -> Tracking -> Orders -> Profile/Edit/Address/Notification/Help -> Logout`) berjalan utuh.
3. **Apakah struktur Feature-Based MVVM sudah rapi?** Sudah rapi pada 11 fitur terpisah dengan pembagian tegas `models/`, `repositories/`, `viewmodels/`, dan `views/`.
4. **Perbaikan apa saja yang benar-benar dilakukan pada tahap ini?** Sebanyak 11 file `lib/` diperbarui terarah (sinkronisasi lokasi live header Dashboard, alignment simetris 3 kartu Dashboard, pindah sorotan menu dari View ke Repository/ViewModel, penguatan kontras + perbaikan gambar & hapus tombol ganda PromoDetail, dismiss SnackBar saat buka Cart, ganti ikon AI palsu di Tracking, perbaiki navigasi `Profile -> Riwayat`, seragamkan `OutlineInputBorder` auth & gaya tombol/border `AddressScreen`) + 3 file widget test baru.
5. **Apakah ada aturan bisnis, harga, promo, atau fitur lama yang diubah/dihapus?** Tidak ada. Harga, varian, promo `Paket Hemat Kenyang` Rp25.000, fitur lama, dan ke-69 test lama tetap utuh.
6. **Apakah `flutter analyze` bersih?** Ya, `No issues found!`.
7. **Berapa hasil akhir `flutter test`?** **76 dari 76 test lulus** across 26 file test.
8. **Apakah Visual QA dilakukan di Android Emulator?** Ya, dilakukan langsung sebelum dan sesudah perbaikan pada `emulator-5554` (`1080x2400`) dengan bukti screenshot di `docs/audit/qa_screenshots/`.
9. **Apakah aplikasi mobile sudah terintegrasi ke Backend Express?** **Belum.** `pubspec.yaml` belum memiliki HTTP client dan seluruh repository mobile masih membaca/menyimpan data demo in-memory.
10. **Apakah aplikasi mobile sudah terintegrasi ke PostgreSQL (`wongkito_db`)?** **Belum.** Database `wongkito_db` saat ini terhubung ke `backend-build` untuk kebutuhan Web Dashboard Owner/Kasir, belum untuk mobile user.
11. **Apakah sudah ada persistensi data saat aplikasi ditutup/restart?** **Belum.** Belum ada storage lokal (`shared_preferences`/`sqflite`/`flutter_secure_storage`) maupun database backend untuk mobile.
12. **Apakah sudah ada implementasi AI nyata di mobile atau backend?** **Belum.** Mobile tidak memiliki fitur AI (ikon AI yang tersisa di Tracking telah dihapus), sedangkan `/api/dashboard/ai-analysis` di backend web adalah agregasi SQL deterministik untuk Owner.
13. **Bagaimana tingkat kepatuhan terhadap UAS Pemrograman Mobile?** Bagian **UI/UX, navigasi, validasi, MVVM, dan testing lokal sudah Terpenuhi**; bagian **API Backend, PostgreSQL, Persistensi Data, dan AI masih Belum terpenuhi**.
14. **Apakah ada dependency baru atau file di luar `mobile-frontend` yang diubah?** Tidak ada. Zero dependency baru ditambahkan dan tidak ada file backend/database/web yang dimodifikasi.
15. **Apa langkah paling krusial berikutnya?** Membangun endpoint pelanggan pada `backend-build` (PostgreSQL `wongkito_db`), memasang HTTP client + secure storage pada repository `mobile-frontend`, lalu mengganti simulasi lokal secara bertahap dengan tetap mempertahankan kontrak test yang ada.
