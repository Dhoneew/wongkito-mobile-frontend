import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/data/order_store.dart';
import 'package:mobile_user/features/orders/models/order.dart';
import 'package:mobile_user/features/orders/views/order_detail_screen.dart';
import 'package:mobile_user/theme/wkm_style.dart';

void main() {
  testWidgets(
    'detail pesanan menampilkan item, meja, metode, catatan, dan total',
    (tester) async {
      final store = OrderStore.instance;
      store.reset();

      const order = Order(
        id: 'ord-detail-1',
        orderNumber: 'WK-201',
        items: '2 Item',
        price: 46000,
        date: '28 September 2026 10:15',
        status: 'Sedang Diproses',
        backendStatus: 'processing',
        orderType: 'Dine-in',
        tableNumber: 'Meja 07',
        paymentMethod: 'QRIS',
        note: 'Tanpa sambal',
        paymentStatus: 'Lunas',
        backendPaymentStatus: 'paid',
        details: [
          {
            'menuName': 'Kopi Susu',
            'menuImage': 'assets/images/kopi_susu.png',
            'price': 18000,
            'quantity': 2,
            'sugarLevel': 'Half (50%)',
            'extraShot': true,
            'temperature': 'Ice (Dingin)',
            'subtotal': 46000,
            'note': 'Es sedikit',
          },
        ],
      );
      store.viewModel.repository.upsertOrder(order);

      await tester.pumpWidget(
        const MaterialApp(
          home: OrderDetailScreen(
            orderId: 'ord-detail-1',
            enableAutoPolling: false,
          ),
        ),
      );

      expect(find.text('Detail Pesanan'), findsOneWidget);
      expect(find.text('Dine-in · Meja 07'), findsOneWidget);
      expect(find.text('Nomor Meja'), findsOneWidget);
      expect(find.text('Meja 07'), findsWidgets);
      expect(find.text('Metode Pembayaran'), findsOneWidget);
      expect(find.text('QRIS'), findsOneWidget);
      expect(find.text('Status Pembayaran'), findsOneWidget);
      expect(find.text('Lunas'), findsOneWidget);
      expect(find.byIcon(wkmStatusIcon('Sedang Diproses')), findsOneWidget);
      expect(find.text('Catatan'), findsOneWidget);
      expect(find.text('Tanpa sambal'), findsOneWidget);
      expect(find.text('2x Kopi Susu'), findsOneWidget);
      expect(find.textContaining('Es sedikit'), findsOneWidget);
      expect(find.textContaining('Extra Shot'), findsOneWidget);
      expect(find.text('Total Pesanan', skipOffstage: false), findsOneWidget);
      expect(find.text('Rp46.000', skipOffstage: false), findsWidgets);
    },
  );
}
