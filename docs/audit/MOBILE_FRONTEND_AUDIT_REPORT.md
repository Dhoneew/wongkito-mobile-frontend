# Audit & Perbaikan Mobile Frontend WKM

**Aplikasi:** Warkop Wong Kito (WKM) — Flutter mobile frontend
**Tanggal audit:** 8 Desember 2026
**Branch:** `refactor/feature-based-mvvm-views`
**Commit awal:** `9d956f2` (`refactor: organize screens into feature-based MVVM structure`)
**Lingkup:** UI/UX, navigasi, alur pemesanan, business logic, state management, struktur Feature-Based MVVM, dan pengujian
**Batas kerja:** tanpa perubahan backend, tanpa commit/push/merge, tanpa menghapus fitur, tanpa mengubah/menghapus test untuk "meloloskan" build, tanpa dependency baru

---

## A. Executive Summary

Audit menyeluruh dilakukan pada 22 layar aplikasi (ditambah shell `MainNavigation` dengan empat tab), seluruh ViewModel/Repository/Model fitur, serta 19 file test awal. Baseline sebelum perubahan adalah `flutter analyze` bersih dan **56 test lulus**.

Ditemukan **19 isu**: 4 isu prioritas tinggi pada alur utama (pencarian tidak bisa diakses dari tab Menu, filter kategori Dashboard tidak memakai katalog penuh, keranjang menyimpan baris duplikat, dan logout mewariskan state sesi sebelumnya), 4 isu kejujuran data/demo (statistik AI fiktif, riwayat pencarian palsu, copy error "koneksi" pada katalog lokal, data pesanan contoh tidak konsisten), serta sejumlah isu pendukung.

Perbaikan dilakukan bertahap dan terukur. **Tidak ada halaman baru** yang ditambahkan karena seluruh alur utama sudah memiliki layar; masalahnya adalah entry point, state, dan konsistensi data. Sebanyak **13 file `lib` diubah**, **5 file test baru ditambahkan** (13 test baru), dan **0 halaman/file `lib` dihapus atau dipindah**. Hasil akhir: `flutter analyze` → *No issues found!*, `flutter test` → **69 test lulus** (56 baseline + 13 baru).

Verifikasi visual pada emulator/perangkat **tidak dilakukan** dalam audit ini; validasi terbatas pada static analysis, unit test, dan widget test. Detail batasan ada di bagian M dan N.

---

## B. Metodologi

1. Verifikasi branch dan kondisi repository (`git status` bersih pada `9d956f2`).
2. Inventarisasi seluruh file `lib` (56 file) dan `test` (19 file) via glob.
3. Membaca seluruh 19 file test untuk memahami kontrak perilaku yang sudah dikunci.
4. Menelusuri setiap layar, ViewModel, Repository, dan Model per fitur.
5. Memetakan seluruh edge navigasi dan alur: splash → onboarding/auth → dashboard → menu → detail → cart → checkout → pembayaran → sukses → pesanan → tracking.
6. Menyusun daftar isu dengan tingkat keparahan (Critical/High/Medium/Low) dan memilih perbaikan yang (a) nyata, (b) tidak mengarang aturan bisnis, (c) tidak merusak test/kontrak yang ada.
7. Implementasi bertahap A–F dengan checkpoint `flutter analyze` + `flutter test`.
8. Menulis laporan ini dari kondisi kode final, bukan dari asumsi.

Baseline diukur ulang setelah checkpoint: analyze bersih, 56 test lulus. Final: analyze bersih, 69 test lulus.

---

## C. Arsitektur Aplikasi (Feature-Based MVVM)

```
lib/
├── main.dart                    # MyApp + MainNavigation (IndexedStack 4 tab)
├── theme/wkm_style.dart         # Design system & helper (warna, rupiah, status)
├── widgets/                     # BottomNav, CartIcon, Skeleton
├── data/order_store.dart        # Singleton ChangeNotifier untuk cart & orders
└── features/
    ├── <fitur>/models/          # Model data
    ├── <fitur>/repositories/    # Sumber data (lokal/demo)
    ├── <fitur>/viewmodels/      # State + logika presentasi
    └── <fitur>/views/           # Widget/Screen
```

