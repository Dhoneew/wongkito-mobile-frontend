import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/core/network/app_services.dart';
import 'package:mobile_user/features/address/models/address.dart';
import 'package:mobile_user/features/address/viewmodels/address_viewmodel.dart';
import 'package:mobile_user/features/dashboard/repositories/dashboard_repository.dart';
import 'package:mobile_user/features/dashboard/views/dashboard_screen.dart';
import 'package:mobile_user/features/menu/views/menu_detail_screen.dart';

import '../core/mock_backend.dart';

void main() {
  setUp(() {
    final mock = MockBackendHelper.createClient((req) async {
      if (req.url.path == '/api/customer/addresses' && req.method == 'GET') {
        return MockBackendHelper.jsonResponse({'addresses': []});
      }
      if (req.url.path == '/api/customer/addresses' && req.method == 'POST') {
        return MockBackendHelper.jsonResponse(
          {
            'address': MockBackendHelper.sampleAddressJson(
              id: 'addr-test-utama',
              label: 'Kampus',
              recipientName: 'Dhoni',
              phoneNumber: '08123456789',
              fullAddress: 'Jl. Soekarno Hatta No. 10, Malang',
              isPrimary: true,
            ),
          },
          statusCode: 201,
        );
      }
      if (req.url.path == '/api/customer/addresses/addr-test-utama/primary') {
        return MockBackendHelper.jsonResponse({
          'address': MockBackendHelper.sampleAddressJson(
            id: 'addr-test-utama',
            label: 'Kampus',
            recipientName: 'Dhoni',
            phoneNumber: '08123456789',
            fullAddress: 'Jl. Soekarno Hatta No. 10, Malang',
            isPrimary: true,
          ),
        });
      }
      return MockBackendHelper.jsonResponse({'error': 'not found'},
          statusCode: 404);
    });
    AppServices.configure(
      apiClient: mock.client,
      tokenStorage: mock.tokenStorage,
    );
    AddressViewModel.shared.reset();
  });

  tearDown(() {
    AddressViewModel.shared.reset();
    AppServices.reset();
  });

  testWidgets(
    'lokasi di header dashboard ikut berubah saat alamat utama diperbarui',
    (tester) async {
      final dashRepo = DashboardRepository(
        MockBackendHelper.createCatalogRepository(),
      );

      await tester.pumpWidget(
        MaterialApp(home: DashboardScreen(repository: dashRepo)),
      );
      await tester.pumpAndSettle();

      await AddressViewModel.shared.addAddress(
        const Address(
          id: '',
          recipientName: 'Dhoni',
          phoneNumber: '08123456789',
          fullAddress: 'Jl. Soekarno Hatta No. 10, Malang',
          label: 'Kampus',
        ),
      );
      await AddressViewModel.shared.setPrimaryAddress('addr-test-utama');
      await tester.pump();

      expect(
        find.text('Jl. Soekarno Hatta No. 10, Malang'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'kartu sorotan dashboard memakai data katalog dan membuka detail menu',
    (tester) async {
      final dashRepo = DashboardRepository(
        MockBackendHelper.createCatalogRepository(),
      );

      await tester.pumpWidget(
        MaterialApp(home: DashboardScreen(repository: dashRepo)),
      );
      await tester.pumpAndSettle();

      final highlightFinder = find.text('Sorotan: Kopi Susu');
      await tester.scrollUntilVisible(
        highlightFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(highlightFinder, findsOneWidget);

      await tester.ensureVisible(highlightFinder);
      await tester.tap(highlightFinder);
      await tester.pumpAndSettle();

      expect(find.byType(MenuDetailScreen), findsOneWidget);
      expect(find.text('Kopi Susu'), findsWidgets);
      expect(find.text('Rp18.000'), findsWidgets);
    },
  );
}
