import 'dart:convert';

import 'api_exception.dart';

/// Helper parsing JSON yang aman: kegagalan selalu menjadi [ApiException]
/// bertipe [ApiErrorType.parsing], bukan crash `FormatException`/`TypeError`.
class JsonParser {
  const JsonParser._();

  /// Decode body mentah. Body kosong menghasilkan `null`.
  static dynamic decode(String body) {
    if (body.trim().isEmpty) return null;
    try {
      return jsonDecode(body);
    } on FormatException {
      throw ApiException.parsing();
    }
  }

  /// Memastikan nilai berupa JSON object.
  static Map<String, dynamic> asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, v) => MapEntry(key.toString(), v));
    }
    throw ApiException.parsing('Format respons server tidak sesuai (object).');
  }

  /// Memastikan nilai berupa JSON array.
  static List<dynamic> asList(dynamic value) {
    if (value is List) return value;
    throw ApiException.parsing('Format respons server tidak sesuai (array).');
  }

  /// Mengambil pesan error backend dengan format `{ "error": "<pesan>" }`.
  static String? extractErrorMessage(String body) {
    if (body.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) {
        final error = decoded['error'];
        if (error is String && error.trim().isNotEmpty) return error.trim();
        final message = decoded['message'];
        if (message is String && message.trim().isNotEmpty) {
          return message.trim();
        }
      }
    } on FormatException {
      return null;
    }
    return null;
  }
}
