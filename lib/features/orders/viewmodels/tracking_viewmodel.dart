import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/order.dart';
import '../repositories/order_repository.dart';

/// ViewModel tracking pesanan berbasis status nyata dari backend
/// (`GET /api/customer/orders/:id`). Tidak ada simulasi progres status lokal.
class TrackingViewModel extends ChangeNotifier {
  static const List<String> backendFlow = [
    'pending',
    'accepted',
    'processing',
    'ready',
    'completed',
  ];

  final OrderRepository repository;
  final String orderId;

  TrackingViewModel({required this.repository, required this.orderId});

  bool _isLoading = false;
  String? _errorMessage;
  Timer? _pollTimer;
  bool _disposed = false;

  Order? get order => repository.getOrderById(orderId);

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isOrderFound => order != null;

  String get backendStatus => order?.backendStatus ?? 'pending';
  String get status => order?.status ?? 'Pesanan Tidak Ditemukan';

  bool get isPending => backendStatus == 'pending';
  bool get isAccepted => backendStatus == 'accepted';
  bool get isProcessing => backendStatus == 'processing';
  bool get isReady => backendStatus == 'ready';
  bool get isCompleted => backendStatus == 'completed';
  bool get isCancelled => backendStatus == 'cancelled';
  bool get isTerminal => isCompleted || isCancelled;

  int get currentStepIndex {
    final idx = backendFlow.indexOf(backendStatus);
    return idx == -1 ? 0 : idx;
  }

  int get total => order?.price ?? 0;
  String get items => order?.items ?? '';
  String get orderNumber => order?.orderNumber ?? orderId;
  String get orderType => order?.orderType ?? '';
  String get tableNumber => order?.tableNumber ?? '';
  String get paymentMethod => order?.paymentMethod ?? '';
  String get paymentStatus => order?.paymentStatus ?? '';
  String get note => order?.note ?? '';
  List<Map<String, dynamic>> get details => order?.details ?? const [];

  Future<void> fetchStatus({bool silent = false}) async {
    if (_disposed) return;
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      await repository.fetchOrderDetail(orderId);
      _errorMessage = null;
      if (isTerminal) {
        stopPolling();
      }
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Gagal memperbarui status pesanan.';
    } finally {
      if (!_disposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Polling terkendali ke backend (default 8 detik) sampai status terminal.
  void startPolling({Duration interval = const Duration(seconds: 8)}) {
    stopPolling();
    if (isTerminal) return;
    _pollTimer = Timer.periodic(interval, (_) {
      if (_disposed || isTerminal) {
        stopPolling();
        return;
      }
      fetchStatus(silent: true);
    });
  }

  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  @override
  void dispose() {
    _disposed = true;
    stopPolling();
    super.dispose();
  }
}
