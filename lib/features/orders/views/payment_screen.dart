import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/order_store.dart';
import '../../../theme/wkm_style.dart';
import '../models/order.dart';
import '../viewmodels/order_viewmodel.dart';
import 'order_success_screen.dart';
import 'tracking_screen.dart';

/// Layar pembayaran pesanan (QRIS Demo, QRIS Midtrans Sandbox, dan Bayar di Kasir).
///
/// - `qris_demo`: menampilkan QR ilustratif berlabel `QRIS DEMO` dengan tombol
///   `Simulasikan Pembayaran Berhasil` yang memanggil endpoint backend
///   `POST /api/customer/orders/:id/simulate-qris-demo-payment`.
/// - `qris`: menampilkan QR asli dari `order.payment.qrImageUrl` / `qrString`
///   milik Midtrans Sandbox (tanpa tombol simulasi bayar).
/// - `cash`: menampilkan instruksi pembayaran di kasir.
/// - Status lunas tidak pernah diubah secara lokal oleh Flutter.
class PaymentCodeScreen extends StatefulWidget {
  final String orderId;
  final int totalAmount;
  final OrderViewModel? viewModel;
  final bool enableAutoPolling;

  const PaymentCodeScreen({
    super.key,
    required this.orderId,
    required this.totalAmount,
    this.viewModel,
    this.enableAutoPolling = true,
  });

  @override
  State<PaymentCodeScreen> createState() => _PaymentCodeScreenState();
}

class _PaymentCodeScreenState extends State<PaymentCodeScreen> {
  late final OrderViewModel viewModel;

  Timer? _pollTimer;
  Timer? _countdownTimer;
  int _remainingSeconds = 0;
  bool _isInitialLoading = false;
  bool _isChecking = false;
  bool _manualCheckFeedbackPending = false;
  bool _isSimulating = false;
  bool _isCancelling = false;
  bool _navigatedSuccess = false;
  bool _allowPop = false;
  String? _statusError;
  String? _loggedSandboxQrOrderId;

