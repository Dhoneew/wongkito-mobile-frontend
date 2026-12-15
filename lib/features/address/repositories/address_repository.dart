import '../../../core/network/api_client.dart';
import '../../../core/network/app_services.dart';
import '../../../core/network/json_parser.dart';
import '../models/address.dart';

class AddressRepository {
  final ApiClient? _customClient;
  final List<Address> _addresses = [];

  AddressRepository({ApiClient? apiClient}) : _customClient = apiClient;

  ApiClient get _client => _customClient ?? AppServices.apiClient;

  List<Address> getAddresses() => List.unmodifiable(_addresses);

  /// GET /api/customer/addresses
  Future<List<Address>> fetchAddresses() async {
    final map = await _client.getMap(
      '/api/customer/addresses',
      authenticated: true,
    );
    final rawList = JsonParser.asList(map['addresses']);
    final parsed = rawList
        .map((e) => Address.fromJson(JsonParser.asMap(e)))
        .toList();
    _addresses
      ..clear()
      ..addAll(parsed);
    return List.unmodifiable(_addresses);
  }

  /// POST /api/customer/addresses
  Future<Address> createAddress(Address address) async {
    final raw = await _client.post(
      '/api/customer/addresses',
      body: address.toRequestJson(),
      authenticated: true,
    );
    final created = Address.fromJson(
      JsonParser.asMap(JsonParser.asMap(raw)['address']),
    );
    if (created.isPrimary) {
      _clearPrimaryFlags();
    }
    _addresses.insert(0, created);
    return created;
  }

  /// PUT /api/customer/addresses/:id
  Future<Address> updateAddressRemote(Address address) async {
    final raw = await _client.put(
      '/api/customer/addresses/${address.id}',
      body: address.toRequestJson(),
      authenticated: true,
    );
    final updated = Address.fromJson(
      JsonParser.asMap(JsonParser.asMap(raw)['address']),
    );
    if (updated.isPrimary) {
      _clearPrimaryFlags();
    }
    final index = _addresses.indexWhere((a) => a.id == updated.id);
    if (index == -1) {
      _addresses.insert(0, updated);
    } else {
      _addresses[index] = updated;
    }
    return updated;
  }

  /// DELETE /api/customer/addresses/:id
  Future<void> deleteAddressRemote(String id) async {
    await _client.delete(
      '/api/customer/addresses/$id',
      authenticated: true,
    );
    _addresses.removeWhere((a) => a.id == id);
  }

  /// PATCH /api/customer/addresses/:id/primary
  Future<Address> setPrimaryAddressRemote(String id) async {
    final raw = await _client.patch(
      '/api/customer/addresses/$id/primary',
      authenticated: true,
    );
    final updated = Address.fromJson(
      JsonParser.asMap(JsonParser.asMap(raw)['address']),
    );
    _clearPrimaryFlags();
    final index = _addresses.indexWhere((a) => a.id == updated.id);
    if (index != -1) {
      _addresses[index] = updated;
    }
    return updated;
  }

  void _clearPrimaryFlags() {
    for (var i = 0; i < _addresses.length; i++) {
      _addresses[i] = _addresses[i].copyWith(isPrimary: false);
    }
  }

  void reset() {
    _addresses.clear();
  }
}
