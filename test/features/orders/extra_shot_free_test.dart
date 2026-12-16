import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/features/menu/viewmodels/menu_detail_viewmodel.dart';
import 'package:mobile_user/features/orders/models/cart_item.dart';
import 'package:mobile_user/features/orders/repositories/order_repository.dart';
import 'package:mobile_user/features/orders/viewmodels/order_viewmodel.dart';

import '../../core/mock_backend.dart';

CartItem _coffee({
  String id = 'menu-kopi-1',
  String name = 'Kopi Susu Wong Kito Aren',
  int price = 18000,
  bool extraShot = false,
  int quantity = 1,
  String note = '',
}) {
  return CartItem(
    menuItemId: id,
    menuName: name,
    menuImage: '',
    price: price,
    sugarLevel: 'Normal (100%)',
    extraShot: extraShot,
    temperature: 'Ice (Dingin)',
    quantity: quantity,
    note: note,
  );
}

void main() {
  group('Extra Shot Gratis (Rp0)', () {
    test('1. Kopi Rp18.000 tanpa Extra Shot menghasilkan subtotal Rp18.000',
        () {
      final detailVm = MenuDetailViewModel(basePrice: 18000);
      detailVm.selectExtraShot(false);
      detailVm.increaseQuantity();

      expect(detailVm.unitPrice, 18000);
      expect(detailVm.subtotal, 18000);

      final item = _coffee(extraShot: false, quantity: 1);
      expect(item.subtotal, 18000);
      expect(item.buildBackendNotes(), isNot(contains('Extra Shot')));
    });

    test(
        '2. Kopi Rp18.000 dengan Extra Shot tetap Rp18.000 dan catatan memuat Extra Shot',
        () {
      final detailVm = MenuDetailViewModel(basePrice: 18000);
      detailVm.selectExtraShot(true);
      detailVm.increaseQuantity();

      expect(detailVm.unitPrice, 18000);
      expect(detailVm.subtotal, 18000);

      final item = _coffee(extraShot: true, quantity: 1);
      expect(item.subtotal, 18000);
      expect(item.buildBackendNotes(), contains('Extra Shot'));
    });

    test('3. Kopi Rp18.000 x 2 dengan Extra Shot menghasilkan Rp36.000', () {
      final detailVm = MenuDetailViewModel(basePrice: 18000);
      detailVm.selectExtraShot(true);
      detailVm.increaseQuantity();
      detailVm.increaseQuantity();

      expect(detailVm.unitPrice, 18000);
      expect(detailVm.subtotal, 36000);

      final item = _coffee(extraShot: true, quantity: 2);
      expect(item.subtotal, 36000);
    });

    test(
        '4. Kopi Rp18.000 (Extra Shot) + minuman Rp12.000 menghasilkan Rp30.000 '
        'dan sinkron saat checkout', () async {
      Map<String, dynamic>? sentBody;
      final mock = MockBackendHelper.createClient((req) async {
        expect(req.url.path, '/api/customer/orders');
        sentBody = jsonDecode(req.body) as Map<String, dynamic>;
        return MockBackendHelper.jsonResponse(
          {
            'order': MockBackendHelper.sampleOrderJson(
              id: 'ord-extra-shot-free',
              paymentMethod: 'qris_demo',
              total: 30000,
            ),
          },
          statusCode: 201,
        );
      });

      final vm = OrderViewModel(OrderRepository(apiClient: mock.client));
      vm.setPaymentMethod('QRIS Demo');
      vm.addItem(_coffee(extraShot: true, quantity: 1));
      vm.addItem(
        _coffee(
          id: 'menu-teh-1',
          name: 'Es Teh Manis',
          price: 12000,
          extraShot: false,
          quantity: 1,
        ),
      );

      expect(vm.cartTotal, 30000);

      final order = await vm.submitCheckout();

      expect(order, isNotNull);
      expect(order!.price, 30000);
      expect(order.payment?.amount, 30000);

      final sentItems = sentBody?['items'] as List<dynamic>;
      expect(sentItems, hasLength(2));
      expect(sentItems[0]['menuItemId'], 'menu-kopi-1');
      expect(sentItems[0]['notes'], contains('Extra Shot'));
      expect(sentItems[0].containsKey('price'), isFalse);
      expect(sentItems[1]['menuItemId'], 'menu-teh-1');
      expect(sentItems[1]['notes'], isNot(contains('Extra Shot')));
    });
  });
}
