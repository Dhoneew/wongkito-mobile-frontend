import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/features/orders/models/cart_item.dart';
import 'package:mobile_user/features/orders/repositories/order_repository.dart';
import 'package:mobile_user/features/orders/viewmodels/order_viewmodel.dart';
import 'package:mobile_user/features/orders/viewmodels/tracking_viewmodel.dart';

import '../../core/mock_backend.dart';

CartItem createItem() {
  return CartItem(
    menuItemId: 'menu-1',
    menuName: 'Kopi Susu',
    menuImage: 'assets/images/kopi_susu.png',
    price: 18000,
    sugarLevel: 'Normal (100%)',
    extraShot: false,
    temperature: 'Ice (Dingin)',
    quantity: 1,
    note: 'Es sedikit',
  );
}

void main() {
  group('Alur pesanan backend', () {
    test('submitCheckout mengirim Idempotency-Key dan mengembalikan Order',
        () async {
      String? capturedKey;
      final mock = MockBackendHelper.createClient((req) async {
        capturedKey = req.headers['Idempotency-Key'];
        return MockBackendHelper.jsonResponse(
          {'order': MockBackendHelper.sampleOrderJson(id: 'ord-55')},
          statusCode: 201,
        );
      });

      final repository = OrderRepository(apiClient: mock.client);
      final viewModel = OrderViewModel(repository);
      viewModel.addItem(createItem());

      final order = await viewModel.submitCheckout();

      expect(order?.id, 'ord-55');
      expect(capturedKey, isNotNull);
      expect(capturedKey, isNotEmpty);
      expect(repository.cart, isEmpty);
    });

    test('TrackingViewModel membaca status nyata dari backend', () async {
      var call = 0;
      final statuses = ['pending', 'accepted', 'processing', 'ready', 'completed'];
      final mock = MockBackendHelper.createClient((_) async {
        final st = statuses[call < statuses.length ? call : statuses.length - 1];
        call++;
        return MockBackendHelper.jsonResponse({
          'order': MockBackendHelper.sampleOrderJson(
            id: 'ord-track',
            status: st,
            paymentStatus: st == 'pending' ? 'unpaid' : 'paid',
          ),
        });
      });

      final repository = OrderRepository(apiClient: mock.client);
      final tracking = TrackingViewModel(
        repository: repository,
        orderId: 'ord-track',
      );

      await tracking.fetchStatus();
      expect(tracking.backendStatus, 'pending');
      expect(tracking.currentStepIndex, 0);

      await tracking.fetchStatus();
      expect(tracking.backendStatus, 'accepted');
      expect(tracking.currentStepIndex, 1);

      await tracking.fetchStatus();
      expect(tracking.backendStatus, 'processing');
      expect(tracking.currentStepIndex, 2);

      await tracking.fetchStatus();
      expect(tracking.backendStatus, 'ready');
      expect(tracking.currentStepIndex, 3);

      await tracking.fetchStatus();
      expect(tracking.backendStatus, 'completed');
      expect(tracking.isTerminal, isTrue);
    });

    test('tab Dalam Proses dan Riwayat memisahkan status terminal', () async {
      final mock = MockBackendHelper.createClient((_) async =>
          MockBackendHelper.jsonResponse({
            'orders': [
              MockBackendHelper.sampleOrderJson(id: 'o1', status: 'ready'),
              MockBackendHelper.sampleOrderJson(id: 'o2', status: 'completed'),
              MockBackendHelper.sampleOrderJson(id: 'o3', status: 'cancelled'),
            ],
          }));

      final repository = OrderRepository(apiClient: mock.client);
      final viewModel = OrderViewModel(repository);
      await viewModel.loadOrders();

      expect(viewModel.processingCount, 1);
      expect(viewModel.historyCount, 2);

      viewModel.selectOrderTab(0);
      expect(viewModel.visibleOrders.map((o) => o.id), ['o1']);

      viewModel.selectOrderTab(1);
      expect(viewModel.visibleOrders.map((o) => o.id), ['o2', 'o3']);
    });
  });
}
