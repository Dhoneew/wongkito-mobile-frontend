import '../config/api_config.dart';
import '../storage/token_storage.dart';
import 'api_client.dart';

/// Penyedia singleton untuk fondasi jaringan Tahap 1 agar seluruh repository
/// memakai satu [ApiConfig], [TokenStorage], dan [ApiClient] yang sama.
///
/// Mendukung [configure] untuk injeksi mock/fake pada pengujian.
class AppServices {
  AppServices._();

  static ApiConfig _config = ApiConfig.fromEnvironment();
  static TokenStorage _tokenStorage = TokenStorage();
  static ApiClient _apiClient = ApiClient(
    config: _config,
    tokenStorage: _tokenStorage,
  );

  static ApiConfig get config => _config;
  static TokenStorage get tokenStorage => _tokenStorage;
  static ApiClient get apiClient => _apiClient;

  static void configure({
    ApiConfig? config,
    TokenStorage? tokenStorage,
    ApiClient? apiClient,
  }) {
    _config = config ?? _config;
    _tokenStorage = tokenStorage ?? _tokenStorage;
    _apiClient = apiClient ??
        ApiClient(
          config: _config,
          tokenStorage: _tokenStorage,
        );
  }

  static void reset() {
    _config = ApiConfig.fromEnvironment();
    _tokenStorage = TokenStorage();
    _apiClient = ApiClient(
      config: _config,
      tokenStorage: _tokenStorage,
    );
  }
}
