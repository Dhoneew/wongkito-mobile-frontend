import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/features/orders/repositories/order_repository.dart';
import 'package:mobile_user/features/orders/viewmodels/order_viewmodel.dart';
import 'package:mobile_user/features/orders/views/payment_screen.dart';

import '../core/mock_backend.dart';

void main() {
  testWidgets(
    'cek status pembayaran gagal menampilkan error inline dan tidak keluar',
    (tester) async {
      final mock = MockBackendHelper.createClient(
        (_) async => MockBackendHelper.jsonResponse(
          {'error': 'Pesanan tidak ditemukan.'},
          statusCode: 404,
        ),
      );
      final vm = OrderViewModel(OrderRepository(apiClient: mock.client));

      await tester.pumpWidget(
        MaterialApp(
          home: PaymentCodeScreen(
            orderId: 'WK-TIDAK-ADA',
            totalAmount: 18000,
            viewModel: vm,
            enableAutoPolling: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PaymentCodeScreen), findsOneWidget);
      expect(find.text('Pesanan tidak ditemukan.'), findsOneWidget);
      expect(find.text('Cek Status Pembayaran'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
    },
  );
}
