import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/features/orders/models/cart_item.dart';
import 'package:mobile_user/features/orders/repositories/order_repository.dart';
import 'package:mobile_user/features/orders/viewmodels/order_viewmodel.dart';
import 'package:mobile_user/features/orders/views/checkout_screen.dart';
import 'package:mobile_user/features/orders/views/payment_screen.dart';

import '../core/mock_backend.dart';

CartItem _item() {
  return CartItem(
    menuItemId: 'menu-1',
    menuName: 'Kopi Susu',
    menuImage: 'assets/images/kopi_susu.png',
    price: 18000,
    sugarLevel: 'Normal (100%)',
    extraShot: false,
    temperature: 'Ice (Dingin)',
    quantity: 1,
  );
}

void main() {
  testWidgets(
    'checkout kosong menampilkan empty state dan tidak membuat pesanan',
    (tester) async {
      final vm = OrderViewModel(OrderRepository());
      expect(vm.cart, isEmpty);

      await tester.pumpWidget(MaterialApp(home: CheckoutScreen(viewModel: vm)));

      expect(find.text('Belum ada yang di-checkout'), findsOneWidget);
      expect(find.textContaining('Buat Pesanan'), findsNothing);
    },
  );

  testWidgets('checkout cash memanggil backend dan membuka layar Bayar di Kasir',
      (tester) async {
    final mock = MockBackendHelper.createClient((req) async {
      if (req.url.path == '/api/customer/orders' && req.method == 'POST') {
        return MockBackendHelper.jsonResponse(
          {
            'order': MockBackendHelper.sampleOrderJson(
              id: 'ord-cash-1',
              orderNumber: 'WK-501',
              paymentMethod: 'cash',
              paymentStatus: 'unpaid',
              total: 18000,
            ),
          },
          statusCode: 201,
        );
      }
      return MockBackendHelper.jsonResponse({
        'order': MockBackendHelper.sampleOrderJson(
          id: 'ord-cash-1',
          orderNumber: 'WK-501',
          paymentMethod: 'cash',
          paymentStatus: 'unpaid',
          total: 18000,
        ),
      });
    });

    final vm = OrderViewModel(OrderRepository(apiClient: mock.client));
    vm.setPaymentMethod('Bayar di Kasir');
    vm.setKitchenNote('Tanpa sambal');
    vm.addItem(_item());

    await tester.pumpWidget(MaterialApp(home: CheckoutScreen(viewModel: vm)));

    final submit = find.textContaining('Buat Pesanan');
    expect(submit, findsOneWidget);

    // Ketuk dua kali untuk memastikan _isSubmitting mencegah checkout duplikat.
    await tester.tap(submit);
    await tester.tap(submit, warnIfMissed: false);
    // Gunakan pump terkontrol karena tombol di belakang dialog menampilkan
    // CircularProgressIndicator selama _isSubmitting == true.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Buat Pesanan?'), findsOneWidget);
    await tester.tap(find.text('Konfirmasi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(vm.orders.length, 1);
    expect(vm.cart, isEmpty);
    expect(find.byType(PaymentCodeScreen), findsOneWidget);
    expect(find.text('Bayar di Kasir'), findsOneWidget);
  });

  testWidgets('checkout QRIS memanggil backend dan membuka Pembayaran QRIS',
      (tester) async {
    final mock = MockBackendHelper.createClient((req) async {
      if (req.url.path == '/api/customer/orders' && req.method == 'POST') {
        return MockBackendHelper.jsonResponse(
          {
            'order': MockBackendHelper.sampleOrderJson(
              id: 'ord-qris-1',
              orderNumber: 'WK-502',
              paymentMethod: 'qris',
              paymentStatus: 'unpaid',
              qrImageUrl: null,
              qrString: '000201010212MOCKQRIS',
              total: 18000,
            ),
          },
          statusCode: 201,
        );
      }
      return MockBackendHelper.jsonResponse({
        'order': MockBackendHelper.sampleOrderJson(
          id: 'ord-qris-1',
          orderNumber: 'WK-502',
          paymentMethod: 'qris',
          paymentStatus: 'unpaid',
          qrImageUrl: null,
          qrString: '000201010212MOCKQRIS',
          total: 18000,
        ),
      });
    });

    final vm = OrderViewModel(OrderRepository(apiClient: mock.client));
    vm.setPaymentMethod('QRIS');
    vm.addItem(_item());

    await tester.pumpWidget(MaterialApp(home: CheckoutScreen(viewModel: vm)));

    await tester.tap(find.textContaining('Buat Pesanan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(PaymentCodeScreen), findsOneWidget);
    expect(find.text('Pembayaran QRIS'), findsOneWidget);
  });
}
