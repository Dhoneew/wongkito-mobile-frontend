import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_user/features/orders/models/cart_item.dart';
import 'package:mobile_user/features/orders/models/order.dart';
import 'package:mobile_user/features/orders/repositories/order_repository.dart';
import 'package:mobile_user/features/orders/viewmodels/order_viewmodel.dart';
import 'package:mobile_user/features/orders/views/order_success_screen.dart';
import 'package:mobile_user/features/orders/views/payment_screen.dart';

import '../core/mock_backend.dart';

void main() {
  group('QRIS End-to-End Flow (10 Skenario Wajib)', () {
    testWidgets('1 & 2. QRIS berhasil dibuat & tampil pending dengan countdown',
        (tester) async {
      final mock = MockBackendHelper.createClient(
        (_) async => MockBackendHelper.jsonResponse({
          'order': MockBackendHelper.sampleOrderJson(
            id: 'ord-qris-1',
            orderNumber: 'WK-901',
            paymentMethod: 'qris',
            paymentStatus: 'unpaid',
            paymentTxStatus: 'pending',
            total: 24000,
            qrImageUrl: null,
            qrString: '000201010212REALMIDTRANS',
            remainingSeconds: 895,
          ),
        }),
      );
      final repo = OrderRepository(apiClient: mock.client);
      final vm = OrderViewModel(repo);
      repo.upsertOrder(
        Order.fromBackendJson(
          MockBackendHelper.sampleOrderJson(
            id: 'ord-qris-1',
            orderNumber: 'WK-901',
            total: 24000,
            qrImageUrl: null,
            qrString: '000201010212REALMIDTRANS',
            remainingSeconds: 895,
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: PaymentCodeScreen(
            orderId: 'ord-qris-1',
            totalAmount: 24000,
            viewModel: vm,
            enableAutoPolling: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pembayaran QRIS'), findsOneWidget);
      expect(find.textContaining('WK-901'), findsOneWidget);
      expect(find.text('Rp24.000'), findsOneWidget);
      expect(find.text('Menunggu Pembayaran'), findsOneWidget);
      expect(find.textContaining('14:55'), findsOneWidget);
      expect(find.text('Salin QR String'), findsOneWidget);
      expect(find.text('SAYA SUDAH BAYAR'), findsNothing);
    });

    testWidgets('3, 7 & 8. Cek status manual & settlement pindah ke sukses + hentikan polling',
        (tester) async {
      var pollCount = 0;
      var settled = false;
      final mock = MockBackendHelper.createClient((_) async {
        pollCount++;
        return MockBackendHelper.jsonResponse({
          'order': MockBackendHelper.sampleOrderJson(
            id: 'ord-settle',
            orderNumber: 'WK-902',
            status: settled ? 'accepted' : 'pending',
            paymentStatus: settled ? 'paid' : 'unpaid',
            paymentTxStatus: settled ? 'paid' : 'pending',
            qrImageUrl: null,
          ),
        });
      });
      final repo = OrderRepository(apiClient: mock.client);
      final vm = OrderViewModel(repo);
      repo.upsertOrder(
        Order.fromBackendJson(
          MockBackendHelper.sampleOrderJson(
            id: 'ord-settle',
            orderNumber: 'WK-902',
            qrImageUrl: null,
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: PaymentCodeScreen(
            orderId: 'ord-settle',
            totalAmount: 18000,
            viewModel: vm,
            enableAutoPolling: true,
          ),
        ),
      );
      await tester.pump();

      final initialPolls = pollCount;
      settled = true;

      await tester.tap(find.text('Cek Status Pembayaran'));
      await tester.pumpAndSettle();

      expect(pollCount, greaterThan(initialPolls));
      expect(find.byType(OrderSuccessScreen), findsOneWidget);

      final pollsAfterSuccess = pollCount;
      await tester.pump(const Duration(seconds: 12));
      expect(pollCount, pollsAfterSuccess); // polling berhenti otomatis
    });

    testWidgets('4. Pembayaran gagal menampilkan failed state', (tester) async {
      final mock = MockBackendHelper.createClient(
        (_) async => MockBackendHelper.jsonResponse({
          'order': MockBackendHelper.sampleOrderJson(
            id: 'ord-fail',
            status: 'cancelled',
            paymentStatus: 'unpaid',
            paymentTxStatus: 'failed',
            qrImageUrl: null,
          ),
        }),
      );
      final vm = OrderViewModel(OrderRepository(apiClient: mock.client));

      await tester.pumpWidget(
        MaterialApp(
          home: PaymentCodeScreen(
            orderId: 'ord-fail',
            totalAmount: 18000,
            viewModel: vm,
            enableAutoPolling: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pembayaran Gagal'), findsOneWidget);
      expect(find.textContaining('gagal diproses'), findsOneWidget);
    });

    testWidgets('5. Transaksi expired menampilkan expired state',
        (tester) async {
      final mock = MockBackendHelper.createClient(
        (_) async => MockBackendHelper.jsonResponse({
          'order': MockBackendHelper.sampleOrderJson(
            id: 'ord-exp',
            status: 'cancelled',
            paymentStatus: 'unpaid',
            paymentTxStatus: 'expired',
            qrImageUrl: null,
            remainingSeconds: 0,
          ),
        }),
      );
      final vm = OrderViewModel(OrderRepository(apiClient: mock.client));

      await tester.pumpWidget(
        MaterialApp(
          home: PaymentCodeScreen(
            orderId: 'ord-exp',
            totalAmount: 18000,
            viewModel: vm,
            enableAutoPolling: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Waktu Pembayaran Habis'), findsOneWidget);
      expect(find.textContaining('kedaluwarsa'), findsOneWidget);
    });

    testWidgets('6. Backend tidak bisa dihubungi menampilkan error state aman',
        (tester) async {
      final mock = MockBackendHelper.createClient(
        (_) async => throw http.ClientException('Connection refused'),
      );
      final vm = OrderViewModel(OrderRepository(apiClient: mock.client));

      await tester.pumpWidget(
        MaterialApp(
          home: PaymentCodeScreen(
            orderId: 'ord-offline',
            totalAmount: 18000,
            viewModel: vm,
            enableAutoPolling: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PaymentCodeScreen), findsOneWidget);
      expect(find.textContaining('Tidak dapat terhubung'), findsOneWidget);
    });

    test('9. Proteksi pembayaran ganda: concurrent submitCheckout hanya kirim 1 POST',
        () async {
      var postCount = 0;
      final completer = Completer<http.Response>();
      final mock = MockBackendHelper.createClient((req) {
        postCount++;
        return completer.future;
      });
      final vm = OrderViewModel(OrderRepository(apiClient: mock.client));
      vm.addItem(
        CartItem(
          menuItemId: 'menu-1',
          menuName: 'Kopi Susu',
          menuImage: '',
          price: 18000,
          sugarLevel: '-',
          extraShot: false,
          temperature: '-',
          quantity: 1,
        ),
      );

      final first = vm.submitCheckout();
      final second = vm.submitCheckout(); // harus diabaikan karena isSubmitting

      completer.complete(
        MockBackendHelper.jsonResponse(
          {'order': MockBackendHelper.sampleOrderJson(id: 'ord-once')},
          statusCode: 201,
        ),
      );

      final r1 = await first;
      final r2 = await second;

      expect(postCount, 1);
      expect(r1?.id, 'ord-once');
      expect(r2, isNull);
    });

    test('10. Konsistensi status Mobile dan Web terhadap kontrak database', () {
      // Kontrak bersama backend PostgreSQL -> Mobile & Web POS:
      // pending/unpaid -> Mobile: Menunggu / Belum Lunas, Web: BARU / Unpaid
      // accepted/paid  -> Mobile: Diterima / Lunas, Web: DITERIMA / Paid
      final unpaidOrder = Order.fromBackendJson(
        MockBackendHelper.sampleOrderJson(
          status: 'pending',
          paymentStatus: 'unpaid',
          paymentTxStatus: 'pending',
        ),
      );
      expect(unpaidOrder.backendStatus, 'pending');
      expect(unpaidOrder.backendPaymentStatus, 'unpaid');
      expect(unpaidOrder.isPaid, isFalse);
      expect(unpaidOrder.status, 'Menunggu');
      expect(unpaidOrder.paymentStatus, 'Belum Lunas');

      final paidOrder = Order.fromBackendJson(
        MockBackendHelper.sampleOrderJson(
          status: 'accepted',
          paymentStatus: 'paid',
          paymentTxStatus: 'paid',
        ),
      );
      expect(paidOrder.backendStatus, 'accepted');
      expect(paidOrder.backendPaymentStatus, 'paid');
      expect(paidOrder.isPaid, isTrue);
      expect(paidOrder.status, 'Diterima');
      expect(paidOrder.paymentStatus, 'Lunas');
    });

    testWidgets('11. QRIS Demo menampilkan QR ilustratif dan simulasi memanggil backend',
        (tester) async {
      var simulateCalled = false;
      final mock = MockBackendHelper.createClient((req) async {
        if (req.url.path ==
            '/api/customer/orders/ord-demo-1/simulate-qris-demo-payment') {
          simulateCalled = true;
          return MockBackendHelper.jsonResponse({
            'order': MockBackendHelper.sampleOrderJson(
              id: 'ord-demo-1',
              orderNumber: 'WK-DEMO-1',
              paymentMethod: 'qris_demo',
              status: 'accepted',
              paymentStatus: 'paid',
              paymentTxStatus: 'paid',
              total: 19800,
              qrImageUrl: null,
            ),
            'alreadyPaid': false,
          });
        }
        return MockBackendHelper.jsonResponse({
          'order': MockBackendHelper.sampleOrderJson(
            id: 'ord-demo-1',
            orderNumber: 'WK-DEMO-1',
            paymentMethod: 'qris_demo',
            status: 'pending',
            paymentStatus: 'unpaid',
            paymentTxStatus: 'pending',
            total: 19800,
            qrImageUrl: null,
          ),
        });
      });

      final repo = OrderRepository(apiClient: mock.client);
      final vm = OrderViewModel(repo);
      repo.upsertOrder(
        Order.fromBackendJson(
          MockBackendHelper.sampleOrderJson(
            id: 'ord-demo-1',
            orderNumber: 'WK-DEMO-1',
            paymentMethod: 'qris_demo',
            total: 19800,
            qrImageUrl: null,
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: PaymentCodeScreen(
            orderId: 'ord-demo-1',
            totalAmount: 19800,
            viewModel: vm,
            enableAutoPolling: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pembayaran QRIS Demo'), findsOneWidget);
      expect(find.text('Warkop Wong Kito'), findsOneWidget);
      expect(find.text('QRIS DEMO'), findsOneWidget);
      expect(find.text('Rp19.800'), findsOneWidget);
      final simulateButton = find.text('Simulasikan Pembayaran Berhasil');
      await tester.scrollUntilVisible(
        simulateButton,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(simulateButton, findsOneWidget);

      await tester.ensureVisible(simulateButton);
      await tester.tap(simulateButton);
      await tester.pumpAndSettle();

      expect(simulateCalled, isTrue);
      expect(find.byType(OrderSuccessScreen), findsOneWidget);
    });

    testWidgets(
      '12. Cek status manual saat masih pending menampilkan SnackBar tanpa error jaringan',
      (tester) async {
        final mock = MockBackendHelper.createClient(
          (_) async => MockBackendHelper.jsonResponse({
            'order': MockBackendHelper.sampleOrderJson(
              id: 'ord-pending-manual',
              orderNumber: 'WK-903',
              paymentMethod: 'qris',
              status: 'pending',
              paymentStatus: 'unpaid',
              paymentTxStatus: 'pending',
              total: 24200,
              qrImageUrl: null,
              qrString: '000201010212REALMIDTRANS',
              remainingSeconds: 800,
            ),
          }),
        );
        final repo = OrderRepository(apiClient: mock.client);
        final vm = OrderViewModel(repo);
        repo.upsertOrder(
          Order.fromBackendJson(
            MockBackendHelper.sampleOrderJson(
              id: 'ord-pending-manual',
              orderNumber: 'WK-903',
              paymentMethod: 'qris',
              total: 24200,
              qrImageUrl: null,
              qrString: '000201010212REALMIDTRANS',
              remainingSeconds: 800,
            ),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: PaymentCodeScreen(
              orderId: 'ord-pending-manual',
              totalAmount: 24200,
              viewModel: vm,
              enableAutoPolling: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tidak ada SnackBar saat layar baru terbuka.
        expect(find.byType(SnackBar), findsNothing);

        final checkButton = find.text('Cek Status Pembayaran');
        await tester.scrollUntilVisible(
          checkButton,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        await tester.tap(checkButton);
        await tester.pumpAndSettle();

        expect(find.byType(PaymentCodeScreen), findsOneWidget);
        expect(find.text('Menunggu Pembayaran'), findsOneWidget);
        expect(
          find.text(
            'Pembayaran belum diterima. Silakan selesaikan pembayaran melalui aplikasi pembayaran Anda.',
          ),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.error_outline), findsNothing);
      },
    );

    testWidgets(
      '13. Auto-polling 5 detik saat masih pending tidak memunculkan SnackBar berulang',
      (tester) async {
        var pollCount = 0;
        final mock = MockBackendHelper.createClient((_) async {
          pollCount++;
          return MockBackendHelper.jsonResponse({
            'order': MockBackendHelper.sampleOrderJson(
              id: 'ord-pending-poll',
              orderNumber: 'WK-904',
              paymentMethod: 'qris',
              status: 'pending',
              paymentStatus: 'unpaid',
              paymentTxStatus: 'pending',
              total: 24200,
              qrImageUrl: null,
              remainingSeconds: 800,
            ),
          });
        });
        final repo = OrderRepository(apiClient: mock.client);
        final vm = OrderViewModel(repo);
        repo.upsertOrder(
          Order.fromBackendJson(
            MockBackendHelper.sampleOrderJson(
              id: 'ord-pending-poll',
              orderNumber: 'WK-904',
              paymentMethod: 'qris',
              total: 24200,
              qrImageUrl: null,
              remainingSeconds: 800,
            ),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: PaymentCodeScreen(
              orderId: 'ord-pending-poll',
              totalAmount: 24200,
              viewModel: vm,
              enableAutoPolling: true,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 11));

        expect(pollCount, greaterThanOrEqualTo(3));
        expect(find.byType(SnackBar), findsNothing);
        expect(find.byIcon(Icons.error_outline), findsNothing);
      },
    );
  });
}
