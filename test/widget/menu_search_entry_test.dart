import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/core/network/app_services.dart';
import 'package:mobile_user/features/menu/views/menu_screen.dart';
import 'package:mobile_user/features/search/views/search_screen.dart';

import '../core/mock_backend.dart';

void main() {
  setUp(() {
    final mock = MockBackendHelper.createClient((req) async {
      if (req.url.path == '/api/customer/menus') {
        return MockBackendHelper.jsonResponse({
          'menu': [MockBackendHelper.sampleMenuJson()],
        });
      }
      if (req.url.path == '/api/customer/categories') {
        return MockBackendHelper.jsonResponse({'categories': []});
      }
      return MockBackendHelper.jsonResponse({'error': 'not found'},
          statusCode: 404);
    });
    AppServices.configure(
      apiClient: mock.client,
      tokenStorage: mock.tokenStorage,
    );
  });

  tearDown(AppServices.reset);

  testWidgets('tab Menu punya jalan langsung ke halaman pencarian', (
    tester,
  ) async {
    final repo = MockBackendHelper.createCatalogRepository();
    await tester.pumpWidget(MaterialApp(home: MenuScreen(repository: repo)));
    await tester.pumpAndSettle();

    expect(find.text('Cari menu...'), findsOneWidget);

    await tester.tap(find.text('Cari menu...'));
    await tester.pumpAndSettle();

    expect(find.byType(SearchScreen), findsOneWidget);
    expect(find.text('Hasil Pencarian'), findsOneWidget);
  });
}
