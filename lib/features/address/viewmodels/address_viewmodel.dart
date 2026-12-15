import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/address.dart';
import '../repositories/address_repository.dart';

class AddressViewModel extends ChangeNotifier {
  final AddressRepository repository;

  AddressViewModel(this.repository);

  static final AddressViewModel shared = AddressViewModel(AddressRepository());

  List<Address> _addresses = [];
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  List<Address> get addresses => _addresses;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  Future<void> loadAddresses() async {
    if (_isLoading) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _addresses = await repository.fetchAddresses();
      _isLoading = false;
      notifyListeners();
    } on ApiException catch (e) {
      _addresses = repository.getAddresses();
      _isLoading = false;
      _errorMessage = e.message;
      notifyListeners();
    } catch (_) {
      _addresses = repository.getAddresses();
      _isLoading = false;
      _errorMessage = 'Gagal memuat daftar alamat.';
      notifyListeners();
    }
  }

  Future<String?> addAddress(Address address) async {
    if (_isSubmitting) return 'Sedang memproses...';
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await repository.createAddress(address);
      _addresses = repository.getAddresses();
      _isSubmitting = false;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      _isSubmitting = false;
      _errorMessage = e.message;
      notifyListeners();
      return e.message;
    } catch (_) {
      _isSubmitting = false;
      const msg = 'Gagal menambah alamat.';
      _errorMessage = msg;
      notifyListeners();
      return msg;
    }
  }

  Future<String?> updateAddress(Address address) async {
    if (_isSubmitting) return 'Sedang memproses...';
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await repository.updateAddressRemote(address);
      _addresses = repository.getAddresses();
      _isSubmitting = false;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      _isSubmitting = false;
      _errorMessage = e.message;
      notifyListeners();
      return e.message;
    } catch (_) {
      _isSubmitting = false;
      const msg = 'Gagal memperbarui alamat.';
      _errorMessage = msg;
      notifyListeners();
      return msg;
    }
  }

  Future<String?> deleteAddress(String id) async {
    if (_isSubmitting) return 'Sedang memproses...';
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await repository.deleteAddressRemote(id);
      _addresses = repository.getAddresses();
      _isSubmitting = false;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      _isSubmitting = false;
      _errorMessage = e.message;
      notifyListeners();
      return e.message;
    } catch (_) {
      _isSubmitting = false;
      const msg = 'Gagal menghapus alamat.';
      _errorMessage = msg;
      notifyListeners();
      return msg;
    }
  }

  Future<String?> setPrimaryAddress(String id) async {
    if (_isSubmitting) return 'Sedang memproses...';
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await repository.setPrimaryAddressRemote(id);
      _addresses = repository.getAddresses();
      _isSubmitting = false;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      _isSubmitting = false;
      _errorMessage = e.message;
      notifyListeners();
      return e.message;
    } catch (_) {
      _isSubmitting = false;
      const msg = 'Gagal mengatur alamat utama.';
      _errorMessage = msg;
      notifyListeners();
      return msg;
    }
  }

  void reset() {
    repository.reset();
    _addresses = [];
    _errorMessage = null;
    _isLoading = false;
    _isSubmitting = false;
    notifyListeners();
  }
}
