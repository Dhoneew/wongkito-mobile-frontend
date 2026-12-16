import '../models/menu.dart';
import '../models/menu_customization.dart';
import '../repositories/menu_repository.dart';
import '../viewmodels/menu_detail_viewmodel.dart';

import 'package:flutter/material.dart';

import '../../../data/order_store.dart';
import '../../orders/models/cart_item.dart';
import '../../orders/viewmodels/order_viewmodel.dart';
import '../../../theme/wkm_style.dart';
import '../../../widgets/cart_icon.dart';
import '../../../widgets/wkm_network_image.dart';
import '../../../widgets/wkm_skeleton.dart';
import '../../orders/views/cart_screen.dart';

class MenuDetailScreen extends StatefulWidget {
  final String? menuItemId;
  final String menuName;
  final String menuPrice;
  final String menuImage;
  final String? menuDescription;
  final String? categoryId;
  final String? productType;
  final List<MenuCustomizationGroup>? customizationGroups;
  final int? stock;
  final bool isAvailable;

  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;

  const MenuDetailScreen({
    super.key,
    this.menuItemId,
    this.menuName = 'Kopi Susu Wong Kito',
    this.menuPrice = 'Rp18.000',
    this.menuImage = 'assets/images/kopi_susu.png',
    this.menuDescription,
    this.categoryId,
    this.productType,
    this.customizationGroups,
    this.stock,
    this.isAvailable = true,
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
  });

  @override
  State<MenuDetailScreen> createState() => _MenuDetailScreenState();
}

class _MenuDetailScreenState extends State<MenuDetailScreen> {
  late final OrderViewModel orderViewModel;
  late final MenuDetailViewModel viewModel;

  static const Color orange = WkmColors.orange;
  static const Color primaryOrange = WkmColors.orange;
  static const Color goldenOrange = Color(0xFFFFB74D);
  static const Color dark = WkmColors.dark;
  static const Color bg = WkmColors.background;
  static const Color secondaryText = WkmColors.muted;
  static const Color lightText = WkmColors.muted;

  /// Pesan validasi terakhir dipakai untuk petunjuk inline dekat field.
  /// Petunjuk otomatis hilang begitu pilihannya diisi.
  String? _validationError;
  String? _missingGroupId;

  late int? _liveStock;
  late bool _liveIsAvailable;
  late String _liveMenuName;
  late String _liveMenuImage;
  String? _liveMenuDescription;
  late String _liveProductType;

  bool get _canOrder => _liveIsAvailable && (_liveStock == null || _liveStock! > 0);

  int? get _remainingAddableStock {
    if (!_liveIsAvailable) return 0;
    final stock = _liveStock;
    if (stock == null) return null;
    final id = widget.menuItemId?.trim() ?? '';
    final alreadyInCart =
        id.isNotEmpty ? orderViewModel.quantityInCartForMenu(id) : 0;
    final remaining = stock - alreadyInCart;
    return remaining < 0 ? 0 : remaining;
  }