Fitur yang ada: address, auth, dashboard, help, menu, notification, onboarding, orders, profile, search, splash.

**Temuan arsitektural:**

- Pola Feature-Based MVVM sudah konsisten: Views tidak mengakses data mentah selain lewat ViewModel/Repository, kecuali beberapa screen yang memang membentuk ViewModel sendiri di `initState`.
- `OrderStore` adalah satu-satunya singleton domain order; menjadi sumber kebenaran cart/orders lintas tab dan badge keranjang.
- `NotificationViewModel`, `AddressViewModel`, dan `ProfileRepository` memakai singleton/shared state — konsisten untuk demo in-memory.
- Satu pelanggaran MVVM ditemukan di Dashboard: pemilihan kategori disimpan sebagai field `String selectedCategory` di `_DashboardScreenState`, sehingga filter kategori adalah state UI, bukan state ViewModel. Ini sudah diperbaiki (lihat G).

---

## D. Inventaris Halaman (22 Layar + 1 Shell)

| # | Layar | Fitur | Peran dalam alur | Status audit |
|---|-------|-------|------------------|--------------|
| 1 | `SplashScreen` | splash | Cek sesi demo, arahkan ke Onboarding/Main | OK (timer simulasi) |
| 2 | `OnboardingPage` | onboarding | Pengenalan aplikasi → Login | OK |
| 3 | `LoginPage` | auth | Login simulasi | **Diperbaiki** (badge mode demo) |
| 4 | `RegisterPage` | auth | Registrasi simulasi | OK |
| 5 | `ForgotPasswordPage` | auth | Reset password simulasi | OK (berlabel simulasi) |
| 6 | `DashboardScreen` | dashboard | Home: promo, kategori, rekomendasi, sorotan menu | **Diperbaiki** |
| 7 | `PromoDetailScreen` | dashboard | Detail promo + tambah ke keranjang | OK |
| 8 | `MenuScreen` | menu | Katalog + kategori | **Diperbaiki** (entry pencarian, copy error) |
| 9 | `MenuDetailScreen` | menu | Kustomisasi, jumlah, meja, tambah ke cart | OK |
| 10 | `SearchScreen` | search | Pencarian + filter/sort | **Diperbaiki** |
| 11 | `CartScreen` | orders | Ubah qty/hapus, total, lanjut checkout | OK (mendapat manfaat merge) |
| 12 | `CheckoutScreen` | orders | Tipe pesanan, meja, metode bayar, catatan | OK |
| 13 | `PaymentCodeScreen` | orders | Simulasi QRIS + timer kedaluwarsa | OK (berlabel simulasi) |
| 14 | `OrderSuccessScreen` | orders | Ringkasan sukses + CTA | OK |
| 15 | `OrdersScreen` | orders | Tab Dalam Proses / Selesai | OK |
| 16 | `OrderDetailScreen` | orders | Rincian pesanan | OK |
| 17 | `TrackingScreen` | orders | Status + simulasi progres | OK (demo 8 detik) |
| 18 | `ProfileScreen` | profile | Menu akun + logout | **Diperbaiki** (reset sesi) |
| 19 | `EditProfileScreen` | profile | Ubah data profil | OK |
| 20 | `AddressScreen` | address | CRUD alamat (in-memory) | OK |
| 21 | `NotificationScreen` | notification | Daftar notifikasi contoh | **Diperbaiki** (label demo) |
| 22 | `HelpScreen` | help | FAQ + pencarian bantuan | OK |
| — | `MainNavigation` | shell | IndexedStack 4 tab + handler tab | OK |

Tidak ada layar yang menuju halaman kosong atau tombol tanpa aksi (`onPressed: () {}` / TODO) berdasarkan pencarian statis.

---

## E. Peta Navigasi

