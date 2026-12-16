import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/app_services.dart';
import '../../../core/network/json_parser.dart';
import '../../menu/models/menu.dart';
import '../models/cart_item.dart';
import '../models/order.dart';

class OrderRepository {
  final ApiClient? _customClient;
  final List<CartItem> _cart = [];
  final List<Order> _orders = [];

  String _orderType = 'Dine-in';
  String _tableNumber = 'Meja 05';
  String _paymentMethod = 'QRIS Demo';
  String _kitchenNote = '';
  double _taxRate = 0;
  double _serviceChargeRate = 0;

  OrderRepository({ApiClient? apiClient}) : _customClient = apiClient;

  ApiClient get _client => _customClient ?? AppServices.apiClient;

  // CART GETTERS

  List<CartItem> get cart => List.unmodifiable(_cart);
  List<Order> get orders => List.unmodifiable(_orders);
  List<Order> get allOrders => List.unmodifiable(_orders);

  String get orderType => _orderType;
  String get tableNumber => _tableNumber;
  String get paymentMethod => _paymentMethod;
  String get kitchenNote => _kitchenNote;

  int get cartTotal => _cart.fold(0, (sum, item) => sum + item.subtotal);

  int get cartQuantity => _cart.fold(0, (sum, item) => sum + item.quantity);

  double get taxRate => _taxRate;
  double get serviceChargeRate => _serviceChargeRate;

  int get cartSubtotal => cartTotal;
  int get cartDiscount => 0;

  /// Rumus identik dengan Backend (`Math.round((subtotal - discount) * (taxRate / 100))`).
  int get cartTax => _taxRate > 0
      ? (((cartSubtotal - cartDiscount) * _taxRate) / 100).round()
      : 0;

  int get cartServiceCharge => _serviceChargeRate > 0
      ? (((cartSubtotal - cartDiscount) * _serviceChargeRate) / 100).round()
      : 0;

  int get cartGrandTotal {
    final total = cartSubtotal - cartDiscount + cartTax + cartServiceCharge;
    return total < 0 ? 0 : total;
  }

  /// GET /api/customer/pricing-config
  /// Mengambil tarif pajak & biaya layanan resmi dari PostgreSQL (`store_settings`).
  Future<void> fetchPricingConfig() async {
    final map = await _client.getMap(
      '/api/customer/pricing-config',
      authenticated: false,
      headers: const {'Cache-Control': 'no-cache'},
    );
    final pricing = JsonParser.asMap(map['pricing']);
    final rawTax = pricing['taxRate'];
    final rawService = pricing['serviceChargeRate'];
    _taxRate = rawTax is num && rawTax >= 0 ? rawTax.toDouble() : 0;
    _serviceChargeRate =
        rawService is num && rawService >= 0 ? rawService.toDouble() : 0;
  }

  // ORDER SETTINGS (hanya dine_in / takeaway & qris / cash)

  void setOrderType(String value) {
    final normalized = value.toLowerCase();
    if (normalized.contains('take')) {
      _orderType = 'Take Away';
    } else {
      _orderType = 'Dine-in';
    }
  }

  void setTableNumber(String value) {
    _tableNumber = value;
  }

  void setPaymentMethod(String value) {
    final normalized = value.toLowerCase();
    if (normalized.contains('kasir') || normalized.contains('cash')) {
      _paymentMethod = 'Bayar di Kasir';
    } else if (normalized.contains('demo')) {
      _paymentMethod = 'QRIS Demo';
    } else {
      _paymentMethod = 'QRIS';
    }
  }

  void setKitchenNote(String value) {
    _kitchenNote = value;
  }

  String get backendOrderType =>
      _orderType == 'Take Away' ? 'takeaway' : 'dine_in';

  String get backendPaymentMethod {
    if (_paymentMethod == 'Bayar di Kasir') return 'cash';
    if (_paymentMethod == 'QRIS Demo') return 'qris_demo';
    return 'qris';
  }

  // CART ACTIONS

  /// Total jumlah porsi untuk satu [menuItemId] di seluruh baris keranjang
  /// (termasuk variasi gula/suhu berbeda dari menu yang sama).
  int quantityInCartForMenu(String menuItemId, {CartItem? exclude}) {
    final target = menuItemId.trim();
    if (target.isEmpty) return 0;
    var total = 0;
    for (final ci in _cart) {
      if (identical(ci, exclude)) continue;
      if (ci.menuItemId?.trim() == target) {
        total += ci.quantity;
      }
    }
    return total;
  }

