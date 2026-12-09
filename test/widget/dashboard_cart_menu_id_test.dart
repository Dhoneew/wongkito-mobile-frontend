import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/core/network/app_services.dart';
import 'package:mobile_user/data/order_store.dart';
import 'package:mobile_user/features/address/viewmodels/address_viewmodel.dart';
import 'package:mobile_user/features/dashboard/repositories/dashboard_repository.dart';
import 'package:mobile_user/features/dashboard/views/dashboard_screen.dart';
import 'package:mobile_user/features/menu/models/menu.dart';
import 'package:mobile_user/features/menu/repositories/menu_repository.dart';
import 'package:mobile_user/features/menu/views/menu_detail_screen.dart';
import 'package:mobile_user/features/notification/viewmodels/notification_viewmodel.dart';
import 'package:mobile_user/features/orders/models/cart_item.dart';

import '../core/mock_backend.dart';

/// Regression tests ensuring real database menu IDs (`m-...`) are preserved
/// end-to-end from Dashboard (Recommendation, Highlight, and AI Recommendation)
/// -> MenuDetailScreen -> Cart (add/update qty/remove) -> Checkout payload.
void main() {
  const kopiTarikId = 'm-358ee725d1b8';
  const kopiSusuId = 'm-kopi-susu-02';
  const aiMenuId = 'm-ai-kopi-tarik-99';

  late List<Map<String, dynamic>> postedOrderPayloads;

  Future<void> configureMockBackend({bool includeAiRecommendation = false}) async {
    postedOrderPayloads = <Map<String, dynamic>>[];

    final mock = MockBackendHelper.createClient((req) async {
      if (req.url.path == '/api/customer/menus' && req.method == 'GET') {
        return MockBackendHelper.jsonResponse({
          'menu': [
            MockBackendHelper.sampleMenuJson(
              id: kopiTarikId,
              name: 'Kopi Tarik Khas Wong Kito',
              price: 15000,
              stock: 20,
              popular: true,
            ),
            MockBackendHelper.sampleMenuJson(
              id: kopiSusuId,
              name: 'Kopi Susu Wong Kito',
              price: 18000,
              stock: 15,
              popular: true,
            ),
          ],
        });
      }
      if (req.url.path == '/api/customer/promos' && req.method == 'GET') {
        return MockBackendHelper.jsonResponse({'promos': []});
      }
      if (req.url.path == '/api/customer/addresses' && req.method == 'GET') {
        return MockBackendHelper.jsonResponse({'addresses': []});
      }
      if (req.url.path == '/api/customer/notifications' && req.method == 'GET') {
        return MockBackendHelper.jsonResponse({'notifications': []});
      }
      if (req.url.path == '/api/customer/recommendations/ai/latest' &&
          req.method == 'GET') {
        if (!includeAiRecommendation) {
          return MockBackendHelper.jsonResponse({'recommendation': null});
        }
        return MockBackendHelper.jsonResponse({
          'recommendation': {
            'id': 'ai-rec-1',
            'source': 'gemini',
            'model': 'gemini-2.5-flash',
            'summary': 'Rekomendasi spesial dari database.',
            'createdAt': '2026-12-09T06:00:00.000Z',
            'recommendations': [
              {
                'menuItemId': aiMenuId,
                'reason': 'Favorit pelanggan dengan aroma kopi tarik khas.',
                'matchLabel': 'Cocok untukmu',
                'menu': {
                  'id': aiMenuId,
                  'name': 'Kopi Tarik Spesial AI',
                  'category': 'kopi',
                  'price': 16000,
                  'description': 'Menu rekomendasi AI dengan ID database nyata.',
                  'image': 'assets/images/kopi_susu.png',
                  'stock': 12,
                  'isAvailable': true,
                },
              },
            ],
          },
        });
      }
      if (req.url.path == '/api/customer/orders' && req.method == 'POST') {
        final decoded = jsonDecode(req.body) as Map<String, dynamic>;
        postedOrderPayloads.add(decoded);
        return MockBackendHelper.jsonResponse(
          {
            'order': MockBackendHelper.sampleOrderJson(
              id: 'ord-menu-id-test',
              orderNumber: 'WK-901',
              paymentMethod: 'qris_demo',
              paymentStatus: 'unpaid',
              total: 30000,
            ),
          },
          statusCode: 201,
        );
      }
      return MockBackendHelper.jsonResponse({'error': 'not found'},
          statusCode: 404);
    });

    AppServices.configure(
      apiClient: mock.client,
      tokenStorage: mock.tokenStorage,
    );
    OrderStore.instance.reset();
    AddressViewModel.shared.reset();
    NotificationViewModel.shared.reset();
  }

  tearDown(() {
    OrderStore.instance.reset();
    AddressViewModel.shared.reset();
    NotificationViewModel.shared.reset();
    AppServices.reset();
  });

  Future<void> completeDetailAndAddToCart(WidgetTester tester) async {
    final detailScrollable = find.descendant(
      of: find.byType(MenuDetailScreen),
      matching: find.byType(Scrollable),
    );

    final sugarFinder = find.text('Normal (100%)');
    await tester.scrollUntilVisible(
      sugarFinder,
      150,
      scrollable: detailScrollable.first,
    );
    await tester.ensureVisible(sugarFinder);
    await tester.tap(sugarFinder);
    await tester.pump();

    final tempFinder = find.text('Ice (Dingin)');
    await tester.scrollUntilVisible(
      tempFinder,
      150,
      scrollable: detailScrollable.first,
    );
    await tester.ensureVisible(tempFinder);
    await tester.tap(tempFinder);
    await tester.pump();

    // MenuDetailViewModel mulai dari quantity = 0 sehingga tombol Tambah ke
    // Keranjang baru aktif setelah pengguna menambah jumlah minimal 1.
    final plusButton = find.descendant(
      of: find.byType(MenuDetailScreen),
      matching: find.byIcon(Icons.add),
    );
    await tester.scrollUntilVisible(
      plusButton,
      150,
      scrollable: detailScrollable.first,
    );
    await tester.ensureVisible(plusButton);
    await tester.tap(plusButton);
    await tester.pump();

    final addButton = find.text('Tambah ke Keranjang');
    await tester.scrollUntilVisible(
      addButton,
      200,
      scrollable: detailScrollable.first,
    );
    await tester.ensureVisible(addButton);
    await tester.tap(addButton);
    await tester.pumpAndSettle();
  }

  test('Menu.fromJson membaca id, menuItemId, dan menu_item_id secara konsisten',
      () {
    final fromId = Menu.fromJson({'id': kopiTarikId, 'name': 'Kopi Tarik'});
    final fromMenuItemId =
        Menu.fromJson({'menuItemId': kopiSusuId, 'name': 'Kopi Susu'});
    final fromSnakeCase =
        Menu.fromJson({'menu_item_id': aiMenuId, 'name': 'Kopi AI'});

    expect(fromId.id, kopiTarikId);
    expect(fromMenuItemId.id, kopiSusuId);
    expect(fromSnakeCase.id, aiMenuId);
  });

  testWidgets(
    'Path A: kartu rekomendasi dashboard membawa menuItemId valid sampai checkout',
    (tester) async {
      await configureMockBackend();
      final dashRepo = DashboardRepository(MenuRepository());

      await tester.pumpWidget(
        MaterialApp(home: DashboardScreen(repository: dashRepo)),
      );
      await tester.pumpAndSettle();

      final cardFinder = find.text('Kopi Tarik Khas Wong Kito');
      await tester.scrollUntilVisible(
        cardFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(cardFinder.first);
      expect(cardFinder, findsWidgets);
      await tester.tap(cardFinder.first);
      await tester.pumpAndSettle();

      final detailWidget =
          tester.widget<MenuDetailScreen>(find.byType(MenuDetailScreen));
      expect(detailWidget.menuItemId, kopiTarikId);

      await completeDetailAndAddToCart(tester);

      expect(OrderStore.instance.cart.length, 1);
      final cartItem = OrderStore.instance.cart.first;
      expect(cartItem.menuItemId, kopiTarikId);

      // Update quantity, tambah item lain, lalu hapus item kedua: menuItemId tetap terjaga.
      OrderStore.instance.updateQuantity(cartItem, 2);
      expect(OrderStore.instance.cart.first.menuItemId, kopiTarikId);
      expect(OrderStore.instance.cart.first.quantity, 2);

      final secondItem = CartItem(
        menuItemId: kopiSusuId,
        menuName: 'Kopi Susu Wong Kito',
        menuImage: 'assets/images/kopi_susu.png',
        price: 18000,
        sugarLevel: 'Normal (100%)',
        extraShot: false,
        temperature: 'Ice (Dingin)',
        quantity: 1,
      );
      OrderStore.instance.addItem(secondItem);
      expect(OrderStore.instance.cart.length, 2);
      OrderStore.instance.removeItem(secondItem);
      expect(OrderStore.instance.cart.length, 1);
      expect(OrderStore.instance.cart.first.menuItemId, kopiTarikId);

      // Checkout harus mengirim menuItemId asli ke backend tanpa error validasi.
      OrderStore.instance.setPaymentMethod('QRIS Demo');
      final created = await OrderStore.instance.submitCheckout();
      expect(created, isNotNull);
      expect(OrderStore.instance.viewModel.errorMessage, isNull);
      expect(postedOrderPayloads.length, 1);

      final itemsPayload = postedOrderPayloads.first['items'] as List<dynamic>;
      expect(itemsPayload.length, 1);
      final firstPayloadItem = itemsPayload.first as Map<String, dynamic>;
      expect(firstPayloadItem['menuItemId'], kopiTarikId);
      expect(firstPayloadItem['quantity'], 2);
    },
  );

  testWidgets(
    'Path A2: kartu sorotan dashboard membawa menuItemId valid ke MenuDetailScreen',
    (tester) async {
      await configureMockBackend();
      final dashRepo = DashboardRepository(MenuRepository());

      await tester.pumpWidget(
        MaterialApp(home: DashboardScreen(repository: dashRepo)),
      );
      await tester.pumpAndSettle();

      final highlightFinder = find.text('Sorotan: Kopi Tarik Khas Wong Kito');
      await tester.scrollUntilVisible(
        highlightFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(highlightFinder);
      await tester.tap(highlightFinder);
      await tester.pumpAndSettle();

      final detailWidget =
          tester.widget<MenuDetailScreen>(find.byType(MenuDetailScreen));
      expect(detailWidget.menuItemId, kopiTarikId);

      await completeDetailAndAddToCart(tester);
      expect(OrderStore.instance.cart.length, 1);
      expect(OrderStore.instance.cart.first.menuItemId, kopiTarikId);
    },
  );

  testWidgets(
    'Path B: kartu rekomendasi AI membawa menuItemId valid sampai checkout',
    (tester) async {
      await configureMockBackend(includeAiRecommendation: true);
      final dashRepo = DashboardRepository(MenuRepository());

      await tester.pumpWidget(
        MaterialApp(home: DashboardScreen(repository: dashRepo)),
      );
      await tester.pumpAndSettle();

      final aiMenuFinder = find.text('Kopi Tarik Spesial AI');
      await tester.scrollUntilVisible(
        aiMenuFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(aiMenuFinder);
      await tester.tap(aiMenuFinder);
      await tester.pumpAndSettle();

      final detailWidget =
          tester.widget<MenuDetailScreen>(find.byType(MenuDetailScreen));
      expect(detailWidget.menuItemId, aiMenuId);

      await completeDetailAndAddToCart(tester);
      expect(OrderStore.instance.cart.length, 1);
      expect(OrderStore.instance.cart.first.menuItemId, aiMenuId);

      OrderStore.instance.setPaymentMethod('QRIS Demo');
      final created = await OrderStore.instance.submitCheckout();
      expect(created, isNotNull);
      expect(OrderStore.instance.viewModel.errorMessage, isNull);
      expect(postedOrderPayloads.length, 1);

      final itemsPayload = postedOrderPayloads.first['items'] as List<dynamic>;
      final firstPayloadItem = itemsPayload.first as Map<String, dynamic>;
      expect(firstPayloadItem['menuItemId'], aiMenuId);
    },
  );
}
