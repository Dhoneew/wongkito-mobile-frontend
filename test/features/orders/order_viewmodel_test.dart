import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/features/orders/models/cart_item.dart';
import 'package:mobile_user/features/orders/repositories/order_repository.dart';
import 'package:mobile_user/features/orders/viewmodels/order_viewmodel.dart';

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

  group('OrderViewModel', () {
    test('menambahkan item ke keranjang', () {
      final viewModel = OrderViewModel(OrderRepository());
      viewModel.addItem(createItem());

      expect(viewModel.cart.length, 1);
      expect(viewModel.cartQuantity, 1);
    });

    test('mengubah kuantitas item', () {
      final viewModel = OrderViewModel(OrderRepository());
      final item = createItem();
      viewModel.addItem(item);

      viewModel.updateQuantity(item, 3);

      expect(viewModel.cartQuantity, 3);
      expect(viewModel.cartTotal, 54000);
    });

    test('menghapus item dari keranjang', () {
      final viewModel = OrderViewModel(OrderRepository());
      final item = createItem();
      viewModel.addItem(item);

      viewModel.removeItem(item);

      expect(viewModel.cart, isEmpty);
    });

    test('submitCheckout menyimpan pesanan dan mengosongkan keranjang',
        () async {
      final mock = MockBackendHelper.createClient((_) async =>
          MockBackendHelper.jsonResponse(
            {'order': MockBackendHelper.sampleOrderJson(total: 36000)},
            statusCode: 201,
          ));
      final viewModel = OrderViewModel(OrderRepository(apiClient: mock.client));
      viewModel.addItem(createItem(quantity: 2));

      final order = await viewModel.submitCheckout();

      expect(order, isNotNull);
      expect(viewModel.orders.length, 1);
      expect(viewModel.orders.first.price, 36000);
      expect(viewModel.cart, isEmpty);
    });

    test('memberitahu listener ketika data berubah', () {
      final viewModel = OrderViewModel(OrderRepository());
      var notified = false;

      viewModel.addListener(() {
        notified = true;
      });

      viewModel.addItem(createItem());

      expect(notified, isTrue);
    });
  });
}