```mermaid
flowchart TD
    Splash[Splash] -->|belum ada sesi| Onboarding[Onboarding]
    Splash -->|sudah ada sesi| Main[MainNavigation]
    Onboarding --> Login[Login]
    Login -->|login simulasi| Main
    Login --> Register[Register]
    Login --> Forgot[Forgot Password]
    Register -->|registrasi simulasi| Main
    Forgot -->|password diubah| Login

    Main --> Dashboard[Dashboard]
    Main --> Menu[Menu]
    Main --> Orders[Orders]
    Main --> Profile[Profile]

    Dashboard --> Promo[Promo Detail]
    Dashboard --> Search[Search]
    Dashboard --> MenuDetailA[Menu Detail]
    Dashboard --> Cart[Cart]
    Dashboard --> Notif[Notification]
    Dashboard -->|kategori kosong| ResetKategori[Kembali ke Semua]

    Menu -->|Cari menu...| Search
    Menu --> MenuDetailB[Menu Detail]
    Menu --> Cart

    Search --> MenuDetailC[Menu Detail]
    MenuDetailB --> Cart

    Cart --> Checkout[Checkout]
    Checkout -->|QRIS| Payment[Payment Code]
    Checkout -->|Cash| Success[Order Success]
    Payment -->|Saya Sudah Bayar| Success
    Payment -->|Batal / kedaluwarsa| Cart
    Success --> Tracking[Tracking]
    Success --> Orders
    Success --> Dashboard

    Orders --> Tracking
    Orders --> Detail[Order Detail]
    Orders -->|kosong| Menu
    Detail --> Tracking
    Tracking --> Orders

    Profile --> EditProfile[Edit Profile]
    Profile --> Address[Address]
    Profile --> Notif
    Profile --> Help[Help]
    Profile -->|logout| Login
    Notif -->|target orders| Orders
    Notif -->|target menu| Menu
    Profile -->|riwayat| Orders
```

**Edge navigasi yang berubah:** `Menu → Search` (baru), `Dashboard kategori kosong → Semua` (baru), `Logout` kini mereset state order sebelum ke `Login`.

---

## F. Temuan Isu (Severity-Ranked)

### F.1 Isu yang diperbaiki

| ID | Severity | Area | Temuan | Perbaikan |
|----|----------|------|--------|-----------|
| F-01 | **High** | Navigasi | Tab Menu tidak punya entry pencarian. Hanya Dashboard yang punya search bar; pengguna di tab Menu harus kembali ke Dashboard untuk mencari. | Entry "Cari menu..." ditambahkan di header Menu dan membuka `SearchScreen`. |
| F-02 | **High** | Logic/UI | Filter kategori Dashboard hanya memfilter 3 menu rekomendasi. `Makanan`/`Non-Kopi` menampilkan 1 kartu, kategori tanpa hasil menyembunyikan seluruh seksi tanpa CTA. | Repository mengembalikan katalog penuh; ViewModel memfilter seluruh katalog (cap 3) dan menyediakan empty state ber-CTA. |
| F-03 | **High** | Cart logic | `addItem` selalu menambah baris baru. Menu + kustomisasi identik bisa menjadi beberapa baris duplikat. | Merge berdasarkan konfigurasi identik (`hasSameConfiguration`), termasuk saat `cancelOrder` mengembalikan item. |
| F-04 | **High** | Auth/State | Logout hanya mereset profil, alamat, dan notifikasi. Keranjang, pesanan sesi, dan preferensi (tipe order/meja/metode bayar) tetap terbawa ke akun berikutnya. | `OrderStore.reset()` dipanggil saat logout; mereset cart, live orders, counter, dan preferensi. |
| F-05 | **Medium** | Data honesty | Kartu "AI" menampilkan klaim fiktif "8 dari 10 orang memesan Kopi Susu minggu ini". | Diganti menjadi sorotan menu faktual dari katalog tanpa statistik karangan. |
| F-06 | **Medium** | Search | Halaman pencarian dibuka dengan query hardcoded `'Kopi'` dan 5 "pencarian terakhir" contoh yang tidak pernah dicari pengguna. | Query awal kosong; riwayat hanya diisi pencarian yang benar-benar dijalankan; seksi disembunyikan bila kosong. |
| F-07 | **Medium** | Copy | Error state Menu menyebut "koneksi sedang bermasalah" dan tips internet, padahal katalog 100% lokal. | Copy diganti: katalog lokal gagal tampil, muat ulang tidak butuh internet. |
| F-08 | **Medium** | Data consistency | Pesanan contoh `WK-003` bertotal Rp30.000 sementara rincian berjumlah Rp35.000; harga Pisang Goreng Keju Rp10.000 padahal katalog Rp15.000. | Total diperbaiki ke Rp35.000 dan harga item ke Rp15.000; test penjaga konsistensi ditambahkan. |
| F-09 | **Low** | Data honesty | Notifikasi contoh tampil seolah notifikasi nyata tanpa keterangan. | Banner "Daftar contoh notifikasi untuk demo aplikasi." ditambahkan. |
| F-10 | **Low** | Data honesty | Login form tidak menandai bahwa autentikasi disimulasikan (baru tombol Google yang jujur). | Badge "Mode demo · login disimulasikan" ditambahkan. |

