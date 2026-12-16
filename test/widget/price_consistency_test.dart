import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/core/network/app_services.dart';
import 'package:mobile_user/data/order_store.dart';
import 'package:mobile_user/features/orders/models/cart_item.dart';
import 'package:mobile_user/features/orders/models/order.dart';
import 'package:mobile_user/features/orders/repositories/order_repository.dart';
import 'package:mobile_user/features/orders/viewmodels/order_viewmodel.dart';
import 'package:mobile_user/features/orders/views/cart_screen.dart';
import 'package:mobile_user/features/orders/views/checkout_screen.dart';
import 'package:mobile_user/features/orders/views/order_detail_screen.dart';

import '../core/mock_backend.dart';

void main() {
  setUp(() {
    OrderStore.instance.viewModel.reset();
  });

  tearDown(() {
    OrderStore.instance.viewModel.reset();
    AppServices.reset();
  });

  OrderViewModel createVmWithPricing({
    required double taxRate,
    double serviceChargeRate = 0,
  }) {
    final mock = MockBackendHelper.createClient((req) async {
      if (req.url.path == '/api/customer/pricing-config' &&
          req.method == 'GET') {
        return MockBackendHelper.jsonResponse({
          'pricing': {
            'taxRate': taxRate,
            'serviceChargeRate': serviceChargeRate,
          },
        });
      }
      return MockBackendHelper.jsonResponse({'error': 'not found'},
          statusCode: 404);
    });
    AppServices.configure(
      apiClient: mock.client,
      tokenStorage: mock.tokenStorage,
    );
    return OrderViewModel(OrderRepository(apiClient: mock.client));
  }

  testWidgets(
    'TEST 1: Pempek Panggang Lenggang Rp22.000 x 1 menampilkan Pajak 10% (Rp2.200) dan Total Rp24.200 di Cart & Checkout',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final vm = createVmWithPricing(taxRate: 10, serviceChargeRate: 0);
      vm.addItem(
        CartItem(
          menuItemId: 'm-9e5809cc4603',
          menuName: 'Pempek Panggang Lenggang',
          menuImage: '',
          price: 22000,
          selectedOptions: const {'Tingkat Pedas': 'Sedang'},
          quantity: 1,
        ),
      );

      await tester.pumpWidget(MaterialApp(home: CheckoutScreen(viewModel: vm)));
      await tester.pumpAndSettle();

      expect(find.text('Subtotal'), findsOneWidget);
      expect(find.text('Rp22.000'), findsWidgets);
      expect(find.text('Pajak (10%)'), findsOneWidget);
      expect(find.text('Rp2.200'), findsOneWidget);
      expect(find.text('Biaya Layanan'), findsOneWidget);
      expect(find.text('Rp0'), findsOneWidget);
      expect(find.text('Total Pembayaran'), findsOneWidget);
      expect(find.text('Rp24.200'), findsOneWidget);
      expect(find.text('Buat Pesanan  ·  Rp24.200'), findsOneWidget);

      // Verifikasi CartScreen memakai OrderStore.instance dengan pricing dinamis
      OrderStore.instance.viewModel.addItem(
        CartItem(
          menuItemId: 'm-9e5809cc4603',
          menuName: 'Pempek Panggang Lenggang',
          menuImage: '',
          price: 22000,
          selectedOptions: const {'Tingkat Pedas': 'Sedang'},
          quantity: 1,
        ),
      );
      await tester.pumpWidget(const MaterialApp(home: CartScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Pajak (10%)'), findsOneWidget);
      expect(find.text('Rp2.200'), findsOneWidget);
      expect(find.text('Rp24.200'), findsOneWidget);
    },
  );

  test(
    'TEST 2, 3, 4: Rumus subtotal, pajak dinamis 10%, dan total identik dengan Backend untuk single, multi-menu, dan qty > 1',
    () async {
      final vm = createVmWithPricing(taxRate: 10, serviceChargeRate: 0);
      await vm.loadPricingConfig();

      // TEST 2: Kopi Susu Wong Kito Aren Rp18.000 x 1 dengan customization gratis
      vm.addItem(
        CartItem(
          menuItemId: 'm-76fa418893b5',
          menuName: 'Kopi Susu Wong Kito Aren',
          menuImage: '',
          price: 18000,
          sugarLevel: 'Less Sugar (50%)',
          temperature: 'Ice (Dingin)',
          extraShot: true,
          quantity: 1,
        ),
      );
      expect(vm.cartSubtotal, 18000);
      expect(vm.cartTax, 1800);
      expect(vm.cartGrandTotal, 19800);

      // TEST 3 & 4: Tambah Pempek Rp22.000 x 2 -> Subtotal 62.000, Pajak 6.200, Total 68.200
      vm.addItem(
        CartItem(
          menuItemId: 'm-9e5809cc4603',
          menuName: 'Pempek Panggang Lenggang',
          menuImage: '',
          price: 22000,
          selectedOptions: const {'Tingkat Pedas': 'Pedas'},
          quantity: 2,
        ),
      );
      expect(vm.cartSubtotal, 62000);
      expect(vm.cartTax, 6200);
      expect(vm.cartServiceCharge, 0);
      expect(vm.cartGrandTotal, 68200);
    },
  );

  testWidgets(
    'TEST 5: OrderDetailScreen menampilkan rincian Subtotal, Pajak, dan Total Pesanan dari respons Backend',
    (tester) async {
      final order = Order.fromBackendJson({
        'id': 'ord-ca6872f5afe3',
        'orderNumber': 'WK-20261216-002',
        'status': 'completed',
        'paymentStatus': 'paid',
        'paymentMethod': 'qris_demo',
        'orderType': 'dine_in',
        'tableNumber': 'Meja 05',
        'subtotal': 22000,
        'tax': 2200,
        'discount': 0,
        'total': 24200,
        'createdAt': '2026-12-16T07:38:00.175Z',
        'items': [
          {
            'quantity': 1,
            'notes': 'Tingkat Pedas: Sedang',
            'menuItem': {
              'id': 'm-9e5809cc4603',
              'name': 'Pempek Panggang Lenggang',
              'price': 22000,
              'image': '',
            },
          },
        ],
      });

      OrderStore.instance.viewModel.repository.upsertOrder(order);

      await tester.pumpWidget(
        MaterialApp(home: OrderDetailScreen(orderId: order.id)),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Total Pesanan'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('Subtotal'), findsOneWidget);
      expect(find.text('Rp22.000'), findsWidgets);
      expect(find.text('Pajak'), findsOneWidget);
      expect(find.text('Rp2.200'), findsOneWidget);
      expect(find.text('Total Pesanan'), findsOneWidget);
      expect(find.text('Rp24.200'), findsOneWidget);
    },
  );
}
