import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_user/core/storage/token_storage.dart';

import 'fakes.dart';

void main() {
  group('TokenStorage', () {
    late InMemorySecureStore store;
    late TokenStorage storage;

    setUp(() {
      store = InMemorySecureStore();
      storage = TokenStorage(store: store);
    });

    test('menyimpan dan membaca access token', () async {
      await storage.saveAccessToken('abc.def.ghi');
      expect(await storage.readAccessToken(), 'abc.def.ghi');
      expect(await storage.hasAccessToken(), isTrue);
      expect(store.values.keys, [TokenStorage.accessTokenKey]);
    });

    test('mengembalikan null bila belum ada token', () async {
      expect(await storage.readAccessToken(), isNull);
      expect(await storage.hasAccessToken(), isFalse);
    });

    test('menghapus token saat logout', () async {
      await storage.saveAccessToken('token-1');
      await storage.deleteAccessToken();
      expect(await storage.readAccessToken(), isNull);
      expect(store.values, isEmpty);
    });

    test('menolak token kosong', () async {
      expect(() => storage.saveAccessToken('   '), throwsArgumentError);
      expect(store.values, isEmpty);
    });

    test('hanya menyimpan satu key (tidak menyimpan password)', () async {
      await storage.saveAccessToken('token-2');
      expect(store.values.length, 1);
      expect(store.values.keys.single, contains('access_token'));
    });
  });
}