### F.2 Isu yang ditemukan tetapi belum diperbaiki (dengan alasan)

| ID | Severity | Temuan | Alasan belum diperbaiki |
|----|----------|--------|--------------------------|
| O-01 | Medium | Gambar menu tidak sesuai: `Pisang Goreng Keju` memakai `ayam_geprek.png`, `Es Jeruk` memakai `kopi_susu.png`, `Milkshake Cokelat` memakai `matcha_latte.png`, `Kopi Hitam` memakai `kopi_susu.png`. | Tidak ada aset yang benar di repo; membuat/mengunduh aset baru di luar lingkup dan berisiko mengarang konten. |
| O-02 | Medium | Pembatalan hanya tersedia di layar pembayaran QRIS. Setelah pengguna keluar dari layar itu, tidak ada aksi batal dari daftar/detail pesanan. `cancelOrder` juga menghapus pesanan, bukan menyimpan status `Dibatalkan`. | Perlu keputusan produk (refund, retensi riwayat, siapa boleh membatalkan). Tidak boleh mengarang aturan bisnis. |
| O-03 | Low | Status `'Dibatalkan'` tidak pernah dihasilkan alur normal; bila data eksternal memakainya, pesanan akan muncul di tab "Dalam Proses". | Bergantung pada keputusan model pembatalan (O-02). |
| O-04 | Medium | Semua state (auth, cart, orders, alamat, notifikasi) in-memory; hilang saat aplikasi ditutup. Tidak ada backend. | Backend di luar lingkup; menambah persistensi lokal adalah fitur baru yang butuh keputusan produk. |
| O-05 | Low | QRIS dan Cash sepenuhnya simulasi; tidak ada integrasi pembayaran nyata. | Memang batasan demo; sudah dilabeli jelas di UI. |
| O-06 | Low | Baris 3 kartu rekomendasi Dashboard bisa sempit pada layar ~320dp; belum diverifikasi visual. | Butuh QA visual/perangkat; tidak ada bukti overflow dari test. |
| O-07 | Low | Saat query kosong, heading "Hasil Pencarian" menampilkan seluruh 7 menu. | Kosmetik; dipertahankan agar kontrak test `search_state_polish_test` tetap valid tanpa mengubah test. |
| O-08 | Low | Audit aksesibilitas (contrast ratio, screen reader, target sentuh) belum menyeluruh; semantics baru ada di beberapa titik (mis. entry pencarian Menu). | Butuh audit khusus dan pengujian perangkat. |
| O-09 | Low | Progres tracking live memakai timer 8 detik lalu berhenti di `Selesai`; status tidak dipersistensi. | Bagian dari simulasi demo (O-04). |

**Total: 19 isu — 10 diperbaiki, 9 didokumentasikan.**

---

## G. Perbaikan per Tahap (A–F)

### Tahap A — Navigasi, CTA, dan alur utama

