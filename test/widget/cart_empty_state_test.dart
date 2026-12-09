import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/core/network/app_services.dart';
import 'package:mobile_user/data/order_store.dart';
import 'package:mobile_user/features/orders/views/cart_screen.dart';
import 'package:mobile_user/main.dart';

import '../core/mock_backend.dart';

void main() {
  setUp(() {
    final mock = MockBackendHelper.createClient((req) async {
      if (req.url.path == '/api/customer/menus') {
        return MockBackendHelper.jsonResponse({'menu': []});
      }
      if (req.url.path == '/api/customer/categories') {
        return MockBackendHelper.jsonResponse({'categories': []});
      }
      if (req.url.path == '/api/customer/promos') {
        return MockBackendHelper.jsonResponse({'promos': []});
      }
      if (req.url.path == '/api/customer/orders') {
        return MockBackendHelper.jsonResponse({'orders': []});
      }
      if (req.url.path == '/api/customer/addresses') {
        return MockBackendHelper.jsonResponse({'addresses': []});
      }
      if (req.url.path == '/api/customer/me') {
        return MockBackendHelper.jsonResponse({
          'user': MockBackendHelper.sampleUserJson(),
        });
      }
      return MockBackendHelper.jsonResponse({'error': 'not found'},
          statusCode: 404);
    });
    AppServices.configure(
      apiClient: mock.client,
      tokenStorage: mock.tokenStorage,
    );
    OrderStore.instance.reset();
  });

  tearDown(() {
    OrderStore.instance.reset();
    AppServices.reset();
  });

  testWidgets('cart kosong menampilkan CTA Mulai Belanja ke tab Menu', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: CartScreen()));

    expect(find.text('Keranjangmu masih kosong'), findsOneWidget);
    expect(find.text('Mulai Belanja'), findsOneWidget);

    await tester.tap(find.text('Mulai Belanja'));
    await tester.pumpAndSettle();

    expect(find.byType(MainNavigation), findsOneWidget);
    expect(find.byType(CartScreen), findsNothing);
  });
}
