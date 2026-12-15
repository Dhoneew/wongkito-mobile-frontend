import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/features/orders/models/cart_item.dart';
import 'package:mobile_user/features/orders/repositories/order_repository.dart';
import 'package:mobile_user/features/orders/viewmodels/order_viewmodel.dart';

import '../../core/mock_backend.dart';

void main() {
  group('Stage 4 & 7: Checkout, Promo, QRIS, dan Pay at Cashier', () {
    test('checkout QRIS mengirim menuItemId, promoId, dan Idempotency-Key',
        () async {
      Map<String, dynamic>? sentBody;
      String? sentIdemp;

      final mock = MockBackendHelper.createClient((req) async {
        expect(req.url.path, '/api/customer/orders');
        sentIdemp = req.headers['Idempotency-Key'];
        sentBody = jsonDecode(req.body) as Map<String, dynamic>;
        return MockBackendHelper.jsonResponse(
          {
            'order': MockBackendHelper.sampleOrderJson(
              id: 'ord-qris',
              paymentMethod: 'qris',
              total: 43000,
              qrImageUrl: 'https://api.sandbox.midtrans.com/v2/qris/abc/qr-code',
              qrString: '000201010212REALQR',
            ),
          },
          statusCode: 201,
        );
      });

      final vm = OrderViewModel(OrderRepository(apiClient: mock.client));
      vm.setOrderType('Dine-in');
      vm.setTableNumber('Meja 03');
      vm.setPaymentMethod('QRIS');
      vm.setKitchenNote('Tidak pakai sedotan');
      vm.addItem(
        CartItem(
          menuItemId: 'menu-1',
          menuName: 'Kopi Susu',
          menuImage: '',
          price: 18000,
          sugarLevel: 'Normal',
          extraShot: false,
          temperature: 'Ice',
          quantity: 1,
        ),
      );
      vm.addItem(
        CartItem(
          promoId: 'promo-1',
          menuName: 'Paket Hemat',
          menuImage: '',
          price: 25000,
          sugarLevel: '-',
          extraShot: false,
          temperature: '-',
          quantity: 1,
        ),
      );

      final order = await vm.submitCheckout();

      expect(order, isNotNull);
      expect(sentIdemp, isNotNull);
      expect(sentBody?['orderType'], 'dine_in');
      expect(sentBody?['paymentMethod'], 'qris');
      expect(sentBody?['tableNumber'], 'Meja 03');
      expect((sentBody?['items'] as List).single['menuItemId'], 'menu-1');
      expect((sentBody?['promos'] as List).single['promoId'], 'promo-1');
      // Harga tidak dikirim ke backend (backend adalah sumber kebenaran).
      expect((sentBody?['items'] as List).single.containsKey('price'), isFalse);
      expect(order!.payment?.qrImageUrl, contains('sandbox.midtrans.com'));
      expect(order.payment?.qrString, '000201010212REALQR');
    });

    test('checkout Take Away + Cash tidak mengirim tableNumber', () async {
      Map<String, dynamic>? sentBody;
      final mock = MockBackendHelper.createClient((req) async {
        sentBody = jsonDecode(req.body) as Map<String, dynamic>;
        return MockBackendHelper.jsonResponse(
          {
            'order': MockBackendHelper.sampleOrderJson(
              id: 'ord-cash',
              orderType: 'takeaway',
              paymentMethod: 'cash',
              remainingSeconds: 1800,
            ),
          },
          statusCode: 201,
        );
      });

      final vm = OrderViewModel(OrderRepository(apiClient: mock.client));
      vm.setOrderType('Take Away');
      vm.setPaymentMethod('Bayar di Kasir');
      vm.addItem(
        CartItem(
          menuItemId: 'menu-1',
          menuName: 'Kopi Susu',
          menuImage: '',
          price: 18000,
          sugarLevel: '-',
          extraShot: false,
          temperature: '-',
          quantity: 1,
        ),
      );

      final order = await vm.submitCheckout();

      expect(order?.payment?.isCash, isTrue);
      expect(order?.payment?.remainingSeconds, 1800);
      expect(sentBody?['orderType'], 'takeaway');
      expect(sentBody?['paymentMethod'], 'cash');
      expect(sentBody?.containsKey('tableNumber'), isFalse);
    });

    test('checkout gagal 409 stok habis menjaga keranjang tetap utuh', () async {
      final mock = MockBackendHelper.createClient(
        (_) async => MockBackendHelper.jsonResponse(
          {'error': 'Stok Kopi Susu tinggal 1 porsi.'},
          statusCode: 409,
        ),
      );

      final vm = OrderViewModel(OrderRepository(apiClient: mock.client));
      vm.addItem(
        CartItem(
          menuItemId: 'menu-1',
          menuName: 'Kopi Susu',
          menuImage: '',
          price: 18000,
          sugarLevel: '-',
          extraShot: false,
          temperature: '-',
          quantity: 3,
        ),
      );

      final order = await vm.submitCheckout();

      expect(order, isNull);
      expect(vm.errorMessage, 'Stok Kopi Susu tinggal 1 porsi.');
      expect(vm.cart, hasLength(1));
    });
  });
}
