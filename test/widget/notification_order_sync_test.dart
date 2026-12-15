import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/core/network/app_services.dart';
import 'package:mobile_user/features/notification/repositories/notification_repository.dart';
import 'package:mobile_user/features/notification/viewmodels/notification_viewmodel.dart';
import 'package:mobile_user/features/notification/views/notification_screen.dart';
import 'package:mobile_user/features/orders/views/order_detail_screen.dart';

import '../core/mock_backend.dart';

void main() {
  tearDown(() {
    NotificationViewModel.shared.reset();
    AppServices.reset();
  });

  testWidgets(
    'NotificationScreen memuat notifikasi backend, menandai dibaca, dan membuka detail pesanan',
    (tester) async {
      var readCalled = false;
      var readAllCalled = false;

      final mock = MockBackendHelper.createClient((req) async {
        if (req.url.path == '/api/customer/notifications' &&
            req.method == 'GET') {
          return MockBackendHelper.jsonResponse({
            'unreadCount': 2,
            'notifications': [
              {
                'id': 'cn-2',
                'customerId': 'cust-1',
                'orderId': 'ord-99',
                'orderNumber': 'WK-20261209-099',
                'orderStatus': 'completed',
                'type': 'order_status',
                'title': 'Pesanan Selesai',
                'message':
                    'Terima kasih sudah memesan di Warkop Wong Kito. Selamat menikmati!',
                'isRead': false,
                'createdAt': '2026-12-09T07:50:00.000Z',
                'readAt': null,
              },
              {
                'id': 'cn-1',
                'customerId': 'cust-1',
                'orderId': 'ord-99',
                'orderNumber': 'WK-20261209-099',
                'orderStatus': 'processing',
                'type': 'order_status',
                'title': 'Pesanan Sedang Disiapkan',
                'message':
                    'Pesananmu sedang disiapkan oleh tim Warkop Wong Kito.',
                'isRead': false,
                'createdAt': '2026-12-09T07:45:00.000Z',
                'readAt': null,
              },
            ],
          });
        }
        if (req.url.path == '/api/customer/notifications/cn-2/read' &&
            req.method == 'PATCH') {
          readCalled = true;
          return MockBackendHelper.jsonResponse({
            'notification': {'id': 'cn-2', 'isRead': true},
            'unreadCount': 1,
          });
        }
        if (req.url.path == '/api/customer/notifications/read-all' &&
            req.method == 'POST') {
          readAllCalled = true;
          return MockBackendHelper.jsonResponse({
            'updatedCount': 1,
            'unreadCount': 0,
          });
        }
        if (req.url.path == '/api/customer/orders/ord-99' &&
            req.method == 'GET') {
          return MockBackendHelper.jsonResponse({
            'order': MockBackendHelper.sampleOrderJson(
              id: 'ord-99',
              orderNumber: 'WK-20261209-099',
              status: 'completed',
              paymentStatus: 'paid',
              paymentMethod: 'qris_demo',
              total: 19800,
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

      final vm = NotificationViewModel(
        NotificationRepository(apiClient: mock.client),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: NotificationScreen(
            viewModel: vm,
            enableAutoPolling: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pesanan Selesai'), findsOneWidget);
      expect(find.text('Pesanan Sedang Disiapkan'), findsOneWidget);
      expect(find.text('2 notifikasi belum dibaca'), findsOneWidget);
      expect(find.text('WK-20261209-099'), findsNWidgets(2));

      // Tap notifikasi -> tandai dibaca & buka OrderDetailScreen.
      await tester.tap(find.text('Pesanan Selesai'));
      await tester.pumpAndSettle();

      expect(readCalled, isTrue);
      expect(vm.unreadCount, 1);
      expect(find.byType(OrderDetailScreen), findsOneWidget);

      // Kembali ke halaman notifikasi lewat tombol kembali aktual di OrderDetailScreen
      // (wkmBackButton dengan tooltip 'Kembali'), lalu tekan Tandai semua dibaca.
      final backButton = find.descendant(
        of: find.byType(OrderDetailScreen),
        matching: find.byTooltip('Kembali'),
      );
      expect(backButton, findsOneWidget);
      await tester.tap(backButton);
      await tester.pumpAndSettle();
      expect(find.byType(NotificationScreen), findsOneWidget);

      await tester.tap(find.byTooltip('Tandai semua dibaca'));
      await tester.pumpAndSettle();

      expect(readAllCalled, isTrue);
      expect(vm.unreadCount, 0);
    },
  );
}
