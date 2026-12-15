import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/data/order_store.dart';
import 'package:mobile_user/features/orders/models/order.dart';
import 'package:mobile_user/features/orders/views/order_success_screen.dart';

import '../core/mock_backend.dart';

void main() {
  testWidgets('halaman sukses menampilkan ringkasan pesanan cash dari backend',
      (tester) async {
    final store = OrderStore.instance;
    store.reset();

    final order = Order.fromBackendJson(
      MockBackendHelper.sampleOrderJson(
        id: 'ord-cash-1',
        orderNumber: 'WK-301',
        paymentMethod: 'cash',
        paymentStatus: 'unpaid',
        total: 18000,
      ),
    );
    store.viewModel.repository.upsertOrder(order);

    await tester.pumpWidget(
      const MaterialApp(home: OrderSuccessScreen(orderId: 'ord-cash-1')),
    );

    expect(find.text('Pesanan Berhasil Dibuat!'), findsOneWidget);
    expect(find.text('1x Kopi Susu Wong Kito'), findsOneWidget);
    expect(find.text('Rp18.000'), findsWidgets);
    expect(find.text('Lihat Status Pesanan'), findsOneWidget);
    expect(find.text('Kembali ke Home'), findsOneWidget);
  });

  testWidgets('sukses QRIS menampilkan status pembayaran setelah lunas dari backend',
      (tester) async {
    final store = OrderStore.instance;
    store.reset();

    final order = Order.fromBackendJson(
      MockBackendHelper.sampleOrderJson(
        id: 'ord-qris-1',
        orderNumber: 'WK-302',
        paymentMethod: 'qris',
        paymentStatus: 'paid',
        paymentTxStatus: 'paid',
        status: 'accepted',
        total: 20000,
      ),
    );
    store.viewModel.repository.upsertOrder(order);

    await tester.pumpWidget(
      const MaterialApp(home: OrderSuccessScreen(orderId: 'ord-qris-1')),
    );

    expect(find.text('Pembayaran Berhasil'), findsOneWidget);
    expect(find.text('Rp20.000'), findsWidgets);
  });
}