  /// Menyelaraskan batas stok (`maxStock`) setiap item keranjang dengan data
  /// katalog terbaru dari PostgreSQL (`GET /api/customer/menus`).
  void syncCartWithMenus(List<Menu> menus) {
    final byId = <String, Menu>{
      for (final menu in menus)
        if (menu.id.trim().isNotEmpty) menu.id.trim(): menu,
    };
    for (final ci in _cart) {
      if (ci.isPromo) continue;
      final id = ci.menuItemId?.trim() ?? '';
      if (id.isEmpty) continue;
      final latest = byId[id];
      if (latest == null) {
        ci.maxStock = 0;
      } else {
        ci.maxStock = latest.isAvailable ? latest.stock : 0;
      }
    }
  }

  /// Memvalidasi seluruh item reguler di keranjang terhadap stok terbaru.
  /// Mengembalikan pesan error pertama bila ada item habis / melebihi stok.
  String? validateCartStockAgainst(List<Menu> menus) {
    syncCartWithMenus(menus);
    final byId = <String, Menu>{
      for (final menu in menus)
        if (menu.id.trim().isNotEmpty) menu.id.trim(): menu,
    };
    final totalsByMenuId = <String, int>{};
    final nameByMenuId = <String, String>{};
    for (final ci in _cart) {
      if (ci.isPromo) continue;
      final id = ci.menuItemId?.trim() ?? '';
      if (id.isEmpty) continue;
      totalsByMenuId[id] = (totalsByMenuId[id] ?? 0) + ci.quantity;
      nameByMenuId[id] = ci.menuName;
    }

    for (final entry in totalsByMenuId.entries) {
      final menu = byId[entry.key];
      final name = menu?.name ?? nameByMenuId[entry.key] ?? 'Menu';
      if (menu == null || !menu.isAvailable || menu.stock <= 0) {
        return 'Stok $name sedang habis. Hapus dari keranjang untuk melanjutkan.';
      }
      if (entry.value > menu.stock) {
        return 'Stok $name tersisa ${menu.stock} porsi. Sesuaikan jumlah di keranjang.';
      }
    }
    return null;
  }

  void addItem(CartItem item) {
    if (item.quantity <= 0) return;

    final menuId = item.menuItemId?.trim() ?? '';
    final existingIndex = _cart.indexWhere(
      (existing) => existing.hasSameConfiguration(item),
    );

    if (existingIndex != -1) {
      final existing = _cart[existingIndex];
      if (item.maxStock != null) {
        existing.maxStock = item.maxStock;
      }
      final effectiveMax = existing.maxStock;
      if (effectiveMax != null) {
        final otherQty = menuId.isNotEmpty
            ? quantityInCartForMenu(menuId, exclude: existing)
            : 0;
        final allowedForLine = effectiveMax - otherQty;
        if (allowedForLine <= 0) return;
        final nextQty = existing.quantity + item.quantity;
        existing.quantity = nextQty > allowedForLine ? allowedForLine : nextQty;
      } else {
        existing.quantity = existing.quantity + item.quantity;
      }
      return;
    }

    if (item.maxStock != null) {
      final otherQty = menuId.isNotEmpty ? quantityInCartForMenu(menuId) : 0;
      final allowed = item.maxStock! - otherQty;
      if (allowed <= 0) return;
      if (item.quantity > allowed) {
        item.quantity = allowed;
      }
    }
    _cart.add(item);
  }

  void removeItem(CartItem item) {
    _cart.remove(item);
  }

  void updateQuantity(CartItem item, int quantity) {
    if (quantity <= 0) {
      _cart.remove(item);
      return;
    }
    if (item.maxStock != null) {
      final menuId = item.menuItemId?.trim() ?? '';
      final otherQty = menuId.isNotEmpty
          ? quantityInCartForMenu(menuId, exclude: item)
          : 0;
      final allowed = item.maxStock! - otherQty;
      if (allowed <= 0) {
        _cart.remove(item);
        return;
      }
      item.quantity = quantity > allowed ? allowed : quantity;
      return;
    }
    item.quantity = quantity;
  }

  void updateItemNote(CartItem item, String note) {
    item.note = note;
  }

  void clearCart() {
    _cart.clear();
  }

  // ORDER QUERIES

  Order? getOrderById(String id) {
    for (final order in _orders) {
      if (order.id == id || order.orderNumber == id) return order;
    }
    return null;
  }

  List<Order> getOrdersByStatus(String status) {
    return _orders.where((order) => order.status == status).toList();
  }

  int getOrderCountByStatus(String status) {
    return _orders.where((order) => order.status == status).length;
  }

  void upsertOrder(Order order) {
    final index = _orders.indexWhere((o) => o.id == order.id);
    if (index == -1) {
      _orders.insert(0, order);
    } else {
      _orders[index] = order;
    }
  }

