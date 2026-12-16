import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../theme/wkm_style.dart';
import '../../menu/models/menu.dart';
import '../../menu/repositories/menu_repository.dart';
import '../models/cart_item.dart';
import '../models/order.dart';
import '../repositories/order_repository.dart';

class OrderViewModel extends ChangeNotifier {
  final OrderRepository repository;

  OrderViewModel(this.repository);

  int _selectedTab = 0;
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _pendingIdempotencyKey;

  // CART & ORDER DATA

  List<CartItem> get cart => repository.cart;
  List<Order> get orders => repository.orders;
  List<Order> get allOrders => repository.allOrders;

  String get orderType => repository.orderType;
  String get tableNumber => repository.tableNumber;
  String get paymentMethod => repository.paymentMethod;
  String get kitchenNote => repository.kitchenNote;

  int get cartTotal => repository.cartTotal;
  int get cartQuantity => repository.cartQuantity;
  double get taxRate => repository.taxRate;
  double get serviceChargeRate => repository.serviceChargeRate;
  int get cartSubtotal => repository.cartSubtotal;
  int get cartDiscount => repository.cartDiscount;
  int get cartTax => repository.cartTax;
  int get cartServiceCharge => repository.cartServiceCharge;
  int get cartGrandTotal => repository.cartGrandTotal;

  String get taxRateLabel {
    final r = repository.taxRate;
    return r == r.truncateToDouble() ? '${r.toInt()}%' : '$r%';
  }

  /// Memuat konfigurasi tarif pajak & layanan resmi dari `GET /api/customer/pricing-config`.
  Future<void> loadPricingConfig() async {
    try {
      await repository.fetchPricingConfig();
      notifyListeners();
    } catch (_) {
      // Tetap gunakan tarif terakhir jika offline atau mock test tidak menyediakan endpoint ini.
    }
  }

  int get selectedTab => _selectedTab;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  Order? getOrderById(String id) => repository.getOrderById(id);

  /// Tab 0 = Dalam Proses (`pending`, `accepted`, `processing`, `ready`).
  /// Tab 1 = Riwayat (`completed`, `cancelled`).
  List<Order> get visibleOrders {
    if (_selectedTab == 1) {
      return repository.allOrders.where((o) => o.isTerminal).toList();
    }
    return repository.allOrders.where((o) => !o.isTerminal).toList();
  }

  int get processingCount =>
      repository.allOrders.where((order) => !order.isTerminal).length;

  int get historyCount =>
      repository.allOrders.where((order) => order.isTerminal).length;

  void selectOrderTab(int index) {
    if (_selectedTab == index) return;
    _selectedTab = index;
    notifyListeners();
  }

  String rupiah(int value) => wkmRupiah(value);

  // CART ACTIONS

  int quantityInCartForMenu(String menuItemId) =>
      repository.quantityInCartForMenu(menuItemId);

  void syncCartWithMenus(List<Menu> menus) {
    repository.syncCartWithMenus(menus);
    notifyListeners();
  }

  /// Menyegarkan katalog menu dari server (`GET /api/customer/menus`) lalu
  /// memvalidasi seluruh item reguler di keranjang terhadap stok terbaru.
  /// Mengembalikan pesan error bila ada stok habis/kurang, atau `null` bila aman.
  Future<String?> refreshAndValidateCartStock({
    MenuRepository? menuRepository,
  }) async {
    final repo = menuRepository ?? MenuRepository.shared;
    final hasRegularMenuWithId = repository.cart.any(
      (ci) => !ci.isPromo && (ci.menuItemId?.trim().isNotEmpty ?? false),
    );
    if (!hasRegularMenuWithId) return null;

    try {
      final latestMenus = await repo.fetchMenus();
      final error = repository.validateCartStockAgainst(latestMenus);
      notifyListeners();
      return error;
    } catch (_) {
      // Bila offline atau mock test tidak menyediakan /menus, lanjutkan ke
      // validasi atomik di endpoint checkout backend.
      return null;
    }
  }

  void _refreshCatalogStockInBackground() {
    MenuRepository.shared.fetchMenus().catchError((_) => <Menu>[]);
  }

  void addItem(CartItem item) {
    _pendingIdempotencyKey = null;
    repository.addItem(item);
    notifyListeners();
  }

  void removeItem(CartItem item) {
    _pendingIdempotencyKey = null;
    repository.removeItem(item);
    notifyListeners();
  }

  void updateQuantity(CartItem item, int quantity) {
    _pendingIdempotencyKey = null;
    repository.updateQuantity(item, quantity);
    notifyListeners();
  }

  void updateItemNote(CartItem item, String note) {
    _pendingIdempotencyKey = null;
    repository.updateItemNote(item, note);
    notifyListeners();
  }

