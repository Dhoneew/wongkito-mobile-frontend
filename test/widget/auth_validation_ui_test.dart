import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/features/auth/views/forgot_password_page.dart';
import 'package:mobile_user/features/auth/views/register_page.dart';

void main() {
  testWidgets(
    'ForgotPasswordPage menampilkan validasi email kosong dan format tidak valid',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: ForgotPasswordPage()));

      await tester.tap(find.text('Kirim Kode OTP'));
      await tester.pumpAndSettle();
      expect(find.text('Email wajib diisi'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'bukan-email');
      await tester.tap(find.text('Kirim Kode OTP'));
      await tester.pumpAndSettle();
      expect(find.text('Format email tidak valid'), findsOneWidget);
    },
  );

  testWidgets(
    'ResetPasswordPage menampilkan error jika OTP kosong atau password tidak cocok',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: ResetPasswordPage(email: 'dhoni@wkm.id')),
      );

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '123456');
      await tester.enterText(fields.at(1), 'StrongPass!1');
      await tester.enterText(fields.at(2), 'BedaPass!1');

      await tester.ensureVisible(find.text('Simpan Password'));
      await tester.tap(find.text('Simpan Password'));
      await tester.pumpAndSettle();

      expect(find.text('Konfirmasi password tidak cocok'), findsOneWidget);
    },
  );

  testWidgets(
    'RegisterPage menampilkan validasi seluruh input wajib saat submit kosong',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: RegisterPage()));

      await tester.ensureVisible(find.text('Daftar'));
      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();

      expect(find.text('Username wajib diisi'), findsOneWidget);
      expect(find.text('Email wajib diisi'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi'), findsOneWidget);
      expect(find.text('Konfirmasi password wajib diisi'), findsOneWidget);
    },
  );
}