- **Menu → Search**: header `MenuScreen` sekarang memuat kolom pencarian (dengan `Semantics(label: 'Cari menu')`) yang membuka `SearchScreen`. Sebelumnya pencarian hanya dapat diakses dari Dashboard.
- **Dashboard kategori**: chip kategori tidak lagi berhenti di seksi kosong. Bila hasil filter kosong, muncul kartu penjelasan + tombol "Lihat Semua Kategori" yang mengembalikan filter ke `Semua`.
- **Dashboard "Lihat Semua"**: tetap memakai `onOpenMenu`/`onNavigateTab`/push `MenuScreen` sebagai fallback, sehingga tidak ada CTA mati baik saat dipakai sebagai tab maupun sebagai halaman mandiri.
- Tidak ada perubahan pada pola `pushAndRemoveUntil` ke `MainNavigation` karena test navigasi yang ada bergantung pada tipe route tersebut.

### Tahap B — Cart, checkout, payment, tracking

- **Merge cart**: `CartItem.hasSameConfiguration()` membandingkan nama menu, gambar, harga, level gula, extra shot, suhu, dan catatan. `OrderRepository.addItem()` menggabungkan kuantitas bila identik; jika tidak, tetap baris terpisah.
- **Pemulihan cart saat batal/kedaluwarsa**: `cancelOrder` sekarang memakai `addItem`, sehingga item yang dikembalikan ikut digabung dan tidak menciptakan duplikat.
- **Reset sesi**: `OrderRepository.reset()` + `OrderViewModel.reset()` + `OrderStore.reset()`; dipanggil dari logout. Reset mengosongkan cart, live orders, counter (`100`), tipe order (`Dine-in`), meja (`Meja 05`), metode bayar (`QRIS`), dan catatan dapur. Riwayat contoh tetap dipertahankan sebagai data demo.
- **Konsistensi data contoh**: `WK-003` diperbaiki (`price: 30000 → 35000`, Pisang `10000 → 15000`, subtotal `10000 → 15000`). Total `WK-001` dan `WK-011` sudah konsisten dan tidak diubah.
- Checkout, validasi meja Dine-in, QRIS "Menunggu Pembayaran" → `markOrderPaid`, timer kedaluwarsa, dan penolakan checkout ganda **tidak diubah** karena sudah benar dan dikunci test.

### Tahap C — Auth dan profil

- Logout kini memanggil `OrderStore.instance.reset()` setelah reset profil/alamat/notifikasi, sebelum navigasi ke `LoginPage`.
- Login form menampilkan badge "Mode demo · login disimulasikan" agar tidak menyesatkan. Perilaku `AuthRepository` (delay + menerima kredensial valid) tidak diubah.
- Registrasi, lupa password, edit profil, dan alamat tidak diubah karena sudah berfungsi dan berlabel simulasi.

### Tahap D — Halaman pendukung

- **Menu error state**: copy diganti dari klaim koneksi/internet menjadi kegagalan katalog lokal; tips memuat ulang tanpa internet.
- **Search**: menghapus query awal `'Kopi'` dan riwayat contoh; `SearchViewModel.search()` mencatat riwayat (trim, tanpa duplikat, tanpa query kosong) saat pencarian benar-benar dijalankan.
- **Notifikasi**: banner keterangan data contoh ditambahkan di atas daftar.
- **Info Menu**: sheet informasi sudah jujur menyebut katalog lokal; tidak diubah.

### Tahap E — UI/UX, feedback, responsif

- Empty state kategori Dashboard diberi ikon, teks, dan CTA; sebelumnya seksi hilang diam-diam.
- Kolom pencarian Menu mengikuti gaya visual yang ada (putih, border `WkmColors.border`, aksen orange) tanpa dependency baru.
- Tidak ada perubahan design system: orange `#F79F1A`, background `#FAF9F9`, dark `#1A1C1C`, Poppins/Inter, serta warna status lembut tetap dipakai.
- Tidak ada klaim verifikasi visual; lihat M.

### Tahap F — Halaman baru

**Tidak ada halaman baru.** Seluruh kebutuhan alur sudah tercakup oleh 22 layar yang ada. Menambah halaman hanya akan menambah permukaan tanpa menyelesaikan masalah entry point/state yang sebenarnya.

---

## H. Detail Logic yang Berubah

