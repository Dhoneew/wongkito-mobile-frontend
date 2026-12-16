import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/core/network/app_services.dart';
import 'package:mobile_user/data/order_store.dart';
import 'package:mobile_user/features/menu/models/menu_customization.dart';
import 'package:mobile_user/features/menu/views/menu_detail_screen.dart';
import 'package:mobile_user/features/orders/models/cart_item.dart';
import 'package:mobile_user/features/orders/repositories/order_repository.dart';
import 'package:mobile_user/features/orders/viewmodels/order_viewmodel.dart';
import 'package:mobile_user/features/orders/views/cart_screen.dart';

import '../core/mock_backend.dart';

Future<void> _scrollAndTap(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    OrderStore.instance.viewModel.reset();
  });

  tearDown(() {
    OrderStore.instance.viewModel.reset();
    AppServices.reset();
  });

  testWidgets(
    'TEST 1: Pempek Panggang Lenggang tidak menampilkan opsi minuman dan hanya menampilkan opsi makanan',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MaterialApp(
          home: MenuDetailScreen(
            menuName: 'Pempek Panggang Lenggang',
            menuPrice: 'Rp22.000',
            menuImage: '',
            categoryId: 'signature',
            productType: 'food',
            customizationGroups: MenuCustomizationGroup.defaultFoodGroups,
            stock: 32,
            isAvailable: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Pastikan opsi minuman TIDAK PERNAH muncul
      expect(find.textContaining('Level Gula'), findsNothing);
      expect(find.textContaining('Extra Shot'), findsNothing);
      expect(find.textContaining('Suhu Penyajian'), findsNothing);
      expect(find.text('Ice (Dingin)'), findsNothing);
      expect(find.text('Hot (Panas)'), findsNothing);

      // Pastikan opsi makanan muncul
      expect(find.text('1. Tingkat Pedas'), findsOneWidget);
      expect(find.text('Tidak Pedas'), findsOneWidget);
      expect(find.text('Sedang'), findsOneWidget);
      expect(find.text('Pedas'), findsOneWidget);
      expect(find.text('Catatan Pesanan'), findsOneWidget);

      // Validasi opsi wajib makanan
      await _scrollAndTap(tester, find.byIcon(Icons.add));
      await _scrollAndTap(tester, find.text('Tambah ke Keranjang'));
      expect(
        find.text('Pilih tingkat pedas untuk melanjutkan.'),
        findsOneWidget,
      );
      expect(OrderStore.instance.cart, isEmpty);

      // Pilih Tingkat Pedas lalu tambah ke keranjang
      await _scrollAndTap(tester, find.text('Pedas'));
      await _scrollAndTap(tester, find.text('Tambah ke Keranjang'));
      expect(OrderStore.instance.cart, hasLength(1));
      expect(
        OrderStore.instance.cart.first.selectedOptions['Tingkat Pedas'],
        'Pedas',
      );
      expect(OrderStore.instance.cart.first.sugarLevel, '-');
      expect(OrderStore.instance.cart.first.temperature, '-');
    },
  );

  testWidgets(
    'TEST 2: Kopi Susu Wong Kito Aren mempertahankan konfigurasi minuman lengkap',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MaterialApp(
          home: MenuDetailScreen(
            menuName: 'Kopi Susu Wong Kito Aren',
            menuPrice: 'Rp18.000',
            menuImage: '',
            categoryId: 'signature',
            productType: 'beverage',
            customizationGroups: MenuCustomizationGroup.defaultCoffeeGroups,
            stock: 100,
            isAvailable: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1. Level Gula'), findsOneWidget);
      expect(find.text('2. Extra Shot Espresso'), findsOneWidget);
      expect(find.text('3. Suhu Penyajian'), findsOneWidget);
      expect(find.textContaining('Tingkat Pedas'), findsNothing);

      await _scrollAndTap(tester, find.text('Less Sugar (50%)'));
      await _scrollAndTap(tester, find.text('Extra Shot'));
      await _scrollAndTap(tester, find.text('Ice (Dingin)'));
      await _scrollAndTap(tester, find.byIcon(Icons.add));
      await _scrollAndTap(tester, find.text('Tambah ke Keranjang'));

      expect(OrderStore.instance.cart, hasLength(1));
      final item = OrderStore.instance.cart.first;
      expect(item.sugarLevel, 'Less Sugar (50%)');
      expect(item.extraShot, isTrue);
      expect(item.temperature, 'Ice (Dingin)');
    },
  );

  testWidgets(
    'TEST 3: Produk tanpa customization (cemilan) langsung bisa dipesan',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MaterialApp(
          home: MenuDetailScreen(
            menuItemId: 'm-pisang',
            menuName: 'Pisang Goreng Keju Aren',
            menuPrice: 'Rp15.000',
            menuImage: '',
            categoryId: 'cemilan',
            productType: 'food',
            customizationGroups: [],
            stock: 65,
            isAvailable: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Level Gula'), findsNothing);
      expect(find.textContaining('Tingkat Pedas'), findsNothing);
      expect(find.text('Tanpa kustomisasi tambahan'), findsOneWidget);

      await _scrollAndTap(tester, find.byIcon(Icons.add));
      await _scrollAndTap(tester, find.text('Tambah ke Keranjang'));

      expect(OrderStore.instance.cart, hasLength(1));
      expect(OrderStore.instance.cart.first.menuName, 'Pisang Goreng Keju Aren');
      expect(OrderStore.instance.cart.first.subtotal, 15000);
    },
  );

  testWidgets(
    'TEST 4: Makanan dengan opsi tambahan berbayar menghitung harga tambahan & membedakan item di keranjang',
    (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      const customGroups = [
        MenuCustomizationGroup.spiceLevelGroup,
        MenuCustomizationGroup(
          id: 'topping',
          title: 'Tambahan Topping',
          required: false,
          allowMultiple: true,
          options: [
            MenuCustomizationOption(
              id: 'telur',
              label: 'Telur Mata Sapi',
              extraPrice: 4000,
            ),
            MenuCustomizationOption(
              id: 'kerupuk',
              label: 'Kerupuk Udang',
              extraPrice: 2000,
            ),
          ],
        ),
      ];

      await tester.pumpWidget(
        const MaterialApp(
          home: MenuDetailScreen(
            menuItemId: 'm-nasgor',
            menuName: 'Nasi Goreng Kampung Wong Kito',
            menuPrice: 'Rp24.000',
            menuImage: '',
            categoryId: 'makanan',
            productType: 'food',
            customizationGroups: customGroups,
            stock: 40,
            isAvailable: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('+Rp4.000'), findsOneWidget);
      expect(find.text('+Rp2.000'), findsOneWidget);

      // Pesanan 1: Sedang + Telur (+Rp4.000) -> Rp28.000
      await _scrollAndTap(tester, find.text('Sedang'));
      await _scrollAndTap(tester, find.text('Telur Mata Sapi'));
      await _scrollAndTap(tester, find.byIcon(Icons.add));
      expect(find.text('Rp28.000'), findsWidgets);
      await _scrollAndTap(tester, find.text('Tambah ke Keranjang'));

      // Pesanan 2: Pedas tanpa topping -> Rp24.000 (harus jadi baris terpisah)
      await _scrollAndTap(tester, find.text('Pedas'));
      await _scrollAndTap(tester, find.text('Telur Mata Sapi')); // uncheck
      await _scrollAndTap(tester, find.text('Tambah ke Keranjang'));

      expect(OrderStore.instance.cart, hasLength(2));
      expect(OrderStore.instance.cart[0].unitPrice, 28000);
      expect(OrderStore.instance.cart[1].unitPrice, 24000);
      expect(OrderStore.instance.viewModel.cartTotal, 52000);

      // Pastikan CartScreen menampilkan ringkasan makanan (bukan "-, -")
      await tester.pumpWidget(const MaterialApp(home: CartScreen()));
      await tester.pumpAndSettle();
      expect(find.textContaining('Tingkat Pedas: Sedang'), findsOneWidget);
      expect(find.text('-, -'), findsNothing);
    },
  );

  test(
    'TEST 5: Checkout makanan & minuman mengirim payload notes valid ke POST /api/customer/orders',
    () async {
      Map<String, dynamic>? capturedBody;
      final mock = MockBackendHelper.createClient((req) async {
        if (req.url.path == '/api/customer/orders' && req.method == 'POST') {
          capturedBody = jsonDecode(req.body) as Map<String, dynamic>;
          return MockBackendHelper.jsonResponse({
            'order': MockBackendHelper.sampleOrderJson(
              id: 'ord-food-bev',
              orderNumber: 'WKM-101',
              status: 'pending',
              paymentStatus: 'unpaid',
              paymentMethod: 'cash',
              total: 40000,
            ),
          }, statusCode: 201);
        }
        return MockBackendHelper.jsonResponse({'error': 'not found'},
            statusCode: 404);
      });

      final repo = OrderRepository(apiClient: mock.client);
      final vm = OrderViewModel(repo);
      vm.setPaymentMethod('Bayar di Kasir');

      // Tambah makanan (Pempek) dan minuman (Kopi Aren)
      vm.addItem(
        CartItem(
          menuItemId: 'm-9e5809cc4603',
          menuName: 'Pempek Panggang Lenggang',
          menuImage: '',
          price: 22000,
          selectedOptions: const {'Tingkat Pedas': 'Pedas'},
          quantity: 1,
          note: 'Cuko dipisah',
        ),
      );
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

      final order = await vm.submitCheckout();
      expect(order, isNotNull);
      expect(capturedBody, isNotNull);

      final items = capturedBody!['items'] as List;
      expect(items, hasLength(2));
      expect(items[0]['menuItemId'], 'm-9e5809cc4603');
      expect(items[0]['notes'], 'Tingkat Pedas: Pedas, Cuko dipisah');
      expect(items[1]['menuItemId'], 'm-76fa418893b5');
      expect(
        items[1]['notes'],
        'Ice (Dingin), Gula: Less Sugar (50%), Extra Shot',
      );
    },
  );
}
