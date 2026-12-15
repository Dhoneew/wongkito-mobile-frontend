import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/features/orders/models/order.dart';
import 'package:mobile_user/features/orders/repositories/order_repository.dart';
import 'package:mobile_user/features/orders/viewmodels/order_viewmodel.dart';
import 'package:mobile_user/features/orders/views/payment_screen.dart';

import '../core/mock_backend.dart';

void main() {
  testWidgets('QRIS menampilkan nominal nyata dan membatalkan pesanan ke backend',
      (tester) async {
    var cancelCalled = false;
    final mock = MockBackendHelper.createClient((req) async {
      if (req.url.path == '/api/customer/orders/ord-1/cancel') {
        cancelCalled = true;
        return MockBackendHelper.jsonResponse({
          'order': MockBackendHelper.sampleOrderJson(
            id: 'ord-1',
            status: 'cancelled',
            paymentTxStatus: 'cancelled',
          ),
        });
      }
      return MockBackendHelper.jsonResponse({
        'order': MockBackendHelper.sampleOrderJson(
          id: 'ord-1',
          total: 18000,
          qrImageUrl: null,
        ),
      });
    });

    final repo = OrderRepository(apiClient: mock.client);
    final vm = OrderViewModel(repo);
    repo.upsertOrder(
      Order.fromBackendJson(
        MockBackendHelper.sampleOrderJson(
          id: 'ord-1',
          total: 18000,
          qrImageUrl: null,
        ),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: PaymentCodeScreen(
          orderId: 'ord-1',
          totalAmount: 18000,
          viewModel: vm,
          enableAutoPolling: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('18.000'), findsWidgets);
    expect(find.text('SAYA SUDAH BAYAR'), findsNothing);

    final cancelButton = find.text('Batalkan Pesanan');
    await tester.scrollUntilVisible(
      cancelButton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(cancelButton);
    await tester.tap(cancelButton);
    await tester.pumpAndSettle();

    expect(find.text('Batalkan Pesanan?'), findsOneWidget);
    await tester.tap(find.text('Ya, Batalkan'));
    await tester.pumpAndSettle();

    expect(cancelCalled, isTrue);
    expect(repo.getOrderById('ord-1')?.isCancelled, isTrue);
  });
}