  // ORDER SETTINGS

  void setOrderType(String value) {
    _pendingIdempotencyKey = null;
    repository.setOrderType(value);
    if (repository.orderType == 'Take Away') {
      repository.setTableNumber('');
    } else if (repository.tableNumber.trim().isEmpty) {
      repository.setTableNumber('Meja 05');
    }
    notifyListeners();
  }

  void setTableNumber(String value) {
    _pendingIdempotencyKey = null;
    repository.setTableNumber(value);
    notifyListeners();
  }

  void setPaymentMethod(String value) {
    _pendingIdempotencyKey = null;
    repository.setPaymentMethod(value);
    notifyListeners();
  }

  void setKitchenNote(String value) {
    _pendingIdempotencyKey = null;
    repository.setKitchenNote(value);
    notifyListeners();
  }

  // BACKEND ACTIONS

  Future<void> loadOrders() async {
    if (_isLoading) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await repository.fetchOrders();
      _isLoading = false;
      notifyListeners();
    } on ApiException catch (e) {
      _isLoading = false;
      _errorMessage = e.message;
      notifyListeners();
    } catch (_) {
      _isLoading = false;
      _errorMessage = 'Gagal memuat riwayat pesanan.';
      notifyListeners();
    }
  }

  Future<Order?> loadOrderDetail(String orderId) async {
    try {
      final order = await repository.fetchOrderDetail(orderId);
      _errorMessage = null;
      notifyListeners();
      return order;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return null;
    } catch (_) {
      _errorMessage = 'Gagal memuat detail pesanan.';
      notifyListeners();
      return null;
    }
  }

  /// Melakukan checkout ke `POST /api/customer/orders` dengan `Idempotency-Key`
  /// dan proteksi request ganda.
  Future<Order?> submitCheckout({String? addressId}) async {
    if (_isSubmitting) return null;

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    final key = _pendingIdempotencyKey ??= _generateIdempotencyKey();

    try {
      final order = await repository.checkoutRemote(
        addressId: addressId,
        idempotencyKey: key,
      );
      _pendingIdempotencyKey = null;
      _isSubmitting = false;
      notifyListeners();
      _refreshCatalogStockInBackground();
      return order;
    } on ApiException catch (e) {
      // Reset Idempotency-Key untuk error permanen (400/404/409 stok/limit/502)
      // agar retry berikutnya tidak terkunci pada order gagal sebelumnya.
      final isStillProcessing =
          e.statusCode == 409 && e.message.toLowerCase().contains('masih diproses');
      if (e.statusCode == 400 ||
          e.statusCode == 404 ||
          e.statusCode == 502 ||
          (e.statusCode == 409 && !isStillProcessing)) {
        _pendingIdempotencyKey = null;
      }
      if (e.statusCode == 409) {
        _refreshCatalogStockInBackground();
      }
      _isSubmitting = false;
      _errorMessage = e.message;
      notifyListeners();
      return null;
    } catch (_) {
      _isSubmitting = false;
      _errorMessage = 'Gagal membuat pesanan. Silakan coba lagi.';
      notifyListeners();
      return null;
    }
  }

  Future<Order?> cancelOrderRemote(String orderId) async {
    if (_isSubmitting) return null;
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await repository.cancelOrderRemote(orderId);
      _isSubmitting = false;
      notifyListeners();
      _refreshCatalogStockInBackground();
      return updated;
    } on ApiException catch (e) {
      _isSubmitting = false;
      _errorMessage = e.message;
      notifyListeners();
      return null;
    } catch (_) {
      _isSubmitting = false;
      _errorMessage = 'Gagal membatalkan pesanan.';
      notifyListeners();
      return null;
    }
  }

  Future<Order?> simulateQrisDemoPayment(String orderId) async {
    if (_isSubmitting) return null;
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await repository.simulateQrisDemoPaymentRemote(orderId);
      _isSubmitting = false;
      notifyListeners();
      return updated;
    } on ApiException catch (e) {
      _isSubmitting = false;
      _errorMessage = e.message;
      notifyListeners();
      return null;
    } catch (_) {
      _isSubmitting = false;
      _errorMessage = 'Gagal mensimulasikan pembayaran QRIS Demo.';
      notifyListeners();
      return null;
    }
  }

  void refresh() {
    notifyListeners();
  }

  void reset() {
    repository.reset();
    _selectedTab = 0;
    _isLoading = false;
    _isSubmitting = false;
    _errorMessage = null;
    _pendingIdempotencyKey = null;
    notifyListeners();
  }

  static String _generateIdempotencyKey() {
    final rng = Random.secure();
    final bytes = List<int>.generate(12, (_) => rng.nextInt(256));
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return 'wkm-${DateTime.now().millisecondsSinceEpoch}-$hex';
  }
}
