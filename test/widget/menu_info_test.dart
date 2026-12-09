import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/features/menu/views/menu_screen.dart';

import '../core/mock_backend.dart';

void main() {
  testWidgets(
    'Info Menu menampilkan katalog warkop dan aksi muat ulang bekerja',
    (tester) async {
      final repo = MockBackendHelper.createCatalogRepository();
      await tester.pumpWidget(
        MaterialApp(home: MenuScreen(repository: repo)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Semua (7)', skipOffstage: false), findsOneWidget);
      expect(find.text('Kopi (3)', skipOffstage: false), findsOneWidget);

      await tester.tap(find.byTooltip('Info Menu'));
      await tester.pumpAndSettle();

      expect(find.text('Katalog Menu Warkop'), findsOneWidget);
      expect(find.text('Status Koneksi Internet'), findsNothing);

      await tester.tap(find.text('Muat Ulang Menu'));
      await tester.pumpAndSettle();

      expect(find.text('Katalog menu sudah diperbarui.'), findsOneWidget);
    },
  );
}
