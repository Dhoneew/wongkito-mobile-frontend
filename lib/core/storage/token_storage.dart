import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraksi penyimpanan key-value aman (memudahkan pengujian tanpa
/// platform channel).
abstract class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Implementasi produksi berbasis `flutter_secure_storage`
/// (Android Keystore / iOS Keychain / DPAPI Windows).
class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  final FlutterSecureStorage _storage;

  FlutterSecureKeyValueStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Penyimpanan access token **Customer** (Bearer).
///
/// - Hanya menyimpan access token, tidak pernah password.
/// - Tidak berhubungan dengan session cookie staff (`wk_session`).
/// - Tidak pernah mencetak token ke log.
class TokenStorage {
  static const String accessTokenKey = 'wkm_customer_access_token';

  final SecureKeyValueStore _store;

  TokenStorage({SecureKeyValueStore? store})
      : _store = store ?? FlutterSecureKeyValueStore();

  Future<void> saveAccessToken(String token) async {
    final value = token.trim();
    if (value.isEmpty) {
      throw ArgumentError('Access token tidak boleh kosong');
    }
    await _store.write(accessTokenKey, value);
  }

  Future<String?> readAccessToken() async {
    final value = await _store.read(accessTokenKey);
    if (value == null || value.trim().isEmpty) return null;
    return value;
  }

  Future<bool> hasAccessToken() async => (await readAccessToken()) != null;

  /// Dipanggil saat logout atau ketika token tidak lagi valid.
  Future<void> deleteAccessToken() => _store.delete(accessTokenKey);
}