| File | Perubahan | Dampak |
|------|-----------|--------|
| `lib/features/orders/models/cart_item.dart` | Tambah `hasSameConfiguration(CartItem other)` | Menjadi kontrak tunggal untuk merge cart. |
| `lib/features/orders/repositories/order_repository.dart` | `addItem` merge; `cancelOrder` memakai `addItem`; tambah `reset()`; koreksi data `WK-003` | Cart bebas duplikat, pemulihan batal konsisten, logout bersih. |
| `lib/features/orders/viewmodels/order_viewmodel.dart` | Tambah `reset()` (delegasi + reset tab) | State pesanan bersih saat logout. |
| `lib/data/order_store.dart` | Tambah `reset()` passthrough | Satu pintu reset untuk seluruh aplikasi. |
| `lib/features/profile/views/profile_screen.dart` | Panggil `OrderStore.instance.reset()` saat logout | Tidak ada state lintas akun. |
| `lib/features/dashboard/repositories/dashboard_repository.dart` | `getMenus()` mengembalikan katalog penuh (bukan potongan 3) | Filter kategori memakai data sebenarnya. |
| `lib/features/dashboard/viewmodels/dashboard_viewmodel.dart` | `selectedCategory` pindah ke ViewModel; filter katalog penuh; cap 3 rekomendasi; `hasRecommendations` | Tidak ada business state di widget; filter dapat diuji. |
| `lib/features/dashboard/views/dashboard_screen.dart` | Hapus state kategori lokal; empty state ber-CTA; ganti kartu statistik fiktif | Perilaku konsisten + data jujur. |
| `lib/features/menu/views/menu_screen.dart` | Entry pencarian; copy error lokal | Pencarian mudah diakses; copy akurat. |
| `lib/features/search/viewmodels/search_viewmodel.dart` | Query awal kosong; riwayat nyata | Tidak ada data pencarian palsu. |
| `lib/features/search/views/search_screen.dart` | Controller kosong; seksi riwayat kondisional | UI sesuai state sebenarnya. |
| `lib/features/auth/views/login_page.dart` | Badge mode demo | Ekspektasi pengguna jujur. |
| `lib/features/notification/views/notification_screen.dart` | Banner data contoh | Tidak menyesatkan. |

**Tidak berubah:** rumus harga, extra shot Rp5.000, simulasi QRIS/cash, aturan validasi checkout, status flow tracking, struktur route utama, dan design system.

---

## I. Alur Bisnis & Kejujuran Data

- **Harga & promo** tidak diubah. Satu-satunya koreksi data adalah `WK-003` agar konsisten dengan katalog dan rincian item; tidak ada harga/aturan baru yang dikarang.
- **Pembayaran**: QRIS tetap simulasi (order dibuat dengan `paymentStatus: 'Menunggu Pembayaran'`, lalu `markOrderPaid`), Cash tetap "bayar di kasir". UI sudah menyebut "Simulasi demo — tidak ada transaksi nyata".
- **Autentikasi**: login/registrasi/reset password tetap simulasi in-memory; kini form login juga menandainya.
- **Notifikasi**: tetap data contoh; kini diberi label.
- **Statistik**: klaim "8 dari 10 orang" dihapus karena tidak ada sumber data.
- **Cart merge** adalah perubahan perilaku UX yang wajar (bukan aturan bisnis baru): dua item dengan konfigurasi identik dianggap satu baris dengan kuantitas gabungan. Item dengan catatan/gula/suhu/extra shot berbeda tetap terpisah.

---

## J. UI/UX, Feedback, dan Responsif (Hasil Pemeriksaan Statis)

- Hampir semua layar memakai `SafeArea`/`Scaffold` dan pola scroll (`ListView`/`SingleChildScrollView`) yang sesuai.
- Loading state memakai skeleton (`WkmBannerSkeleton`, `WkmDashboardRecommendationSkeleton`, `WkmSearchResultSkeleton`), bukan spinner generik pada halaman katalog/search.
- Feedback aksi tersedia: snackbar sukses tambah ke cart + aksi "Lihat Keranjang", dialog konfirmasi batal bayar, dialog logout, validasi inline pada detail menu/checkout.
- Empty state kini lengkap untuk: cart, orders (dua tab), search tanpa hasil, notifikasi, alamat, dan kategori dashboard.
- **Belum diverifikasi:** overflow pada layar sangat kecil, kontras warna aktual, dan perilaku keyboard pada form. Butuh QA visual (lihat M/N).
- **Aksesibilitas:** beberapa tombol punya `tooltip`/`Semantics`; audit menyeluruh belum dilakukan (O-08).

