import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/features/orders/models/cart_item.dart';
import 'package:mobile_user/features/orders/repositories/order_repository.dart';

import '../../core/mock_backend.dart';

CartItem _item({
  String? menuItemId = 'menu-1',
  String name = 'Kopi Susu',
  String sugar = 'Normal (100%)',
  String temperature = 'Ice (Dingin)',
  bool extraShot = false,
  int quantity = 1,
  String note = '',
}) {
  return CartItem(
    menuItemId: menuItemId,
    menuName: name,
    menuImage: 'assets/images/kopi_susu.png',
    price: 18000,
    sugarLevel: sugar,
    extraShot: extraShot,
    temperature: temperature,
    quantity: quantity,
    note: note,
  );
}

void main() {
  group('Keranjang menggabungkan item identik', () {
    test('menu dan kustomisasi sama digabung kuantitasnya', () {
      final repository = OrderRepository();
      repository.addItem(_item(quantity: 2));
      repository.addItem(_item(quantity: 1));

      expect(repository.cart, hasLength(1));
      expect(repository.cart.single.quantity, 3);
      expect(repository.cartQuantity, 3);
      expect(repository.cartTotal, 54000);
    });

    test('catatan atau kustomisasi berbeda tetap menjadi baris terpisah', () {
      final repository = OrderRepository();
      repository.addItem(_item());
      repository.addItem(_item(sugar: 'Less Sugar (50%)'));
      repository.addItem(_item(note: 'Es sedikit'));

      expect(repository.cart, hasLength(3));
    });

    test('cancelOrderRemote membatalkan pesanan di backend dan memperbarui status',
        () async {
      final mock = MockBackendHelper.createClient((req) async {
        if (req.url.path == '/api/customer/orders' && req.method == 'POST') {
          return MockBackendHelper.jsonResponse(
            {'order': MockBackendHelper.sampleOrderJson(id: 'ord-1')},
            statusCode: 201,
          );
        }
        if (req.url.path == '/api/customer/orders/ord-1/cancel') {
          return MockBackendHelper.jsonResponse({
            'order': MockBackendHelper.sampleOrderJson(
              id: 'ord-1',
              status: 'cancelled',
              paymentTxStatus: 'cancelled',
            ),
          });
        }
        return MockBackendHelper.jsonResponse({'error': 'not found'},
            statusCode: 404);
      });

      final repository = OrderRepository(apiClient: mock.client);
      repository.addItem(_item());
      final created = await repository.checkoutRemote(idempotencyKey: 'k-1');
      final cancelled = await repository.cancelOrderRemote(created.id);

      expect(cancelled.backendStatus, 'cancelled');
      expect(repository.getOrderById('ord-1')?.isCancelled, isTrue);
    });
  });

  group('Reset sesi', () {
    test('reset mengosongkan keranjang, pesanan, dan preferensi', () async {
      final mock = MockBackendHelper.createClient((_) async =>
          MockBackendHelper.jsonResponse(
            {'order': MockBackendHelper.sampleOrderJson()},
            statusCode: 201,
          ));
      final repository = OrderRepository(apiClient: mock.client);
      repository.setOrderType('Take Away');
      repository.setKitchenNote('Tanpa gula');
      repository.setPaymentMethod('Bayar di Kasir');
      repository.addItem(_item());
      await repository.checkoutRemote(idempotencyKey: 'k-reset');

      repository.reset();

      expect(repository.cart, isEmpty);
      expect(repository.orders, isEmpty);
      expect(repository.allOrders, isEmpty);
      expect(repository.orderType, 'Dine-in');
      expect(repository.tableNumber, 'Meja 05');
      expect(repository.paymentMethod, 'QRIS Demo');
      expect(repository.kitchenNote, isEmpty);
    });
  });
}