  @override
  void initState() {
    super.initState();

    orderViewModel = OrderStore.instance.viewModel;
    orderViewModel.addListener(_onOrderChanged);

    _liveStock = widget.stock;
    _liveIsAvailable = widget.isAvailable;
    _liveMenuName = widget.menuName;
    _liveMenuImage = widget.menuImage;
    _liveMenuDescription = widget.menuDescription;
    _liveProductType = (widget.productType != null &&
            widget.productType!.trim().isNotEmpty)
        ? widget.productType!.trim().toLowerCase()
        : MenuCustomizationGroup.inferProductType(
            categoryId: widget.categoryId ?? '',
            name: widget.menuName,
          );

    final List<MenuCustomizationGroup> initialGroups;
    if (widget.customizationGroups != null) {
      initialGroups = widget.customizationGroups!;
    } else if (widget.categoryId != null || widget.productType != null) {
      initialGroups = MenuCustomizationGroup.defaultsFor(
        categoryId: widget.categoryId ?? '',
        name: widget.menuName,
        productType: widget.productType,
      );
    } else {
      initialGroups = MenuCustomizationGroup.defaultCoffeeGroups;
    }

    final digits = widget.menuPrice.replaceAll(RegExp(r'[^0-9]'), '');
    final price = int.tryParse(digits) ?? 18000;

    viewModel = MenuDetailViewModel(
      basePrice: price,
      customizationGroups: initialGroups,
      orderType: orderViewModel.orderType == 'Take Away'
          ? 'Take Away (Bungkus)'
          : 'Dine-in (Makan di Tempat)',
      tableNumber: orderViewModel.tableNumber.isEmpty
          ? 'Meja 05'
          : orderViewModel.tableNumber,
    );
    viewModel.addListener(_onViewModelChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _refreshMenuDetail();
      }
    });
  }

  Future<void> _refreshMenuDetail() async {
    final id = widget.menuItemId?.trim() ?? '';
    if (id.isEmpty) return;

    try {
      final Menu fresh = await MenuRepository.shared.fetchMenuDetail(id);
      if (!mounted) return;
      setState(() {
        _liveStock = fresh.stock;
        _liveIsAvailable = fresh.isAvailable;
        _liveMenuName = fresh.name;
        _liveProductType = fresh.productType;
        if (fresh.image.isNotEmpty) _liveMenuImage = fresh.image;
        if (fresh.description.isNotEmpty) {
          _liveMenuDescription = fresh.description;
        }
      });
      if (widget.customizationGroups == null) {
        viewModel.updateCustomizationGroups(fresh.customizationGroups);
      }
      final remaining = _remainingAddableStock;
      if (remaining != null) {
        viewModel.clampQuantity(remaining);
      }
    } catch (_) {
      // Tetap gunakan data terakhir jika offline atau pada unit test terisolasi.
    }
  }

  void _onOrderChanged() {
    if (!mounted) return;
    final remaining = _remainingAddableStock;
    if (remaining != null) {
      viewModel.clampQuantity(remaining);
    }
    setState(() {});
  }

  void _onViewModelChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  String get menuDescription {
    final description = _liveMenuDescription?.trim() ?? '';
    if (description.isNotEmpty) return description;
    return '$_liveMenuName dari Warkop Wong Kito, disiapkan segar sesuai pesananmu.';
  }

  @override
  void dispose() {
    orderViewModel.removeListener(_onOrderChanged);
    viewModel.removeListener(_onViewModelChanged);
    viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, size: 28, color: dark),
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: const Text(
          'Detail Menu',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: dark,
          ),
        ),
        actions: [
          WkmCartIcon(
            onPressed: () {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CartScreen()),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: widget.isLoading
            ? const WkmMenuDetailSkeleton()
            : widget.errorMessage != null
            ? _buildErrorState()
            : RefreshIndicator(
                color: orange,
                onRefresh: _refreshMenuDetail,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  children: [
                  // FOTO MENU
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: WkmImage(
                      image: _liveMenuImage,
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      fallbackIcon: Icons.local_cafe,
                      fallbackIconSize: 80,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // INFORMASI PRODUK
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: _cardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                _liveMenuName,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                  color: dark,
                                  height: 1.25,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: _canOrder
                                    ? WkmColors.successSoft
                                    : WkmColors.dangerSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                !_canOrder
                                    ? 'STOK HABIS'
                                    : (_liveStock != null
                                          ? 'TERSEDIA · STOK $_liveStock'
                                          : 'TERSEDIA'),
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: _canOrder
                                      ? WkmColors.success
                                      : WkmColors.danger,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          switchInCurve: Curves.easeOut,
                          child: Text(
                            wkmRupiah(viewModel.unitPrice),
                            key: ValueKey<int>(viewModel.unitPrice),
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: dark,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          menuDescription,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            color: secondaryText,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // KONFIGURASI DINAMIS BERDASARKAN JENIS & OPSI PRODUK
                  for (
                    int i = 0;
                    i < viewModel.customizationGroups.length;
                    i++
                  ) ...[
                    const SizedBox(height: 10),
                    _buildCustomizationGroupSection(
                      index: i + 1,
                      group: viewModel.customizationGroups[i],
                    ),
                  ],

                  const SizedBox(height: 10),

                  // CATATAN PESANAN (OPSIONAL)
                  _buildNoteSection(),

                  const SizedBox(height: 10),

                  // TIPE PESANAN
                  _buildSectionContainer(
                    title: viewModel.hasCustomizations
                        ? '${viewModel.customizationGroups.length + 1}. Tipe Pesanan'
                        : 'Tipe Pesanan',
                    badgeWidget: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: WkmColors.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'Pilih Cara Makan',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          color: secondaryText,
                        ),
                      ),
                    ),
                    children: [
                      _buildOptionItem(
                        title: 'Dine-in (Makan di Tempat)',
                        isSelected:
                            viewModel.orderType == 'Dine-in (Makan di Tempat)',
                        onTap: () {
                          viewModel.selectOrderType(
                            'Dine-in (Makan di Tempat)',
                          );
                        },
                      ),
                      if (viewModel.orderType ==
                          'Dine-in (Makan di Tempat)') ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: WkmColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'NOMOR MEJA',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: secondaryText,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              InkWell(
                                onTap: _showTableSelectionDialog,
                                borderRadius: BorderRadius.circular(5),
                                child: Container(
                                  width: double.infinity,
                                  height: 38,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: goldenOrange,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  alignment: Alignment.centerLeft,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Pilih Meja: ${viewModel.tableNumber}',
                                        style: const TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: dark,
                                        ),
                                      ),
                                      const Icon(
                                        Icons.keyboard_arrow_down,
                                        size: 20,
                                        color: dark,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      _buildOptionItem(
                        title: 'Take Away (Bungkus)',
                        isSelected:
                            viewModel.orderType == 'Take Away (Bungkus)',
                        onTap: () {
                          viewModel.selectOrderType('Take Away (Bungkus)');
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // JUMLAH
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: _cardDecoration(),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Jumlah',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: dark,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Atur porsi pesanan',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11,
                                color: lightText,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          height: 52,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: goldenOrange,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InkWell(
                                onTap: viewModel.decreaseQuantity,
                                borderRadius: BorderRadius.circular(6),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Icon(
                                    Icons.remove,
                                    size: 17,
                                    color: dark,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 42,
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 140),
                                  switchInCurve: Curves.easeOut,
                                  child: Text(
                                    '${viewModel.quantity}',
                                    key: ValueKey<int>(viewModel.quantity),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: dark,
                                    ),
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: (!_canOrder ||
                                        (_remainingAddableStock != null &&
                                            viewModel.quantity >=
                                                _remainingAddableStock!))
                                    ? null
                                    : () => viewModel.increaseQuantity(
                                        maxQuantity: _remainingAddableStock,
                                      ),
                                borderRadius: BorderRadius.circular(6),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: (!_canOrder ||
                                            (_remainingAddableStock != null &&
                                                viewModel.quantity >=
                                                    _remainingAddableStock!))
                                        ? WkmColors.border
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Icon(
                                    Icons.add,
                                    size: 17,
                                    color: dark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  // SUBTOTAL
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: WkmColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          viewModel.quantity == 0
                              ? 'Subtotal (0 item)'
                              : 'Subtotal (${viewModel.quantity} item'
                                    '${viewModel.extraShot == true ? ' dengan extra shot' : ''})',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11,
                            color: secondaryText,
                          ),
                        ),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          switchInCurve: Curves.easeOut,
                          child: Text(
                            wkmRupiah(viewModel.subtotal),
                            key: ValueKey<int>(viewModel.subtotal),
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: dark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  // RINGKASAN CUSTOMISASI (compact, mengikuti pilihan realtime)
                  _buildCustomizationSummary(),

                  const SizedBox(height: 10),

                  // TOMBOL TAMBAH KERANJANG
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed:
                          (_canOrder && viewModel.quantity > 0)
                              ? _addToCart
                              : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: orange,
                        disabledBackgroundColor: WkmColors.disabled,
                        foregroundColor: Colors.white,
                        disabledForegroundColor: Colors.white,
                        overlayColor: Colors.white24,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        _canOrder ? 'Tambah ke Keranjang' : 'Stok Habis',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),
                ],
              ),
              ),
      ),
    );
  }

  /// Petunjuk validasi ringan di dekat komponen yang belum diisi.
  Widget _buildInlineHint(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: WkmColors.dangerSoft,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, size: 14, color: WkmColors.danger),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                color: WkmColors.danger,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Membangun satu section opsi kustomisasi secara dinamis dari konfigurasi produk.
  Widget _buildCustomizationGroupSection({
    required int index,
    required MenuCustomizationGroup group,
  }) {
    final badge = group.required
        ? (group.allowMultiple ? 'Wajib' : 'Wajib (1)')
        : (group.allowMultiple ? 'Opsional · Bisa >1' : 'Opsional');
    final isMissing =
        _validationError != null &&
        _missingGroupId == group.id &&
        group.required &&
        viewModel.selectedOptionsForGroup(group.id).isEmpty;

    IconData? resolveIcon(String? key) {
      if (key == 'ice') return Icons.ac_unit;
      if (key == 'hot') return Icons.local_fire_department;
      return null;
    }

    String? resolveTrailing(MenuCustomizationOption opt) {
      if (opt.extraPrice > 0) return '+${wkmRupiah(opt.extraPrice)}';
      return opt.trailingText;
    }

    final List<Widget> optionWidgets;
    if (group.layout == 'row' && group.options.length == 2) {
      optionWidgets = [
        Row(
          children: [
            for (int j = 0; j < group.options.length; j++) ...[
              Expanded(
                child: _buildOptionItem(
                  title: group.options[j].label,
                  trailingText: resolveTrailing(group.options[j]),
                  trailingBold: group.options[j].extraPrice > 0,
                  trailingIcon: resolveIcon(group.options[j].icon),
                  isMultiSelect: group.allowMultiple,
                  isSelected: viewModel.isOptionSelected(
                    group.id,
                    group.options[j].id,
                  ),
                  onTap: () =>
                      viewModel.selectOption(group.id, group.options[j].id),
                ),
              ),
              if (j < group.options.length - 1) const SizedBox(width: 8),
            ],
          ],
        ),
      ];
    } else {
      optionWidgets = [
        for (int j = 0; j < group.options.length; j++) ...[
          _buildOptionItem(
            title: group.options[j].label,
            trailingText: resolveTrailing(group.options[j]),
            trailingBold: group.options[j].extraPrice > 0,
            trailingIcon: resolveIcon(group.options[j].icon),
            isMultiSelect: group.allowMultiple,
            isSelected: viewModel.isOptionSelected(
              group.id,
              group.options[j].id,
            ),
            onTap: () => viewModel.selectOption(group.id, group.options[j].id),
          ),
          if (j < group.options.length - 1) const SizedBox(height: 8),
        ],
      ];
    }

    return _buildSectionContainer(
      title: '$index. ${group.title}',
      badge: badge,
      children: [
        ...optionWidgets,
        if (isMissing) ...[
          const SizedBox(height: 8),
          _buildInlineHint(
            'Pilih ${group.title.toLowerCase()} untuk melanjutkan.',
          ),
        ],
      ],
    );
  }

  Future<void> _editItemNote() async {
    final hint = _liveProductType == 'food'
        ? 'Contoh: cuko dipisah, tanpa bawang, sambal sedikit...'
        : 'Contoh: es sedikit, tanpa sedotan...';
    final controller = TextEditingController(text: viewModel.itemNote);
    final updated = await showDialog<String>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          title: const Text(
            'Catatan Pesanan',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: dark,
            ),
          ),
          content: TextField(
            controller: controller,
            maxLength: 120,
            maxLines: 2,
            autofocus: true,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              color: dark,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: WkmColors.hint,
              ),
              filled: true,
              fillColor: bg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: WkmColors.border),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text(
                'Batal',
                style: TextStyle(fontFamily: 'Inter', color: secondaryText),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogCtx, controller.text),
              style: ElevatedButton.styleFrom(
                backgroundColor: orange,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              child: const Text(
                'Simpan',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (updated != null && mounted) {
      viewModel.setItemNote(updated.trim());
    }
  }

  /// Section catatan opsional agar pelanggan dapat menambahkan permintaan khusus.
  Widget _buildNoteSection() {
    final hasNote = viewModel.itemNote.trim().isNotEmpty;
    final hint = _liveProductType == 'food'
        ? 'Tambah permintaan khusus (mis. cuko dipisah, tanpa bawang)...'
        : 'Tambah permintaan khusus (mis. es sedikit, gula dipisah)...';
    return _buildSectionContainer(
      title: 'Catatan Pesanan',
      badge: 'Opsional',
      children: [
        InkWell(
          onTap: _editItemNote,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: hasNote ? orange : WkmColors.border,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.edit_note,
                  size: 18,
                  color: hasNote ? orange : secondaryText,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    hasNote ? viewModel.itemNote : hint,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: hasNote ? dark : WkmColors.hint,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Ringkasan kecil di dekat subtotal supaya user bisa memindai pilihannya
  /// sebelum menambah ke keranjang.
  Widget _buildCustomizationSummary() {
    final parts = <String>[];
    for (final group in viewModel.customizationGroups) {
      final selected = viewModel.selectedOptionsForGroup(group.id);
      if (selected.isEmpty) {
        if (group.required) {
          parts.add('${group.title} belum dipilih');
        }
      } else {
        if (group.id == 'extra_shot' &&
            selected.length == 1 &&
            selected.first.id == 'no') {
          continue;
        }
        parts.add(selected.map((o) => o.label).join(', '));
      }
    }
    if (viewModel.itemNote.trim().isNotEmpty) {
      parts.add('Catatan: ${viewModel.itemNote.trim()}');
    }
    final customization = parts.isEmpty
        ? 'Tanpa kustomisasi tambahan'
        : parts.join(' · ');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: WkmColors.softOrange,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: WkmColors.warningBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _liveMenuName,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: dark,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            customization,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              color: secondaryText,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${viewModel.quantity} item',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: dark,
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                switchInCurve: Curves.easeOut,
                child: Text(
                  wkmRupiah(viewModel.subtotal),
                  key: ValueKey<int>(viewModel.subtotal),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: orange,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Error state yang tenang: ikon sederhana, pesan jelas, satu aksi.
  Widget _buildErrorState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: WkmColors.softOrange,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.local_cafe_outlined,
                size: 34,
                color: orange,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Detail menu belum tersedia',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: dark,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              widget.errorMessage ?? 'Coba muat ulang detail menu ini.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: secondaryText,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                onPressed:
                    widget.onRetry ?? () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.refresh, size: 17),
                label: Text(
                  widget.onRetry != null ? 'Coba Lagi' : 'Kembali',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: orange,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // DIALOG PILIH MEJA (SESUAI GAMBAR)
  void _showTableSelectionDialog() {
    // Ambil nomor meja saat ini (misal "05" dari "Meja 05")
    String selectedTableDigits = viewModel.tableNumber.replaceAll(
      RegExp(r'[^0-9]'),
      '',
    );
    if (selectedTableDigits.isEmpty) selectedTableDigits = '05';

    // Meja tidak tersedia sesuai tampilan gambar (06, 08, 10)
    const Set<String> unavailableTables = {'06', '08', '10'};

    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.75),
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Center(
              child: Material(
                color: Colors.transparent,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.82,
                  ),
                  child: Container(
                    width: MediaQuery.of(context).size.width * 0.88,
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Pilih Meja :',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: dark,
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(dialogContext),
                              icon: const Icon(Icons.close, color: dark),
                              tooltip: 'Tutup',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 44,
                                minHeight: 44,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 18),

                        // Grid Meja 1 - 12 (3 kolom x 4 baris), bisa digulir
                        // pada layar pendek supaya CTA tidak tertutup.
                        Flexible(
                          child: SingleChildScrollView(
                            child: GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: 12,
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 3,
                                    crossAxisSpacing: 14,
                                    mainAxisSpacing: 14,
                                    childAspectRatio: 1.0,
                                  ),
                              itemBuilder: (context, index) {
                                final tableDigits = (index + 1)
                                    .toString()
                                    .padLeft(2, '0');
                                final isUnavailable = unavailableTables
                                    .contains(tableDigits);
                                final isSelected =
                                    selectedTableDigits == tableDigits;

                                return GestureDetector(
                                  onTap: isUnavailable
                                      ? null
                                      : () {
                                          setModalState(() {
                                            selectedTableDigits = tableDigits;
                                          });
                                        },
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: isUnavailable
                                          ? WkmColors.muted
                                          : primaryOrange,
                                      borderRadius: BorderRadius.circular(16),
                                      border: isSelected
                                          ? Border.all(color: dark, width: 2.5)
                                          : null,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      tableDigits,
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: dark,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Keterangan Status Meja
                        Row(
                          children: [
                            Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                color: primaryOrange,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Text(
                              'Tersedia',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: dark,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                color: WkmColors.muted,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Text(
                              'Tidak Tersedia',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: dark,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 18),

                        // Tombol Konfirmasi Meja
                        Center(
                          child: SizedBox(
                            width: 180,
                            height: 44,
                            child: ElevatedButton(
                              onPressed: () {
                                viewModel.selectTableNumber(
                                  'Meja $selectedTableDigits',
                                );
                                Navigator.pop(dialogContext);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryOrange,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              child: Text(
                                'Pilih Meja $selectedTableDigits',
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // DEKORASI KARTU UTAMA
  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: WkmColors.border),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 4,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }

  // CONTAINER UNTUK SETIAP BAGIAN
  Widget _buildSectionContainer({
    required String title,
    String? badge,
    Widget? badgeWidget,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: dark,
                ),
              ),
              if (badgeWidget != null)
                badgeWidget
              else if (badge != null)
                Text(
                  badge,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    color: WkmColors.muted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  // RADIO / CHECKBOX INDIKATOR — orange saat dipilih, netral saat tidak.
  Widget _buildSelectionIndicator(bool isSelected, {bool isMultiSelect = false}) {
    if (isMultiSelect) {
      return Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          color: isSelected ? orange : Colors.transparent,
          border: Border.all(
            color: isSelected ? orange : WkmColors.disabled,
            width: 1.6,
          ),
        ),
        child: isSelected
            ? const Icon(Icons.check, size: 13, color: Colors.white)
            : null,
      );
    }
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected ? orange : WkmColors.disabled,
          width: 1.6,
        ),
      ),
      child: isSelected
          ? Center(
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: orange,
                ),
              ),
            )
          : null,
    );
  }

  // OPSI ITEM PILIHAN — transisi halus pada background & border.
  Widget _buildOptionItem({
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
    String? trailingText,
    bool trailingBold = false,
    IconData? trailingIcon,
    bool isMultiSelect = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        constraints: const BoxConstraints(minHeight: 46),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? WkmColors.softOrange : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? orange : WkmColors.border,
            width: isSelected ? 1.4 : 1,
          ),
          boxShadow: isSelected
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ],
        ),
        child: Row(
          children: [
            _buildSelectionIndicator(isSelected, isMultiSelect: isMultiSelect),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: dark,
                ),
              ),
            ),
            if (trailingText != null)
              Text(
                trailingText,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  fontWeight: trailingBold
                      ? FontWeight.bold
                      : FontWeight.normal,
                  color: trailingBold
                      ? (isSelected ? orange : dark)
                      : WkmColors.muted,
                ),
              ),
            if (trailingIcon != null)
              Icon(trailingIcon, size: 19, color: isSelected ? orange : dark),
          ],
        ),
      ),
    );
  }

  // TAMBAH MENU KE KERANJANG
  void _addToCart() {
    final validationMessage = viewModel.validateOrder();

    if (validationMessage != null) {
      setState(() {
        _validationError = validationMessage;
        _missingGroupId = viewModel.firstMissingRequiredGroupId();
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 17,
                  color: WkmColors.orange,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    validationMessage,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: WkmColors.dark,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      return;
    }

    if (_validationError != null || _missingGroupId != null) {
      setState(() {
        _validationError = null;
        _missingGroupId = null;
      });
    }

    orderViewModel.setOrderType(viewModel.orderType);
    if (viewModel.orderType.startsWith('Dine-in')) {
      orderViewModel.setTableNumber(viewModel.tableNumber);
    }

    if (!_liveIsAvailable || (_liveStock != null && _liveStock! <= 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Menu sedang tidak tersedia atau stok habis.'),
          backgroundColor: WkmColors.danger,
        ),
      );
      return;
    }

    final remaining = _remainingAddableStock;
    if (remaining != null && viewModel.quantity > remaining) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            remaining <= 0
                ? 'Jumlah di keranjang sudah mencapai batas stok ($_liveStock porsi).'
                : 'Stok tersisa yang dapat ditambahkan hanya $remaining porsi.',
          ),
          backgroundColor: WkmColors.danger,
        ),
      );
      return;
    }

    final selectedMap = viewModel.buildSelectedOptionsMap();
    orderViewModel.addItem(
      CartItem(
        menuItemId: widget.menuItemId,
        maxStock: _liveStock,
        menuName: _liveMenuName,
        menuImage: _liveMenuImage,
        price: viewModel.basePrice,
        extraPrice: viewModel.extraPrice,
        sugarLevel: viewModel.sugarLevel ?? '-',
        extraShot: viewModel.extraShot == true,
        temperature: viewModel.temperature ?? '-',
        selectedOptions: viewModel.isStandardBeverageLayout &&
                viewModel.extraPrice == 0
            ? const {}
            : selectedMap,
        quantity: viewModel.quantity,
        note: viewModel.itemNote.trim(),
      ),
    );

    // Hanya memasukkan item ke keranjang. User boleh lanjut memilih menu lain;
    // checkout tetap hanya bisa dilakukan dari halaman Cart.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: orange, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${widget.menuName} berhasil ditambahkan ke keranjang',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: WkmColors.dark,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 2),
          persist: false,
          action: SnackBarAction(
            label: 'Lihat Keranjang',
            textColor: orange,
            onPressed: () {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CartScreen()),
              );
            },
          ),
        ),
      );
  }
}
