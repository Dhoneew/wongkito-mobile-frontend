import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/features/orders/repositories/order_repository.dart';

import '../../core/mock_backend.dart';

void main() {
  group('Konsistensi data pesanan dari backend', () {
    test('total pesanan sama dengan jumlah subtotal item', () async {
      final mock = MockBackendHelper.createClient(
        (_) async => MockBackendHelper.jsonResponse({
          'orders': [
            MockBackendHelper.sampleOrderJson(id: 'ord-1', total: 18000),
            MockBackendHelper.sampleOrderJson(
              id: 'ord-2',
              status: 'completed',
              paymentStatus: 'paid',
              total: 18000,
            ),
          ],
        }),
      );
      final repository = OrderRepository(apiClient: mock.client);
      final orders = await repository.fetchOrders();

      expect(orders, isNotEmpty);

      for (final order in orders) {
        final sum = order.details.fold<int>(
          0,
          (total, detail) => total + (detail['subtotal'] as int),
        );

        expect(
          sum,
          order.price,
          reason: 'Total ${order.id} tidak cocok dengan rincian item.',
        );
      }
    });

    test('subtotal tiap item mengikuti harga dan kuantitas dari backend',
        () async {
      final mock = MockBackendHelper.createClient(
        (_) async => MockBackendHelper.jsonResponse({
          'orders': [
            MockBackendHelper.sampleOrderJson(id: 'ord-1', total: 18000),
          ],
        }),
      );
      final repository = OrderRepository(apiClient: mock.client);
      final orders = await repository.fetchOrders();

      for (final order in orders) {
        for (final detail in order.details) {
          final quantity = detail['quantity'] as int;
          final price = detail['price'] as int;
          final extraShot = detail['extraShot'] == true ? 5000 : 0;

          expect(
            detail['subtotal'],
            quantity * (price + extraShot),
            reason: 'Subtotal item di ${order.id} tidak konsisten.',
          );
        }
      }
    });
  });
}