---

## K. State Management & MVVM

**Kekuatan:**

- Pemisahan Model/Repository/ViewModel/View konsisten per fitur.
- `ChangeNotifier` + `AnimatedBuilder`/listener dipakai seragam.
- `OrderStore` menjadi satu sumber kebenaran untuk cart/orders lintas tab.
- Test unit ViewModel/Repository ada untuk orders dan search.

**Perbaikan yang dilakukan:**

- State kategori Dashboard dipindah dari widget ke `DashboardViewModel` (menghilangkan duplikasi state UI vs logika).
- Repository Dashboard tidak lagi "memotong" data secara diam-diam; pemotongan rekomendasi menjadi tanggung jawab ViewModel.
- Penambahan `reset()` berlapis (repository → ViewModel → store) menjaga lifecycle sesi demo.
- Riwayat pencarian dipindah sepenuhnya ke ViewModel; View hanya menampilkan.

**Catatan:** `AuthViewModel` dibuat per halaman dan tidak dibagikan; ini masih dapat diterima karena status sesi disimpan di `AuthRepository` singleton. Untuk produksi, sesi sebaiknya tetap di satu sumber.

---

## L. Pengujian

### L.1 Baseline

- `flutter analyze` → *No issues found!*
- `flutter test` → **56 test lulus**

### L.2 Test baru (13 test, 5 file)

| File | Jumlah | Cakupan |
|------|--------|---------|
| `test/features/orders/cart_merge_test.dart` | 4 | Merge item identik; pemisahan konfigurasi berbeda; `cancelOrder` memakai merge; reset sesi demo. |
| `test/features/search/recent_search_test.dart` | 3 | Query awal kosong; riwayat hanya dari pencarian yang dijalankan; tanpa query kosong/duplikat. |
| `test/features/dashboard/dashboard_filter_test.dart` | 3 | Default 3 rekomendasi; semua chip kategori menghasilkan menu dengan kategori benar; kembali ke `Semua`. |
| `test/features/orders/sample_order_data_test.dart` | 2 | Total pesanan = jumlah subtotal; subtotal = qty × (harga + extra shot). |
| `test/widget/menu_search_entry_test.dart` | 1 | Tab Menu menampilkan entry pencarian dan membuka `SearchScreen`. |

### L.3 Final

- `flutter analyze` → *No issues found!* (6,3 detik)
- `flutter test` → **69 test lulus** (17 detik)
- Tidak ada test lama yang diubah atau dihapus.

---

## M. Verifikasi

| Item | Hasil | Catatan |
|------|-------|---------|
| Branch & commit | `refactor/feature-based-mvvm-views` @ `9d956f2` | Tidak ada commit/push/merge. |
| `flutter analyze` | **No issues found!** | Final. |
| `flutter test` | **69 passed** | 56 baseline + 13 baru. |
| Build APK/emulator | **Tidak dijalankan** | Tidak ada klaim verifikasi runtime. |
| Verifikasi visual | **Tidak dilakukan** | Tidak ada screenshot/emulator; hanya widget test. |
| Uji perangkat fisik | **Tidak dilakukan** | — |
| Perubahan backend | **Tidak ada** | Aplikasi tetap 100% lokal/demo. |

**Ketidakpastian yang tersisa:** estetika aktual, overflow pada layar sempit, keyboard, dan performa animasi belum dapat dibuktikan tanpa menjalankan aplikasi di perangkat/emulator.

---

## N. Pekerjaan Lanjutan yang Direkomendasikan

