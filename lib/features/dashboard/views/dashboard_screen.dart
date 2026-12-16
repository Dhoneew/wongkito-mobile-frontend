import 'package:flutter/material.dart';

import '../repositories/dashboard_repository.dart';
import '../../address/viewmodels/address_viewmodel.dart';
import '../viewmodels/dashboard_viewmodel.dart';
import '../../notification/viewmodels/notification_viewmodel.dart';
import '../../../theme/wkm_style.dart';

import 'promo_detail_screen.dart';
import '../../search/views/search_screen.dart';
import '../../menu/views/menu_detail_screen.dart';
import '../../menu/views/menu_screen.dart';
import '../../notification/views/notification_screen.dart';
import '../../orders/views/cart_screen.dart';
import '../../../widgets/cart_icon.dart';
import '../../../widgets/wkm_network_image.dart';
import '../../../widgets/wkm_skeleton.dart';
import '../../menu/models/menu.dart';
import '../../menu/models/promo.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback? onOpenMenu;
  final ValueChanged<int>? onNavigateTab;
  final DashboardRepository? repository;
  final bool isLoading;
  final bool isActive;

  const DashboardScreen({
    super.key,
    this.onOpenMenu,
    this.onNavigateTab,
    this.repository,
    this.isLoading = false,
    this.isActive = true,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  static const Color backgroundColor = WkmColors.background;
  static const Color textColor = WkmColors.dark;
  static const Color orange = WkmColors.orange;

  late final DashboardViewModel viewModel;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    NotificationViewModel.shared.stopPolling();
    viewModel.removeListener(_onViewModelChanged);
    viewModel.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    viewModel = DashboardViewModel(widget.repository ?? DashboardRepository());
    viewModel.addListener(_onViewModelChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final hasCachedData =
          viewModel.recommendedMenus.isNotEmpty || viewModel.promos.isNotEmpty;
      viewModel.loadDashboard(silent: hasCachedData);
      // Ambil rekomendasi AI tersimpan dari PostgreSQL tanpa memanggil Gemini.
      viewModel.loadLatestAiRecommendations();
      NotificationViewModel.shared.loadNotifications(silent: true);
      NotificationViewModel.shared.startPolling();
      AddressViewModel.shared.loadAddresses();
    });
  }

  @override
  void didUpdateWidget(covariant DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      viewModel.loadDashboard(silent: true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (widget.isActive) {
        viewModel.loadDashboard(silent: true);
      }
      NotificationViewModel.shared.loadNotifications(silent: true);
      NotificationViewModel.shared.startPolling();
    } else {
      NotificationViewModel.shared.stopPolling();
    }
  }

  void _onViewModelChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: RefreshIndicator(
                color: orange,
                onRefresh: () => viewModel.loadDashboard(silent: true),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
                  children: [
                    if (widget.isLoading || viewModel.isLoading)
                      const WkmBannerSkeleton()
                    else
                      _buildPromoBanner(context),
                    const SizedBox(height: 14),
                    _buildCategories(),
                    const SizedBox(height: 14),
                    _buildRecommendations(context),
                    _buildHighlightCard(context),
                    const SizedBox(height: 14),
                    _buildAiRecommendationSection(context),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // HEADER DAN PENCARIAN
  Widget _buildHeader(BuildContext context) {
    final addresses = AddressViewModel.shared.addresses;
    final primaryAddress = addresses.isEmpty
        ? null
        : addresses.firstWhere(
            (address) => address.isPrimary,
            orElse: () => addresses.first,
          );
    final locationLabel = primaryAddress?.fullAddress ?? 'Sawojajar';

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Warkop Wong Kito',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 16,
                          color: textColor,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: AnimatedBuilder(
                            animation: AddressViewModel.shared,
                            builder: (context, _) {
                              final currentAddresses =
                                  AddressViewModel.shared.addresses;
                              final currentPrimary = currentAddresses.isEmpty
                                  ? null
                                  : currentAddresses.firstWhere(
                                      (address) => address.isPrimary,
                                      orElse: () => currentAddresses.first,
                                    );
                              final liveLabel =
                                  currentPrimary?.fullAddress ?? locationLabel;
                              return Text(
                                liveLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 12,
                                  color: textColor,
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              WkmCartIcon(
                icon: Icons.shopping_cart,
                color: textColor,
                size: 24,
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CartScreen()),
                  );
                },
              ),
              AnimatedBuilder(
                animation: NotificationViewModel.shared,
                builder: (context, _) {
                  final unread = NotificationViewModel.shared.unreadCount;
                  return IconButton(
                    tooltip: unread > 0
                        ? '$unread notifikasi belum dibaca'
                        : 'Notifikasi',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => NotificationScreen(
                            onNavigateTab: widget.onNavigateTab,
                          ),
                        ),
                      );
                    },
                    icon: Badge(
                      isLabelVisible: unread > 0,
                      backgroundColor: orange,
                      label: Text(
                        unread > 9 ? '9+' : '$unread',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      child: const Icon(
                        Icons.notifications,
                        color: textColor,
                        size: 24,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),

          // SEARCH BAR (SESUAI GAMBAR)
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SearchScreen()),
              );
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: WkmColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                      color: orange,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.search,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Cari menu...',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: WkmColors.muted,
                      ),
                    ),
                  ),
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: orange,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: const Icon(
                      Icons.arrow_forward,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // BANNER PROMO (DARI BACKEND /api/customer/promos)
  Widget _buildPromoBanner(BuildContext context) {
    final promos = viewModel.promos;
    if (promos.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: WkmColors.softOrange,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: WkmColors.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.local_offer_outlined, color: orange, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                viewModel.errorMessage ?? 'Belum ada promo aktif saat ini.',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  color: textColor,
                ),
              ),
            ),
            if (viewModel.errorMessage != null)
              TextButton(
                onPressed: viewModel.loadDashboard,
                child: const Text(
                  'Coba Lagi',
                  style: TextStyle(color: orange, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
      );
    }

    final Promo promo = promos.first;
    return Container(
      height: 165,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          WkmImage(
            image: promo.image,
            fit: BoxFit.cover,
            fallbackIcon: Icons.local_offer,
            fallbackIconSize: 56,
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.15),
                  Colors.black.withValues(alpha: 0.72),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    promo.discountPercent > 0
                        ? 'PROMO HEMAT ${promo.discountPercent}%'
                        : 'PROMO HARI INI',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      promo.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      promo.subtitle.isNotEmpty
                          ? promo.subtitle
                          : promo.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 36,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  PromoDetailScreen(promo: promo),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: orange,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        child: const Text(
                          'Lihat Promo',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // KATEGORI MENU
  Widget _buildCategories() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Kategori',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final cat in Menu.allCategoryLabels) _buildCategoryChip(cat),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryChip(String title) {
    final isActive = viewModel.selectedCategory == title;

    return GestureDetector(
      onTap: () {
        viewModel.selectCategory(title);
      },
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? orange : WkmColors.border,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: isActive ? Colors.white : textColor,
          ),
        ),
      ),
    );
  }

  // REKOMENDASI MENU
  Widget _buildRecommendations(BuildContext context) {
    // Kategori tanpa menu tetap menampilkan jalan keluar agar pengguna tidak
    // berhenti di bagian kosong tanpa CTA.
    if (!widget.isLoading && viewModel.recommendedMenus.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: WkmColors.border),
          ),
          child: Column(
            children: [
              const Icon(
                Icons.restaurant_menu_outlined,
                color: orange,
                size: 28,
              ),
              const SizedBox(height: 8),
              Text(
                'Belum ada menu di kategori '
                '${viewModel.selectedCategory == 'Semua' ? 'ini' : viewModel.selectedCategory}.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  color: WkmColors.muted,
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => viewModel.selectCategory('Semua'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: orange,
                  side: const BorderSide(color: orange),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: const Text('Lihat Semua Kategori'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Rekomendasi Untukmu',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            TextButton(
              onPressed: () {
                if (widget.onOpenMenu != null) {
                  widget.onOpenMenu!();
                  return;
                }
                if (widget.onNavigateTab != null) {
                  widget.onNavigateTab!(1);
                  return;
                }
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MenuScreen()),
                );
              },
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Lihat Semua',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  color: WkmColors.muted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (widget.isLoading)
          const WkmDashboardRecommendationSkeleton()
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int i = 0; i < viewModel.recommendedMenus.length; i++) ...[
                Expanded(
                  child: _buildMenuCard(
                    context: context,
                    menu: viewModel.recommendedMenus[i],
                  ),
                ),
                if (i < viewModel.recommendedMenus.length - 1)
                  const SizedBox(width: 10),
              ],
            ],
          ),
        const SizedBox(height: 14),
      ],
    );
  }

  // KARTU MENU (SESUAI GAMBAR)
  Widget _buildMenuCard({
    required BuildContext context,
    required Menu menu,
  }) {
    final name = menu.name;
    final price = wkmRupiah(menu.price);
    final image = menu.image;
    final description = menu.description;

    void openDetail() {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MenuDetailScreen(
            menuItemId: menu.id,
            menuName: name,
            menuPrice: price,
            menuImage: image,
            menuDescription: description,
            categoryId: menu.categoryId,
            productType: menu.productType,
            customizationGroups: menu.customizationGroups,
            stock: menu.stock,
            isAvailable: menu.isAvailable,
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: openDetail,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: WkmColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: AspectRatio(
                aspectRatio: 1.15,
                child: WkmImage(image: image, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              price,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                color: textColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              menu.canOrder ? 'Stok ${menu.stock}' : 'Stok habis',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: menu.canOrder ? WkmColors.success : WkmColors.danger,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 36,
              child: ElevatedButton(
                onPressed: openDetail,
                style: ElevatedButton.styleFrom(
                  backgroundColor: menu.canOrder ? orange : WkmColors.disabled,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.zero,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  menu.canOrder ? 'Lihat Detail' : 'Stok Habis',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // SOROTAN MENU
  // Catatan: kartu ini hanya menyorot satu menu dari katalog repository.
  // Tidak ada statistik penjualan/peringkat yang dibuat-buat.
  Widget _buildHighlightCard(BuildContext context) {
    final highlight = viewModel.highlightMenu;
    if (highlight == null) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MenuDetailScreen(
              menuItemId: highlight.id,
              menuName: highlight.name,
              menuPrice: wkmRupiah(highlight.price),
              menuImage: highlight.image,
              menuDescription: highlight.description,
              categoryId: highlight.categoryId,
              productType: highlight.productType,
              customizationGroups: highlight.customizationGroups,
              stock: highlight.stock,
              isAvailable: highlight.isAvailable,
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: WkmColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(Icons.local_cafe, color: orange, size: 26),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sorotan: ${highlight.name}',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${highlight.description}. '
                    'Atur level gula dan suhu sesuai selera di halaman detail.',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      color: WkmColors.muted,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 18, color: WkmColors.muted),
          ],
        ),
      ),
    );
  }

  // REKOMENDASI MENU AI (GOOGLE GEMINI — BERBASIS DATA POSTGRESQL)
  Widget _buildAiRecommendationSection(BuildContext context) {
    final result = viewModel.aiResult;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: WkmColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: orange, size: 18),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Rekomendasi AI Gemini',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ),
              TextButton(
                onPressed: viewModel.isLoadingAi
                    ? null
                    : () => viewModel.loadAiRecommendations(),
                style: TextButton.styleFrom(
                  foregroundColor: orange,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  result == null ? 'Minta Rekomendasi' : 'Perbarui',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (viewModel.isLoadingAi) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: orange,
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Sedang memperbarui rekomendasi dari Gemini AI...',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: WkmColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (viewModel.aiError != null) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: WkmColors.danger.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: WkmColors.danger.withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                viewModel.aiError!,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.5,
                  color: WkmColors.danger,
                ),
              ),
            ),
          ],
          if (result == null && !viewModel.isLoadingAi)
            const Text(
              'Dapatkan saran menu personal berdasarkan stok tersedia dan riwayat pesananmu.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: WkmColors.muted,
              ),
            )
          else if (result != null) ...[
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: viewModel.isAiFromCache
                        ? WkmColors.background
                        : WkmColors.successSoft,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: viewModel.isAiFromCache
                          ? WkmColors.border
                          : WkmColors.success,
                    ),
                  ),
                  child: Text(
                    viewModel.isAiFromCache
                        ? 'Rekomendasi Tersimpan'
                        : 'Baru Diperbarui',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: viewModel.isAiFromCache
                          ? WkmColors.muted
                          : WkmColors.success,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _formatAiTimestamp(result.generatedAt),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10.5,
                      color: WkmColors.muted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              result.summary,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: textColor,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            ...result.recommendations.map(
              (rec) => InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MenuDetailScreen(
                        menuItemId: rec.menu.id.isNotEmpty
                            ? rec.menu.id
                            : rec.menuItemId,
                        menuName: rec.menu.name,
                        menuPrice: wkmRupiah(rec.menu.price),
                        menuImage: rec.menu.image,
                        menuDescription: rec.menu.description,
                        categoryId: rec.menu.categoryId,
                        productType: rec.menu.productType,
                        customizationGroups: rec.menu.customizationGroups,
                        stock: rec.menu.stock,
                        isAvailable: rec.menu.isAvailable,
                      ),
                    ),
                  );
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: WkmColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: WkmColors.border),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: WkmImage(
                          image: rec.menu.image,
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    rec.menu.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: textColor,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: WkmColors.softOrange,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    rec.tag,
                                    style: const TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: orange,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              rec.reason,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11,
                                color: WkmColors.muted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              wkmRupiah(rec.menu.price),
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: orange,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _formatAiTimestamp(String iso) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}, $hh:$mm';
  }
}
