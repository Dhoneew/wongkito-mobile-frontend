import 'auth_user.dart';

class AuthSessionResponse {
  final String token;
  final String expiresAt;
  final AuthUser user;

  const AuthSessionResponse({
    required this.token,
    required this.expiresAt,
    required this.user,
  });

  factory AuthSessionResponse.fromJson(Map<String, dynamic> json) {
    final userRaw = json['user'];
    if (userRaw is! Map<String, dynamic>) {
      throw const FormatException('Data user tidak valid.');
    }
    return AuthSessionResponse(
      token: (json['token'] ?? '').toString(),
      expiresAt: (json['expiresAt'] ?? '').toString(),
      user: AuthUser.fromJson(userRaw),
    );
  }
}

class ForgotPasswordResponse {
  final String message;
  final String? devOtp;
  final int? expiresInMinutes;

  const ForgotPasswordResponse({
    required this.message,
    this.devOtp,
    this.expiresInMinutes,
  });

  factory ForgotPasswordResponse.fromJson(Map<String, dynamic> json) {
    final rawDevOtp = json['devOtp'];
    final rawExp = json['expiresInMinutes'];
    return ForgotPasswordResponse(
      message: (json['message'] ??
              'Jika email terdaftar, kode OTP reset password telah dikirim.')
          .toString(),
      devOtp: rawDevOtp is String && rawDevOtp.trim().isNotEmpty
          ? rawDevOtp.trim()
          : null,
      expiresInMinutes: rawExp is num ? rawExp.toInt() : null,
    );
  }
}

/// Validasi input autentikasi yang diselaraskan 1:1 dengan validator backend
/// (`customer-auth.validator.ts`, `password.ts`, `phone.ts`, `name.ts`).
class AuthValidators {
  AuthValidators._();

  static const int minPasswordLength = 8;
  static const int maxPasswordLength = 128;
  static const int maxNameLength = 100;
  static const int minPhoneDigits = 9;
  static const int maxPhoneDigits = 15;

  static final RegExp emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final RegExp usernamePattern = RegExp(r'^[A-Za-z0-9._-]{3,50}$');
  static final RegExp otpPattern = RegExp(r'^\d{6}$');
  static final RegExp phonePattern = RegExp(r'^\+?[0-9][0-9 -]*$');
  static final RegExp digitPattern = RegExp(r'[0-9]');
  static final RegExp upperPattern = RegExp(r'[A-Z]');
  static final RegExp lowerPattern = RegExp(r'[a-z]');
  static final RegExp symbolPattern = RegExp(r'[^A-Za-z0-9\s]');
  static final RegExp whitespacePattern = RegExp(r'\s');
  static final RegExp nameAllowedPattern =
      RegExp(r"^[\p{L}\p{M} .'-]+$", unicode: true);
  static final RegExp nameLetterPattern = RegExp(r'\p{L}', unicode: true);

  static String? validateLoginIdentifier(String value) {
    final v = value.trim();
    if (v.isEmpty) return 'Email atau username wajib diisi';
    if (v.length > 150) return 'Email atau username maksimal 150 karakter';
    return null;
  }

  static String? validateEmail(String value) {
    final email = value.trim();
    if (email.isEmpty) return 'Email wajib diisi';
    if (!emailPattern.hasMatch(email)) return 'Format email tidak valid';
    if (email.length > 150) return 'Email maksimal 150 karakter';
    return null;
  }

  static String? validateUsername(String value) {
    final username = value.trim();
    if (username.isEmpty) return 'Username wajib diisi';
    if (!usernamePattern.hasMatch(username)) {
      return 'Username 3-50 karakter (huruf, angka, titik, _, -)';
    }
    return null;
  }

  static String? validatePersonName(String value, {bool required = true}) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return required ? 'Nama wajib diisi' : null;
    }
    if (digitPattern.hasMatch(trimmed)) {
      return 'Nama tidak boleh berisi angka';
    }
    if (!nameAllowedPattern.hasMatch(trimmed)) {
      return "Nama hanya boleh huruf, spasi, titik (.), apostrof ('), atau (-)";
    }
    if (!nameLetterPattern.hasMatch(trimmed)) {
      return 'Nama harus berisi huruf';
    }
    if (trimmed.length > maxNameLength) {
      return 'Nama maksimal $maxNameLength karakter';
    }
    return null;
  }

  static String? validatePhone(String value, {bool required = false}) {
    final phone = value.trim();
    if (phone.isEmpty) {
      return required ? 'Nomor telepon wajib diisi' : null;
    }
    if (phone.length > 30 || !phonePattern.hasMatch(phone)) {
      return 'Nomor telepon hanya boleh angka (boleh diawali +, spasi, atau -)';
    }
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '').length;
    if (digits < minPhoneDigits || digits > maxPhoneDigits) {
      return 'Nomor telepon harus $minPhoneDigits-$maxPhoneDigits digit angka';
    }
    return null;
  }

  static String? validateLoginPassword(String value) {
    if (value.isEmpty) return 'Kata sandi wajib diisi';
    if (value.length > maxPasswordLength) {
      return 'Password maksimal $maxPasswordLength karakter';
    }
    return null;
  }

  static bool hasMinLength(String p) => p.length >= minPasswordLength;
  static bool hasUpperCase(String p) => upperPattern.hasMatch(p);
  static bool hasLowerCase(String p) => lowerPattern.hasMatch(p);
  static bool hasDigit(String p) => digitPattern.hasMatch(p);
  static bool hasSymbol(String p) => symbolPattern.hasMatch(p);
  static bool hasNoSpaces(String p) => !whitespacePattern.hasMatch(p);

  static bool isStrongPassword(String p) =>
      p.isNotEmpty &&
      p.length <= maxPasswordLength &&
      hasMinLength(p) &&
      hasUpperCase(p) &&
      hasLowerCase(p) &&
      hasDigit(p) &&
      hasSymbol(p) &&
      hasNoSpaces(p);

  static String? validateStrongPassword(String value) {
    if (value.isEmpty) return 'Kata sandi wajib diisi';
    if (value.length > maxPasswordLength) {
      return 'Password maksimal $maxPasswordLength karakter';
    }
    final missing = <String>[];
    if (!hasMinLength(value)) missing.add('minimal $minPasswordLength karakter');
    if (!hasUpperCase(value)) missing.add('huruf besar (A-Z)');
    if (!hasLowerCase(value)) missing.add('huruf kecil (a-z)');
    if (!hasDigit(value)) missing.add('angka (0-9)');
    if (!hasSymbol(value)) missing.add('simbol (!@#-_ dll)');
    if (!hasNoSpaces(value)) missing.add('tanpa spasi');
    if (missing.isEmpty) return null;
    return 'Password harus memuat: ${missing.join(', ')}';
  }

  static String? validateOtp(String value) {
    final otp = value.trim();
    if (otp.isEmpty) return 'Kode OTP wajib diisi';
    if (!otpPattern.hasMatch(otp)) return 'Kode OTP harus 6 digit angka';
    return null;
  }
}