1. **Aset gambar** (O-01): sediakan foto yang benar untuk Pisang Goreng Keju, Es Jeruk, Milkshake Cokelat, dan Kopi Hitam; perbarui katalog + data contoh.
2. **Model pembatalan** (O-02/O-03): putuskan apakah pembatalan menyimpan status `Dibatalkan`, mengembalikan dana, dan menampilkan riwayat; tambahkan aksi batal di detail pesanan bila disetujui.
3. **Persistensi/backend** (O-04): simpan sesi, cart, alamat, dan pesanan; integrasikan pembayaran nyata bila produk siap.
4. **QA visual** (O-06): jalankan di emulator 320dp/360dp/412dp, periksa overflow, keyboard, dan safe area.
5. **Audit aksesibilitas** (O-08): semantics label, urutan fokus, target sentuh ≥48dp, kontras WCAG.
6. **Polish copy** (O-07): pertimbangkan heading "Semua Menu" saat query kosong (perlu penyesuaian test bila disetujui).
7. **Test tambahan**: widget test untuk empty state kategori Dashboard (butuh injeksi repository), dan test navigasi logout → login → MainNavigation.

---

## Ringkasan Akhir (14 Poin)

1. **Halaman yang diperiksa:** 22 layar (Splash, Onboarding, Login, Register, Forgot Password, Dashboard, Promo Detail, Menu, Menu Detail, Search, Cart, Checkout, Payment, Order Success, Orders, Order Detail, Tracking, Profile, Edit Profile, Address, Notification, Help) + shell `MainNavigation` dengan 4 tab.
2. **Jumlah isu ditemukan:** 19 — 4 High, 7 Medium, 8 Low. 10 diperbaiki, 9 didokumentasikan sebagai pekerjaan lanjutan.
3. **Isu kunci:** (a) pencarian tidak dapat diakses dari tab Menu; (b) filter kategori Dashboard memakai data terpotong sehingga seksi kosong tanpa CTA; (c) cart menyimpan baris duplikat; (d) logout mewariskan cart/pesanan/preferensi; (e) klaim statistik & riwayat pencarian fiktif; (f) data pesanan contoh tidak konsisten.
4. **Halaman baru & alasannya:** tidak ada. Seluruh alur sudah memiliki layar; masalahnya adalah entry point, state, dan konsistensi, bukan kekurangan halaman.
5. **Halaman lama yang diperbaiki:** Dashboard, Menu, Search, Notification, Login, Profile (plus perilaku cart/order melalui repository/ViewModel).
6. **Perubahan alur bisnis:** tidak ada aturan/harga/promo baru. Yang berubah hanya perilaku UX cart (merge item identik) dan koreksi data contoh `WK-003` agar konsisten dengan katalog.
7. **Perubahan logic:** merge cart + `hasSameConfiguration`; reset sesi berlapis; `cancelOrder` memakai merge; filter kategori dari katalog penuh; riwayat pencarian nyata; query awal kosong; koreksi total/harga `WK-003`.
8. **Perubahan navigasi:** edge baru `Menu → Search`; CTA empty state kategori Dashboard → `Semua`; logout mereset order state sebelum ke `LoginPage`. Tidak ada route yang dihapus.
9. **Perubahan MVVM:** state kategori Dashboard dipindah ke ViewModel; Repository Dashboard mengembalikan katalog penuh dan ViewModel yang memotong; `reset()` ditambahkan pada Repository → ViewModel → Store; riwayat pencarian sepenuhnya di ViewModel.
10. **Jumlah file:** **13 file `lib` diubah**, **5 file test ditambah**, **1 file laporan ditambah**, **0 dipindah**, **0 dihapus**. Tidak ada dependency baru.
11. **Hasil `flutter analyze`:** `No issues found!` (final, setelah seluruh perubahan).
12. **Hasil `flutter test`:** **69 test lulus** (baseline 56 + 13 baru), tanpa mengubah/menghapus test lama.
13. **Status verifikasi visual:** **belum dilakukan** — tidak ada emulator/perangkat, screenshot, atau klaim runtime. Validasi hanya static analysis + unit/widget test.
14. **Sisa pekerjaan:** aset gambar yang benar, model pembatalan/refund, persistensi/backend, QA visual di berbagai ukuran layar, audit aksesibilitas, dan polish copy heading pencarian saat query kosong.
