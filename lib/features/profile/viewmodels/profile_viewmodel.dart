import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../auth/models/auth_models.dart';
import '../models/profile.dart';
import '../models/profile_menu_item.dart';
import '../repositories/profile_repository.dart';

class ProfileViewModel extends ChangeNotifier {
  final ProfileRepository repository;

  ProfileViewModel(this.repository);

  Profile? _profile;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  Profile? get profile => _profile;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  List<ProfileMenuItem> get menus => repository.getProfileMenus();

  void loadProfile() {
    _profile = repository.getProfile();
    notifyListeners();
  }

  Future<void> fetchProfile() async {
    if (_isLoading) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await repository.fetchProfileRemote();
      _isLoading = false;
      notifyListeners();
    } on ApiException catch (e) {
      _isLoading = false;
      _errorMessage = e.message;
      notifyListeners();
    } catch (_) {
      _isLoading = false;
      _errorMessage = 'Gagal memuat profil.';
      notifyListeners();
    }
  }

  /// Menyimpan perubahan profil ke `PATCH /api/customer/me` (dan bila
  /// `newPassword` diisi, juga memanggil `POST /api/customer/auth/password`).
  /// Mengembalikan `null` jika sukses, atau pesan error jika gagal.
  Future<String?> saveProfileRemote({
    required String name,
    required String username,
    required String email,
    String phone = '',
    String currentPassword = '',
    String newPassword = '',
    String confirmPassword = '',
  }) async {
    if (_isSaving) return 'Sedang menyimpan...';

    final nameError = AuthValidators.validatePersonName(name, required: true);
    if (nameError != null) return nameError;

    final usernameError = AuthValidators.validateUsername(username);
    if (usernameError != null) return usernameError;

    final emailError = AuthValidators.validateEmail(email);
    if (emailError != null) return emailError;

    final phoneError = AuthValidators.validatePhone(phone, required: false);
    if (phoneError != null) return phoneError;

    final wantsPasswordChange =
        newPassword.isNotEmpty || confirmPassword.isNotEmpty;
    if (wantsPasswordChange) {
      if (currentPassword.isEmpty) {
        return 'Password saat ini wajib diisi untuk mengubah password.';
      }
      final pwError = AuthValidators.validateStrongPassword(newPassword);
      if (pwError != null) return pwError;
      if (newPassword != confirmPassword) {
        return 'Konfirmasi password tidak cocok.';
      }
    }

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await repository.updateProfileRemote(
        name: name,
        username: username,
        email: email,
        phone: phone,
      );

      if (wantsPasswordChange) {
        await repository.changePasswordRemote(
          currentPassword: currentPassword,
          newPassword: newPassword,
        );
      }

      _isSaving = false;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      _isSaving = false;
      _errorMessage = e.message;
      notifyListeners();
      return e.message;
    } catch (_) {
      _isSaving = false;
      const msg = 'Gagal menyimpan perubahan profil.';
      _errorMessage = msg;
      notifyListeners();
      return msg;
    }
  }
}
