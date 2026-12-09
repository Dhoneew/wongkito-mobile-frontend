import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/core/network/app_services.dart';
import 'package:mobile_user/data/order_store.dart';
import 'package:mobile_user/features/orders/models/order.dart';
import 'package:mobile_user/features/orders/repositories/order_repository.dart';
import 'package:mobile_user/features/orders/viewmodels/order_viewmodel.dart';
import 'package:mobile_user/features/orders/views/tracking_screen.dart';
import 'package:mobile_user/features/profile/views/profile_screen.dart';

import '../core/mock_backend.dart';

void main() {
  setUp(() {
    final mock = MockBackendHelper.createClient((req) async {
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
  });

  tearDown(() {
    OrderStore.instance.viewModel.selectOrderTab(0);
    AppServices.reset();
  });

  testWidgets(
    'menu Riwayat Pesanan di Profil memilih tab Riwayat dan pindah ke tab Pesanan',
    (tester) async {
      int? selectedTabIndex;
      OrderStore.instance.viewModel.selectOrderTab(0);

      await tester.pumpWidget(
        MaterialApp(
          home: ProfileScreen(
            onNavigateTab: (index) => selectedTabIndex = index,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final historyTile = find.text('Riwayat Pesanan');
      await tester.ensureVisible(historyTile);
      await tester.tap(historyTile);
      await tester.pumpAndSettle();

      expect(selectedTabIndex, 2);
      expect(OrderStore.instance.viewModel.selectedTab, 1);
    },
  );

  testWidgets(
    'halaman lacak pesanan menampilkan status nyata dari backend tanpa simulasi lokal',
    (tester) async {
      final mock = MockBackendHelper.createClient(
        (_) async => MockBackendHelper.jsonResponse({
          'order': MockBackendHelper.sampleOrderJson(
            id: 'ord-track-1',
            orderNumber: 'WK-401',
            status: 'processing',
            paymentStatus: 'paid',
          ),
        }),
      );
      final repo = OrderRepository(apiClient: mock.client);
      final vm = OrderViewModel(repo);
      repo.upsertOrder(
        Order.fromBackendJson(
          MockBackendHelper.sampleOrderJson(
            id: 'ord-track-1',
            orderNumber: 'WK-401',
            status: 'processing',
            paymentStatus: 'paid',
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: TrackingScreen(
            orderId: 'ord-track-1',
            orderViewModel: vm,
            enableAutoPolling: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('WK-401'), findsOneWidget);
      expect(find.text('Sedang Diproses'), findsOneWidget);
      expect(find.text('Status Pesanan'), findsOneWidget);
      expect(find.byIcon(Icons.smart_toy), findsNothing);
      expect(find.byIcon(Icons.auto_awesome), findsNothing);
    },
  );
}
