import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../profile/models/profile.dart';
import '../../profile/repositories/profile_repository.dart';
import '../models/auth_models.dart';
import '../models/auth_user.dart';
import '../repositories/auth_repository.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthRepository repository;

  AuthViewModel(this.repository) {
    _currentUser = repository.currentUser;
  }

  AuthUser? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;
  String? _devOtp;
  int? _otpExpiresInMinutes;

  AuthUser? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  /// Hanya terisi apabila backend mengembalikan `devOtp` (development mode).
  String? get devOtp => _devOtp;
  int? get otpExpiresInMinutes => _otpExpiresInMinutes;

  bool get hasUser => _currentUser != null;
  bool get hasActiveSession => repository.currentUser != null;

  // VALIDATORS (diselaraskan dengan backend)

  String? validateLoginIdentifier(String value) =>
      AuthValidators.validateLoginIdentifier(value);

  String? validateEmail(String value) => AuthValidators.validateEmail(value);

  String? validateUsername(String value) =>
      AuthValidators.validateUsername(value);

  String? validatePersonName(String value, {bool required = false}) =>
      AuthValidators.validatePersonName(value, required: required);

  String? validatePhone(String value, {bool required = false}) =>
      AuthValidators.validatePhone(value, required: required);

  String? validateLoginPassword(String value) =>
      AuthValidators.validateLoginPassword(value);

  String? validateStrongPassword(String value) =>
      AuthValidators.validateStrongPassword(value);

  String? validateOtp(String value) => AuthValidators.validateOtp(value);

  bool isPasswordStrong(String password) =>
      AuthValidators.isStrongPassword(password);

  bool passwordsMatch(String password, String confirmation) =>
      password.isNotEmpty &&
      confirmation.isNotEmpty &&
      password == confirmation;

  // SESSION RESTORE

  Future<bool> restoreSession() async {
    if (_isLoading) return false;
    _setLoading(true);
    try {
      final user = await repository.restoreSession();
      _currentUser = user;
      if (user != null) {
        _syncProfile(user);
      }
      _isLoading = false;
      notifyListeners();
      return user != null;
    } catch (_) {
      _currentUser = null;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // LOGIN

  Future<bool> login({
    required String identifier,
    required String password,
  }) async {
    if (_isLoading) return false;

    final idError = validateLoginIdentifier(identifier);
    if (idError != null) {
      _errorMessage = idError;
      notifyListeners();
      return false;
    }

    final passwordError = validateLoginPassword(password);
    if (passwordError != null) {
      _errorMessage = passwordError;
      notifyListeners();
      return false;
    }

    _setLoading(true);
    try {
      final user = await repository.login(
        identifier: identifier,
        password: password,
      );
      _currentUser = user;
      _syncProfile(user);
      _isLoading = false;
      _successMessage = 'Login berhasil! Selamat datang, ${user.displayName}.';
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _fail(e.message);
      return false;
    } catch (_) {
      _fail('Login gagal. Silakan coba kembali.');
      return false;
    }
  }

  // REGISTER

  Future<bool> register({
    String? name,
    required String username,
    required String email,
    String phone = '',
    required String password,
  }) async {
    if (_isLoading) return false;

    final nameError = validatePersonName(name ?? '', required: false);
    if (nameError != null) {
      _errorMessage = nameError;
      notifyListeners();
      return false;
    }

    final usernameError = validateUsername(username);
    if (usernameError != null) {
      _errorMessage = usernameError;
      notifyListeners();
      return false;
    }

    final emailError = validateEmail(email);
    if (emailError != null) {
      _errorMessage = emailError;
      notifyListeners();
      return false;
    }

    final phoneError = validatePhone(phone, required: false);
    if (phoneError != null) {
      _errorMessage = phoneError;
      notifyListeners();
      return false;
    }

    final passwordError = validateStrongPassword(password);
    if (passwordError != null) {
      _errorMessage = passwordError;
      notifyListeners();
      return false;
    }

    _setLoading(true);
    try {
      final user = await repository.register(
        name: name,
        username: username,
        email: email,
        phone: phone,
        password: password,
      );
      _currentUser = user;
      _syncProfile(user);
      _isLoading = false;
      _successMessage = 'Akun berhasil dibuat! Selamat datang di Warkop Wong Kito.';
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _fail(e.message);
      return false;
    } catch (_) {
      _fail('Registrasi gagal. Silakan coba kembali.');
      return false;
    }
  }

  // FORGOT PASSWORD (OTP)

  Future<bool> requestPasswordResetOtp(String email) async {
    if (_isLoading) return false;

    final emailError = validateEmail(email);
    if (emailError != null) {
      _errorMessage = emailError;
      notifyListeners();
      return false;
    }

    _setLoading(true);
    _devOtp = null;
    _otpExpiresInMinutes = null;

    try {
      final result = await repository.forgotPassword(email);
      _devOtp = result.devOtp;
      _otpExpiresInMinutes = result.expiresInMinutes;
      _isLoading = false;
      _successMessage = result.message;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _fail(e.message);
      return false;
    } catch (_) {
      _fail('Gagal mengirim kode OTP. Silakan coba kembali.');
      return false;
    }
  }

  // RESET PASSWORD (OTP)

  Future<bool> resetPassword({
    required String email,
    required String otpCode,
    required String newPassword,
  }) async {
    if (_isLoading) return false;

    final emailError = validateEmail(email);
    if (emailError != null) {
      _errorMessage = emailError;
      notifyListeners();
      return false;
    }

    final otpError = validateOtp(otpCode);
    if (otpError != null) {
      _errorMessage = otpError;
      notifyListeners();
      return false;
    }

    final passwordError = validateStrongPassword(newPassword);
    if (passwordError != null) {
      _errorMessage = passwordError;
      notifyListeners();
      return false;
    }

    _setLoading(true);
    try {
      final message = await repository.resetPassword(
        email: email,
        otpCode: otpCode,
        newPassword: newPassword,
      );
      _isLoading = false;
      _successMessage = message;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _fail(e.message);
      return false;
    } catch (_) {
      _fail('Gagal memperbarui password. Silakan coba kembali.');
      return false;
    }
  }

  // LOGOUT

  Future<void> logout() async {
    if (_isLoading) return;
    _setLoading(true);
    try {
      await repository.logout();
    } finally {
      _currentUser = null;
      _isLoading = false;
      notifyListeners();
    }
  }

  // STATE MANAGEMENT

  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  void _fail(String message) {
    _isLoading = false;
    _errorMessage = message;
    notifyListeners();
  }

  void _syncProfile(AuthUser user) {
    ProfileRepository.instance.updateProfile(
      Profile(
        name: user.displayName,
        description: 'Kelola informasi akun Anda',
        username: user.username,
        email: user.email,
        phone: user.phone,
      ),
    );
  }
}
