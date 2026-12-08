import 'package:mobile_user/core/storage/token_storage.dart';

/// Penyimpanan in-memory pengganti flutter_secure_storage untuk unit test.
class InMemorySecureStore implements SecureKeyValueStore {
  final Map<String, String> values = {};

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}
