import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/app_services.dart';
import '../../../core/network/json_parser.dart';
import '../../../core/storage/token_storage.dart';
import '../models/auth_models.dart';
import '../models/auth_user.dart';

class AuthRepository {
  AuthRepository._internal({
    ApiClient? apiClient,
    TokenStorage? tokenStorage,
  })  : _customClient = apiClient,
        _customTokenStorage = tokenStorage;

  static final AuthRepository _instance = AuthRepository._internal();

  factory AuthRepository() => _instance;

  /// Konstruktor khusus pengujian agar bisa menyuntikkan mock [ApiClient]
  /// dan fake [TokenStorage] tanpa menyentuh singleton global.
  factory AuthRepository.custom({
    required ApiClient apiClient,
    required TokenStorage tokenStorage,
  }) =>
      AuthRepository._internal(
        apiClient: apiClient,
        tokenStorage: tokenStorage,
      );

  final ApiClient? _customClient;
  final TokenStorage? _customTokenStorage;

  ApiClient get _client => _customClient ?? AppServices.apiClient;
  TokenStorage get _tokenStorage =>
      _customTokenStorage ?? AppServices.tokenStorage;

  AuthUser? _currentUser;

  AuthUser? get currentUser => _currentUser;

  /// POST /api/customer/auth/register
  /// Backend mengembalikan `{ token, expiresAt, user }` (201) sehingga
  /// pendaftaran langsung membuat sesi Bearer customer.
  Future<AuthUser> register({
    String? name,
    required String username,
    required String email,
    String phone = '',
    required String password,
  }) async {
    final payload = <String, dynamic>{
      'username': username.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'password': password,
      if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
    };

    final raw = await _client.post(
      '/api/customer/auth/register',
      body: payload,
      authenticated: false,
    );
    final map = JsonParser.asMap(raw);
    final session = _parseSession(map);
    await _tokenStorage.saveAccessToken(session.token);
    _currentUser = session.user;
    return session.user;
  }

  /// POST /api/customer/auth/login
  /// Mendukung login menggunakan email atau username melalui field `identifier`.
  Future<AuthUser> login({
    required String identifier,
    required String password,
  }) async {
    final raw = await _client.post(
      '/api/customer/auth/login',
      body: {
        'identifier': identifier.trim(),
        'password': password,
      },
      authenticated: false,
    );
    final map = JsonParser.asMap(raw);
    final session = _parseSession(map);
    await _tokenStorage.saveAccessToken(session.token);
    _currentUser = session.user;
    return session.user;
  }

  /// GET /api/customer/me
  /// Memerlukan Bearer token customer. Jika 401, token lokal dibersihkan.
  Future<AuthUser> fetchCurrentUser() async {
    try {
      final map = await _client.getMap('/api/customer/me', authenticated: true);
      final userRaw = JsonParser.asMap(map['user']);
      final user = AuthUser.fromJson(userRaw);
      _currentUser = user;
      return user;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await clearLocalSession();
      }
      rethrow;
    }
  }

  /// Memulihkan sesi saat aplikasi dibuka kembali.
  /// Mengembalikan [AuthUser] jika token tersimpan dan valid di backend,
  /// atau `null` jika belum login / sesi kedaluwarsa / tidak ada jaringan.
  Future<AuthUser?> restoreSession() async {
    final hasToken = await _tokenStorage.hasAccessToken();
    if (!hasToken) {
      _currentUser = null;
      return null;
    }
    try {
      return await fetchCurrentUser();
    } on ApiException {
      return null;
    }
  }

  /// PATCH /api/customer/me
  Future<AuthUser> updateProfile({
    required String name,
    required String username,
    required String email,
    required String phone,
  }) async {
    final raw = await _client.patch(
      '/api/customer/me',
      body: {
        'name': name.trim(),
        'username': username.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
      },
      authenticated: true,
    );
    final map = JsonParser.asMap(raw);
    final user = AuthUser.fromJson(JsonParser.asMap(map['user']));
    _currentUser = user;
    return user;
  }

  /// POST /api/customer/auth/password
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _client.post(
      '/api/customer/auth/password',
      body: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
      authenticated: true,
    );
  }

  /// POST /api/customer/auth/forgot-password
  Future<ForgotPasswordResponse> forgotPassword(String email) async {
    final raw = await _client.post(
      '/api/customer/auth/forgot-password',
      body: {'email': email.trim()},
      authenticated: false,
    );
    final map = JsonParser.asMap(raw);
    return ForgotPasswordResponse.fromJson(map);
  }

  /// POST /api/customer/auth/reset-password
  Future<String> resetPassword({
    required String email,
    required String otpCode,
    required String newPassword,
  }) async {
    final raw = await _client.post(
      '/api/customer/auth/reset-password',
      body: {
        'email': email.trim(),
        'otpCode': otpCode.trim(),
        'newPassword': newPassword,
      },
      authenticated: false,
    );
    final map = JsonParser.asMap(raw);
    return (map['message'] ?? 'Password berhasil diperbarui. Silakan login kembali.')
        .toString();
  }

  /// POST /api/customer/auth/logout
  /// Memanggil endpoint backend (best-effort) dan selalu menghapus token lokal.
  Future<void> logout() async {
    try {
      if (await _tokenStorage.hasAccessToken()) {
        await _client.post('/api/customer/auth/logout', authenticated: true);
      }
    } on ApiException {
      // Tetap lanjut menghapus sesi lokal walau server menolak/offline.
    } finally {
      await clearLocalSession();
    }
  }

  Future<void> clearLocalSession() async {
    _currentUser = null;
    await _tokenStorage.deleteAccessToken();
  }

  AuthSessionResponse _parseSession(Map<String, dynamic> map) {
    try {
      final session = AuthSessionResponse.fromJson(map);
      if (session.token.trim().isEmpty) {
        throw ApiException.parsing('Token sesi tidak ditemukan pada respons server.');
      }
      return session;
    } on FormatException {
      throw ApiException.parsing('Format respons autentikasi tidak sesuai.');
    }
  }
}
