import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/core/network/api_exception.dart';
import 'package:mobile_user/features/orders/models/cart_item.dart';
import 'package:mobile_user/features/orders/repositories/order_repository.dart';

import '../../core/mock_backend.dart';

void main() {
  CartItem createItem({int quantity = 1}) {
    return CartItem(
      menuItemId: 'menu-1',
      menuName: 'Kopi Susu Wong Kito',
      menuImage: 'assets/images/kopi.png',
      price: 18000,
      sugarLevel: 'Normal (100%)',
      extraShot: false,
      temperature: 'Ice (Dingin)',
      quantity: quantity,
    );
  }

  group('OrderRepository', () {
    test('menambahkan item ke keranjang', () {
      final repository = OrderRepository();
      repository.addItem(createItem());

      expect(repository.cart.length, 1);
    });

    test('menghitung total keranjang', () {
      final repository = OrderRepository();
      repository.addItem(createItem(quantity: 2));

      expect(repository.cartTotal, 36000);
      expect(repository.cartQuantity, 2);
    });

    test('mengubah kuantitas item', () {
      final repository = OrderRepository();
      final item = createItem();
      repository.addItem(item);
      repository.updateQuantity(item, 3);

      expect(repository.cartQuantity, 3);
      expect(repository.cartTotal, 54000);
    });

    test('menghapus item dari keranjang', () {
      final repository = OrderRepository();
      final item = createItem();
      repository.addItem(item);
      repository.removeItem(item);

      expect(repository.cart, isEmpty);
    });

    test('checkoutRemote mengirim ke backend dan mengosongkan keranjang',
        () async {
      final mock = MockBackendHelper.createClient((_) async =>
          MockBackendHelper.jsonResponse(
            {
              'order': MockBackendHelper.sampleOrderJson(
                id: 'ord-101',
                orderNumber: 'WK-101',
                total: 36000,
              ),
            },
            statusCode: 201,
          ));
      final repository = OrderRepository(apiClient: mock.client);
      repository.addItem(createItem(quantity: 2));

      final order = await repository.checkoutRemote(idempotencyKey: 'key-1');

      expect(order.orderNumber, 'WK-101');
      expect(order.price, 36000);
      expect(repository.orders.length, 1);
      expect(repository.cart, isEmpty);
    });

    test('checkoutRemote menolak jika keranjang kosong', () async {
      final repository = OrderRepository();
      await expectLater(
        repository.checkoutRemote(idempotencyKey: 'key-empty'),
        throwsA(isA<ApiException>()),
      );
      expect(repository.orders, isEmpty);
    });
  });
}
