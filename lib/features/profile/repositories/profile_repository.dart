import '../../auth/models/auth_user.dart';
import '../../auth/repositories/auth_repository.dart';
import '../models/profile.dart';
import '../models/profile_menu_item.dart';

class ProfileRepository {
  ProfileRepository._internal([this._authRepository]);

  static final ProfileRepository instance = ProfileRepository._internal();

  factory ProfileRepository.custom({required AuthRepository authRepository}) =>
      ProfileRepository._internal(authRepository);

  final AuthRepository? _authRepository;
  AuthRepository get _auth => _authRepository ?? AuthRepository();

  static const _defaultProfile = Profile(
    name: 'Pelanggan Wong Kito',
    description: 'Kelola informasi akun Anda',
    username: '',
    email: '',
    phone: '',
  );

  Profile _profile = _defaultProfile;

  Profile getProfile() => _profile;

  List<ProfileMenuItem> getProfileMenus() {
    return const [
      ProfileMenuItem(title: 'Edit Profil', action: 'edit_profile'),
      ProfileMenuItem(title: 'Alamat', action: 'address'),
      ProfileMenuItem(title: 'Riwayat Pesanan', action: 'order_history'),
      ProfileMenuItem(title: 'Notifikasi', action: 'notification'),
      ProfileMenuItem(title: 'Bantuan', action: 'help'),
      ProfileMenuItem(title: 'Keluar', action: 'logout'),
    ];
  }

  void updateProfile(Profile profile) {
    _profile = profile;
  }

  Profile _fromAuthUser(AuthUser user) => Profile(
        name: user.displayName,
        description: 'Kelola informasi akun Anda',
        username: user.username,
        email: user.email,
        phone: user.phone,
      );

  /// GET /api/customer/me
  Future<Profile> fetchProfileRemote() async {
    final user = await _auth.fetchCurrentUser();
    _profile = _fromAuthUser(user);
    return _profile;
  }

  /// PATCH /api/customer/me
  Future<Profile> updateProfileRemote({
    required String name,
    required String username,
    required String email,
    required String phone,
  }) async {
    final user = await _auth.updateProfile(
      name: name,
      username: username,
      email: email,
      phone: phone,
    );
    _profile = _fromAuthUser(user);
    return _profile;
  }

  /// POST /api/customer/auth/password
  Future<void> changePasswordRemote({
    required String currentPassword,
    required String newPassword,
  }) =>
      _auth.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );

  void reset() {
    _profile = _defaultProfile;
  }
}