  @override
  void initState() {
    super.initState();
    viewModel = widget.viewModel ?? OrderStore.instance.viewModel;
    final existing = viewModel.getOrderById(widget.orderId);
    _isInitialLoading = existing == null;
    _syncRemainingFromOrder(existing);
    _logSandboxQrUrlOnce(existing);
    if (widget.enableAutoPolling) {
      _startTimers();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _checkStatus(silent: existing != null);
      }
    });
  }

  void _logSandboxQrUrlOnce(Order? order) {
    if (!kDebugMode || _loggedSandboxQrOrderId == widget.orderId) return;
    final payment = order?.payment;
    if (payment == null || payment.provider != 'midtrans_sandbox') return;
    final qrImageUrl = payment.qrImageUrl?.trim() ?? '';
    if (qrImageUrl.isEmpty) return;
    _loggedSandboxQrOrderId = widget.orderId;
    final label = order?.orderNumber ?? widget.orderId;
    debugPrint('[QRIS SANDBOX] $label URL: $qrImageUrl');
  }

  void _syncRemainingFromOrder(Order? order) {
    final payment = order?.payment;
    if (payment == null) return;
    if (payment.remainingSeconds > 0) {
      _remainingSeconds = payment.remainingSeconds;
      return;
    }
    final exp = DateTime.tryParse(payment.expiresAt ?? '');
    if (exp != null) {
      final diff = exp.difference(DateTime.now()).inSeconds;
      _remainingSeconds = diff > 0 ? diff : 0;
    }
  }

  void _startTimers() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
      }
    });

    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _checkStatus(silent: true);
    });
  }

  Future<void> _checkStatus({
    bool silent = false,
    bool userInitiated = false,
  }) async {
    if (!mounted || _navigatedSuccess) return;
    if (_isChecking) {
      if (userInitiated) {
        _manualCheckFeedbackPending = true;
        if (_statusError != null) {
          setState(() => _statusError = null);
        }
      }
      return;
    }

    _manualCheckFeedbackPending = false;
    if (!silent) {
      setState(() {
        _isChecking = true;
        _statusError = null;
      });
    } else {
      _isChecking = true;
    }

    final updated = await viewModel.loadOrderDetail(widget.orderId);
    if (!mounted) return;

    final shouldShowManualFeedback =
        userInitiated || _manualCheckFeedbackPending;
    _manualCheckFeedbackPending = false;

    setState(() {
      _isInitialLoading = false;
      _isChecking = false;
      if (updated == null) {
        _statusError =
            viewModel.errorMessage ?? 'Gagal memeriksa status pembayaran.';
      } else {
        _statusError = null;
        _syncRemainingFromOrder(updated);
        _logSandboxQrUrlOnce(updated);
      }
    });

    if (updated == null) return;

    final payment = updated.payment;
    if (updated.isPaid || (payment?.isPaid ?? false)) {
      _stopTimers();
      _navigatedSuccess = true;
      _allowPop = true;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Pembayaran berhasil dikonfirmasi.'),
            backgroundColor: WkmColors.success,
          ),
        );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OrderSuccessScreen(orderId: updated.id),
        ),
      );
      return;
    }

    final isTerminal = updated.isCancelled ||
        (payment != null &&
            (payment.isExpired || payment.isFailed || payment.isCancelled));
    if (isTerminal) {
      _stopTimers();
      return;
    }

    if (shouldShowManualFeedback) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Pembayaran belum diterima. Silakan selesaikan pembayaran melalui aplikasi pembayaran Anda.',
            ),
            backgroundColor: WkmColors.dark,
          ),
        );
    }
  }

  Future<void> _simulateQrisDemoPayment() async {
    if (_isSimulating || _navigatedSuccess) return;
    setState(() {
      _isSimulating = true;
      _statusError = null;
    });

    final updated = await viewModel.simulateQrisDemoPayment(widget.orderId);
    if (!mounted) return;

    setState(() => _isSimulating = false);

    if (updated == null) {
      setState(() {
        _statusError = viewModel.errorMessage ??
            'Gagal mensimulasikan pembayaran QRIS Demo.';
      });
      return;
    }

    if (updated.isPaid || (updated.payment?.isPaid ?? false)) {
      _stopTimers();
      _navigatedSuccess = true;
      _allowPop = true;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OrderSuccessScreen(orderId: updated.id),
        ),
      );
    }
  }

  Future<void> _cancelOrder() async {
    if (_isCancelling) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Batalkan Pesanan?',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: WkmColors.dark,
          ),
        ),
        content: const Text(
          'Pesanan yang belum dibayar akan dibatalkan dan stok dikembalikan.',
          style: TextStyle(fontFamily: 'Inter', fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Tidak'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: WkmColors.danger,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isCancelling = true;
      _statusError = null;
    });

    final updated = await viewModel.cancelOrderRemote(widget.orderId);
    if (!mounted) return;

    setState(() => _isCancelling = false);

    if (updated == null) {
      setState(() {
        _statusError =
            viewModel.errorMessage ?? 'Pesanan tidak dapat dibatalkan.';
      });
      return;
    }

    _stopTimers();
    _allowPop = true;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Pesanan berhasil dibatalkan.'),
        backgroundColor: WkmColors.dark,
      ),
    );
    Navigator.pop(context);
  }

  Future<void> _handleBackPressed(bool isTerminal) async {
    if (isTerminal || _navigatedSuccess) {
      _allowPop = true;
      if (mounted) Navigator.pop(context);
      return;
    }

    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Keluar dari Halaman Pembayaran?',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: WkmColors.dark,
          ),
        ),
        content: const Text(
          'Pembayaran Anda masih berstatus menunggu. Pesanan tetap tersimpan di menu Pesanan Saya dan dapat dilanjutkan sebelum batas waktu habis.',
          style: TextStyle(fontFamily: 'Inter', fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Tetap di Sini'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: WkmColors.orange,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (leave == true && mounted) {
      _stopTimers();
      _allowPop = true;
      Navigator.pop(context);
    }
  }

  void _stopTimers() {
    _pollTimer?.cancel();
    _pollTimer = null;
    _countdownTimer?.cancel();
    _countdownTimer = null;
  }

  @override
  void dispose() {
    _stopTimers();
    super.dispose();
  }

  String get _formattedTimer {
    final minutes = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: viewModel,
      builder: (context, _) {
        final order = viewModel.getOrderById(widget.orderId);
        final payment = order?.payment;
        final isQrisDemo =
            payment?.isQrisDemo ?? (order?.paymentMethod == 'QRIS Demo');
        final isQris = !isQrisDemo &&
            (payment?.isQris ?? (order?.paymentMethod == 'QRIS'));
        final amountToPay = order?.price ?? widget.totalAmount;
        final paymentStatus = payment?.status ?? 'pending';
        final isExpired = paymentStatus == 'expired';
        final isFailed = paymentStatus == 'failed';
        final isCancelled =
            order?.isCancelled == true || paymentStatus == 'cancelled';
        final isTerminal = isExpired || isFailed || isCancelled;

        return PopScope(
          canPop: _allowPop || isTerminal,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              _handleBackPressed(isTerminal);
            }
          },
          child: Scaffold(
            backgroundColor: WkmColors.background,
            appBar: AppBar(
              backgroundColor: Colors.white,
              elevation: 0.5,
              leading: wkmBackButton(() => _handleBackPressed(isTerminal)),
              titleSpacing: 0,
              title: Text(
                isQrisDemo
                    ? 'Pembayaran QRIS Demo'
                    : isQris
                    ? 'Pembayaran QRIS'
                    : 'Bayar di Kasir',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: WkmColors.dark,
                ),
              ),
            ),
            body: SafeArea(
              child: _isInitialLoading && order == null
                  ? const Center(
                      child: CircularProgressIndicator(color: WkmColors.orange),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: WkmColors.border),
                          ),
                          child: Column(
                            children: [
                              Text(
                                'Nomor Pesanan: ${order?.orderNumber ?? widget.orderId}',
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 12,
                                  color: WkmColors.muted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                wkmRupiah(amountToPay),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: WkmColors.orange,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _buildStatusBadge(paymentStatus),
                              if (!isTerminal && _remainingSeconds > 0) ...[
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.timer_outlined,
                                      size: 16,
                                      color: WkmColors.orange,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Batas waktu pembayaran: $_formattedTimer',
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: WkmColors.dark,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (isQrisDemo)
                          _buildQrisDemoCard(
                            order,
                            isExpired: isExpired,
                            isCancelled: isCancelled,
                          )
                        else if (isQris)
                          _buildQrisCard(
                            payment,
                            isExpired: isExpired,
                            isFailed: isFailed,
                            isCancelled: isCancelled,
                          )
                        else
                          _buildCashCard(order, isTerminal),
                        if (_statusError != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: WkmColors.danger.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: WkmColors.danger),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  color: WkmColors.danger,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _statusError!,
                                    style: const TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 12,
                                      color: WkmColors.danger,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        if (isQrisDemo && !isTerminal) ...[
                          wkmPrimaryButton(
                            label: _isSimulating
                                ? 'Memproses Pembayaran Demo...'
                                : 'Simulasikan Pembayaran Berhasil',
                            onPressed: _simulateQrisDemoPayment,
                            loading: _isSimulating,
                            height: 48,
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 44,
                            child: OutlinedButton(
                              onPressed: _isChecking
                                  ? null
                                  : () => _checkStatus(userInitiated: true),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: WkmColors.border),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                _isChecking
                                    ? 'Memeriksa Status...'
                                    : 'Cek Status Pembayaran',
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: WkmColors.dark,
                                ),
                              ),
                            ),
                          ),
                        ] else
                          wkmPrimaryButton(
                            label: _isChecking
                                ? 'Memeriksa Status...'
                                : 'Cek Status Pembayaran',
                            onPressed: isTerminal
                                ? null
                                : () => _checkStatus(userInitiated: true),
                            loading: _isChecking,
                            height: 48,
                          ),
                        const SizedBox(height: 10),
                        if (order != null)
                          SizedBox(
                            height: 46,
                            child: OutlinedButton(
                              onPressed: () {
                                _stopTimers();
                                _allowPop = true;
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        TrackingScreen(orderId: order.id),
                                  ),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: WkmColors.orange),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'Lihat Tracking Pesanan',
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: WkmColors.orange,
                                ),
                              ),
                            ),
                          ),
                        if (!isTerminal && (order?.canCancel ?? true)) ...[
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: _isCancelling ? null : _cancelOrder,
                            child: Text(
                              _isCancelling
                                  ? 'Membatalkan...'
                                  : 'Batalkan Pesanan',
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: WkmColors.danger,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(String status) {
    final (label, color) = switch (status) {
      'paid' => ('Pembayaran Lunas', WkmColors.success),
      'expired' => ('Waktu Pembayaran Habis', WkmColors.danger),
      'failed' => ('Pembayaran Gagal', WkmColors.danger),
      'cancelled' => ('Pesanan Dibatalkan', WkmColors.danger),
      _ => ('Menunggu Pembayaran', WkmColors.orange),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Widget _buildQrisDemoCard(
    Order? order, {
    required bool isExpired,
    required bool isCancelled,
  }) {
    final isTerminal = isExpired || isCancelled;
    final seed = order?.orderNumber ?? widget.orderId;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isTerminal ? WkmColors.danger : WkmColors.orange,
          width: 1.2,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Warkop Wong Kito',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: WkmColors.dark,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: WkmColors.softOrange,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'QRIS DEMO',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: WkmColors.orange,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (isTerminal)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                isExpired
                    ? 'Waktu pembayaran QRIS Demo sudah habis. Pesanan dibatalkan otomatis.'
                    : 'Pesanan QRIS Demo ini telah dibatalkan.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  color: WkmColors.muted,
                ),
              ),
            )
          else ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: WkmColors.border),
              ),
              child: CustomPaint(
                size: const Size(180, 180),
                painter: _DemoQrPainter(seed: seed),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'QR Code ilustratif khusus mode demo (bukan untuk pembayaran sungguhan). '
              'Tekan "Simulasikan Pembayaran Berhasil" untuk memvalidasi transaksi di backend.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                color: WkmColors.muted,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildQrisCard(
    OrderPayment? payment, {
    required bool isExpired,
    required bool isFailed,
    required bool isCancelled,
  }) {
    final qrImageUrl = payment?.qrImageUrl?.trim() ?? '';
    final qrString = payment?.qrString?.trim() ?? '';
    final isSandboxDebug = kDebugMode &&
        payment?.provider == 'midtrans_sandbox' &&
        qrImageUrl.isNotEmpty;
    final isTerminal = isExpired || isFailed || isCancelled;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isTerminal ? WkmColors.danger : WkmColors.border,
        ),
      ),
      child: Column(
        children: [
          const Text(
            'Scan QRIS Midtrans Sandbox',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: WkmColors.dark,
            ),
          ),
          const SizedBox(height: 12),
          if (isExpired)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: [
                  Icon(
                    Icons.timer_off_outlined,
                    size: 48,
                    color: WkmColors.danger,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Kode QRIS sudah kedaluwarsa. Pesanan dibatalkan otomatis dan stok telah dikembalikan.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.5,
                      color: WkmColors.muted,
                    ),
                  ),
                ],
              ),
            )
          else if (isFailed)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Column(
                children: [
                  Icon(Icons.error_outline, size: 48, color: WkmColors.danger),
                  SizedBox(height: 8),
                  Text(
                    'Transaksi QRIS gagal diproses oleh payment gateway. Silakan buat pesanan baru.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.5,
                      color: WkmColors.muted,
                    ),
                  ),
                ],
              ),
            )
          else if (isCancelled)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Pesanan QRIS ini telah dibatalkan.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  color: WkmColors.muted,
                ),
              ),
            )
          else if (qrImageUrl.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                qrImageUrl,
                width: 220,
                height: 220,
                fit: BoxFit.contain,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const SizedBox(
                    width: 220,
                    height: 220,
                    child: Center(
                      child: CircularProgressIndicator(color: WkmColors.orange),
                    ),
                  );
                },
                errorBuilder: (_, _, _) => const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Gambar QRIS dari Midtrans belum dapat dimuat. Gunakan tombol "Salin QR String" atau tekan "Cek Status Pembayaran".',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: WkmColors.muted,
                    ),
                  ),
                ),
              ),
            )
          else
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'Kode QRIS dari Midtrans sedang disiapkan oleh server. Tekan "Cek Status Pembayaran" beberapa saat lagi.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  color: WkmColors.muted,
                ),
              ),
            ),
          if (!isTerminal && qrString.isNotEmpty) ...[
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: qrString));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Kode QRIS disalin.')),
                );
              },
              icon: const Icon(Icons.copy, size: 16, color: WkmColors.orange),
              label: const Text(
                'Salin QR String',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: WkmColors.orange,
                ),
              ),
            ),
          ],
          if (!isTerminal && isSandboxDebug) ...[
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: qrImageUrl));
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(content: Text('URL QR Sandbox disalin.')),
                  );
              },
              icon: const Icon(Icons.link, size: 16, color: WkmColors.dark),
              label: const Text(
                'Salin URL QR (Sandbox)',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: WkmColors.dark,
                ),
              ),
            ),
          ],
          if (!isTerminal) ...[
            const SizedBox(height: 6),
            const Text(
              'Status pembayaran diperiksa otomatis setiap 5 detik. Halaman akan otomatis berpindah setelah Midtrans mengonfirmasi pembayaran.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                color: WkmColors.muted,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCashCard(Order? order, bool isTerminal) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WkmColors.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.storefront_outlined,
            size: 48,
            color: WkmColors.orange,
          ),
          const SizedBox(height: 10),
          const Text(
            'Bayar Langsung di Kasir',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: WkmColors.dark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isTerminal
                ? 'Pesanan ini sudah tidak aktif.'
                : 'Tunjukkan nomor pesanan ${order?.orderNumber ?? widget.orderId} ke kasir Warkop Wong Kito. '
                    'Status pesanan akan otomatis berubah menjadi Lunas setelah kasir mengonfirmasi pembayaran.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              color: WkmColors.muted,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

/// Visual QR ilustratif deterministik khusus mode `qris_demo`
/// (hanya untuk demonstrasi UI, bukan QR pembayaran nyata).
class _DemoQrPainter extends CustomPainter {
  final String seed;

  const _DemoQrPainter({required this.seed});

  @override
  void paint(Canvas canvas, Size size) {
    const grid = 21;
    final cell = size.width / grid;
    final paint = Paint()..color = WkmColors.dark;

    void drawFinder(int gx, int gy) {
      for (var y = 0; y < 7; y++) {
        for (var x = 0; x < 7; x++) {
          final isBorder = x == 0 || x == 6 || y == 0 || y == 6;
          final isCenter = x >= 2 && x <= 4 && y >= 2 && y <= 4;
          if (isBorder || isCenter) {
            canvas.drawRect(
              Rect.fromLTWH((gx + x) * cell, (gy + y) * cell, cell, cell),
              paint,
            );
          }
        }
      }
    }

    drawFinder(0, 0);
    drawFinder(grid - 7, 0);
    drawFinder(0, grid - 7);

    var hash = 2166136261;
    for (final code in seed.codeUnits) {
      hash ^= code;
      hash = (hash * 16777619) & 0x7fffffff;
    }

    for (var y = 0; y < grid; y++) {
      for (var x = 0; x < grid; x++) {
        final inTopLeft = x < 8 && y < 8;
        final inTopRight = x >= grid - 8 && y < 8;
        final inBottomLeft = x < 8 && y >= grid - 8;
        if (inTopLeft || inTopRight || inBottomLeft) continue;

        final bit = ((hash + x * 31 + y * 17 + (x ^ y) * 13) % 5) < 2;
        if (bit) {
          canvas.drawRect(
            Rect.fromLTWH(x * cell, y * cell, cell, cell),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DemoQrPainter oldDelegate) =>
      oldDelegate.seed != seed;
}