  // BACKEND API CALLS

  /// POST /api/customer/orders
  /// Mengirim `menuItemId` / `promoId` dan `quantity` saja; harga, pajak,
  /// diskon, dan stok dihitung sepenuhnya oleh backend.
  Future<Order> checkoutRemote({
    String? addressId,
    required String idempotencyKey,
  }) async {
    if (_cart.isEmpty) {
      throw const ApiException(
        type: ApiErrorType.http,
        statusCode: 400,
        message: 'Keranjang masih kosong.',
      );
    }

    final itemsPayload = <Map<String, dynamic>>[];
    final promosPayload = <Map<String, dynamic>>[];

    for (final ci in _cart) {
      if (ci.isPromo) {
        promosPayload.add({
          'promoId': ci.promoId,
          'quantity': ci.quantity,
          'notes': ci.buildBackendNotes(),
        });
      } else {
        final menuId = ci.menuItemId?.trim() ?? '';
        if (menuId.isEmpty) {
          throw const ApiException(
            type: ApiErrorType.http,
            statusCode: 400,
            message:
                'Item keranjang tidak memiliki ID menu valid. Silakan pilih menu ulang dari katalog.',
          );
        }
        itemsPayload.add({
          'menuItemId': menuId,
          'quantity': ci.quantity,
          'notes': ci.buildBackendNotes(),
        });
      }
    }

    final body = <String, dynamic>{
      'orderType': backendOrderType,
      'paymentMethod': backendPaymentMethod,
      if (backendOrderType == 'dine_in' && _tableNumber.trim().isNotEmpty)
        'tableNumber': _tableNumber.trim(),
      if (addressId != null && addressId.trim().isNotEmpty)
        'addressId': addressId.trim(),
      'notes': _kitchenNote.trim(),
      'items': itemsPayload,
      'promos': promosPayload,
    };

    final raw = await _client.post(
      '/api/customer/orders',
      body: body,
      authenticated: true,
      headers: {'Idempotency-Key': idempotencyKey},
      // Checkout QRIS memanggil Midtrans Sandbox Core API di Phase 2
      // (charge 15s + rekonsiliasi 15s), sehingga perlu timeout 35 detik.
      timeout: const Duration(seconds: 35),
    );
    final map = JsonParser.asMap(raw);
    final order = Order.fromBackendJson(JsonParser.asMap(map['order']));

    upsertOrder(order);
    _cart.clear();
    _kitchenNote = '';
    return order;
  }

  /// GET /api/customer/orders
  Future<List<Order>> fetchOrders() async {
    final map = await _client.getMap(
      '/api/customer/orders',
      authenticated: true,
    );
    final rawList = JsonParser.asList(map['orders']);
    final parsed = rawList
        .map((e) => Order.fromBackendJson(JsonParser.asMap(e)))
        .toList();
    _orders
      ..clear()
      ..addAll(parsed);
    return List.unmodifiable(_orders);
  }

  /// GET /api/customer/orders/:id
  Future<Order> fetchOrderDetail(String orderId) async {
    final map = await _client.getMap(
      '/api/customer/orders/$orderId',
      authenticated: true,
    );
    final order = Order.fromBackendJson(JsonParser.asMap(map['order']));
    upsertOrder(order);
    return order;
  }

  /// POST /api/customer/orders/:id/cancel
  Future<Order> cancelOrderRemote(String orderId) async {
    final raw = await _client.post(
      '/api/customer/orders/$orderId/cancel',
      authenticated: true,
    );
    final map = JsonParser.asMap(raw);
    final order = Order.fromBackendJson(JsonParser.asMap(map['order']));
    upsertOrder(order);
    return order;
  }

  /// POST /api/customer/orders/:id/simulate-qris-demo-payment
  /// Hanya memvalidasi dan mengubah status lunas di sisi backend (PostgreSQL).
  Future<Order> simulateQrisDemoPaymentRemote(String orderId) async {
    final raw = await _client.post(
      '/api/customer/orders/$orderId/simulate-qris-demo-payment',
      authenticated: true,
    );
    final map = JsonParser.asMap(raw);
    final order = Order.fromBackendJson(JsonParser.asMap(map['order']));
    upsertOrder(order);
    return order;
  }

  void reset() {
    _cart.clear();
    _orders.clear();
    _orderType = 'Dine-in';
    _tableNumber = 'Meja 05';
    _paymentMethod = 'QRIS Demo';
    _kitchenNote = '';
    _taxRate = 0;
    _serviceChargeRate = 0;
  }
}
