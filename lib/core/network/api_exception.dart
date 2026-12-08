/// Jenis kegagalan yang dapat terjadi saat memanggil backend.
enum ApiErrorType {
  /// Tidak ada koneksi / host tidak dapat dihubungi.
  network,

  /// Request melebihi batas waktu.
  timeout,

  /// Backend membalas dengan status non-2xx.
  http,

  /// Body respons bukan JSON valid atau bentuknya tidak sesuai.
  parsing,

  /// Kegagalan lain yang tidak terduga.
  unknown,
}

/// Exception terpusat untuk seluruh error komunikasi API.
///
/// Pesan tidak pernah memuat token atau header Authorization.
class ApiException implements Exception {
  final ApiErrorType type;
  final String message;

  /// HTTP status code (hanya untuk [ApiErrorType.http]).
  final int? statusCode;

  /// Nilai header `Retry-After` dalam detik (umumnya pada 423/429).
  final int? retryAfterSeconds;

  const ApiException({
    required this.type,
    required this.message,
    this.statusCode,
    this.retryAfterSeconds,
  });

  factory ApiException.network([String? message]) => ApiException(
        type: ApiErrorType.network,
        message: message ??
            'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      );

  factory ApiException.timeout() => const ApiException(
        type: ApiErrorType.timeout,
        message: 'Permintaan ke server melebihi batas waktu. Coba lagi.',
      );

  factory ApiException.parsing([String? message]) => ApiException(
        type: ApiErrorType.parsing,
        message: message ?? 'Respons server tidak valid.',
      );

  factory ApiException.unknown([String? message]) => ApiException(
        type: ApiErrorType.unknown,
        message: message ?? 'Terjadi kesalahan yang tidak terduga.',
      );

  bool get isNetworkError => type == ApiErrorType.network;
  bool get isTimeout => type == ApiErrorType.timeout;
  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isConflict => statusCode == 409;
  bool get isLocked => statusCode == 423;
  bool get isRateLimited => statusCode == 429;
  bool get isServerError => statusCode != null && statusCode! >= 500;

  /// Pesan default per status jika backend tidak mengirim `{ "error": ... }`.
  static String defaultMessageForStatus(int statusCode) {
    switch (statusCode) {
      case 400:
        return 'Permintaan tidak valid.';
      case 401:
        return 'Sesi Anda telah berakhir. Silakan masuk kembali.';
      case 403:
        return 'Anda tidak memiliki akses.';
      case 404:
        return 'Data tidak ditemukan.';
      case 409:
        return 'Permintaan bertentangan dengan data saat ini.';
      case 423:
        return 'Akun sementara dikunci. Coba lagi nanti.';
      case 429:
        return 'Terlalu banyak permintaan. Coba lagi nanti.';
      case 502:
      case 503:
        return 'Layanan sedang tidak tersedia. Coba lagi nanti.';
      default:
        if (statusCode >= 500) return 'Terjadi kesalahan pada server.';
        return 'Permintaan gagal (HTTP $statusCode).';
    }
  }

  @override
  String toString() {
    final status = statusCode == null ? '' : ' [$statusCode]';
    return 'ApiException(${type.name}$status): $message';
  }
}
