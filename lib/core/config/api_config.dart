/// Konfigurasi terpusat untuk komunikasi dengan backend Customer API.
///
/// Base URL dapat diganti saat build/run tanpa mengubah kode:
///
/// ```
/// # Android Emulator (default): host mesin dev diakses lewat 10.0.2.2
/// flutter run
///
/// # Perangkat fisik / jaringan lain: isi dengan alamat backend yang valid
/// flutter run --dart-define=API_BASE_URL=http://<alamat-backend>:4000
/// ```
///
/// Tidak ada IP perangkat fisik yang di-hardcode; nilai tersebut wajib
/// diberikan oleh developer melalui `--dart-define`.
class ApiConfig {
  /// Default untuk Android Emulator (alias loopback host mesin dev).
  static const String androidEmulatorBaseUrl = 'https://wongkito-backend.onrender.com';

  /// Nilai dari `--dart-define=API_BASE_URL=...` (kosong jika tidak diisi).
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Timeout default untuk setiap request HTTP.
  static const Duration defaultTimeout = Duration(seconds: 15);

  /// Base URL tanpa trailing slash, contoh: `https://wongkito-backend.onrender.com`.
  final String baseUrl;

  /// Batas waktu tunggu setiap request.
  final Duration requestTimeout;

  ApiConfig({
    String? baseUrl,
    this.requestTimeout = defaultTimeout,
  }) : baseUrl = normalizeBaseUrl(
          (baseUrl == null || baseUrl.trim().isEmpty)
              ? androidEmulatorBaseUrl
              : baseUrl,
        );

  /// Konfigurasi dari environment build (`--dart-define=API_BASE_URL`),
  /// fallback ke [androidEmulatorBaseUrl].
  factory ApiConfig.fromEnvironment({
    Duration requestTimeout = defaultTimeout,
  }) {
    return ApiConfig(baseUrl: _envBaseUrl, requestTimeout: requestTimeout);
  }

  /// Menghapus spasi dan trailing slash, serta memvalidasi skema http/https.
  static String normalizeBaseUrl(String raw) {
    var value = raw.trim();
    while (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      throw ArgumentError.value(
        raw,
        'baseUrl',
        'Base URL harus berupa URL http/https yang valid',
      );
    }
    return value;
  }

  /// Menggabungkan [path] (contoh `/api/customer/menu`) dengan [baseUrl]
  /// dan menambahkan query parameter opsional.
  Uri resolve(String path, [Map<String, dynamic>? queryParameters]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$baseUrl$normalizedPath');
    if (queryParameters == null || queryParameters.isEmpty) return uri;

    final query = <String, String>{
      for (final entry in queryParameters.entries)
        if (entry.value != null) entry.key: entry.value.toString(),
    };
    return uri.replace(
      queryParameters: {...uri.queryParameters, ...query},
    );
  }
}
