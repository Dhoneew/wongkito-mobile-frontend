import 'dart:async';

import 'package:flutter/material.dart';

import '../../../data/order_store.dart';
import '../../../theme/wkm_style.dart';
import '../models/order.dart';
import '../viewmodels/order_viewmodel.dart';
import 'tracking_screen.dart';

/// Detail pesanan yang selalu menyinkronkan status terbaru dari backend
/// (`GET /api/customer/orders/:id`), menampilkan timeline proses pesanan,
/// waktu pembaruan terakhir, dan Smart Order ETA.
class OrderDetailScreen extends StatefulWidget {
  final String orderId;
  final OrderViewModel? viewModel;
  final bool enableAutoPolling;

  const OrderDetailScreen({
    super.key,
    required this.orderId,
    this.viewModel,
    this.enableAutoPolling = true,
  });

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen>
    with WidgetsBindingObserver {
  late final OrderViewModel viewModel;
  Timer? _pollTimer;
  bool _inForeground = true;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    viewModel = widget.viewModel ?? OrderStore.instance.viewModel;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshOrder();
      _syncPolling();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _inForeground = state == AppLifecycleState.resumed;
    if (_inForeground) {
      _refreshOrder();
    }
    _syncPolling();
  }

  Future<void> _refreshOrder() async {
    if (!mounted || _isRefreshing) return;
    setState(() => _isRefreshing = true);
    await viewModel.loadOrderDetail(widget.orderId);
    if (!mounted) return;
    setState(() => _isRefreshing = false);
    _syncPolling();
  }

  void _syncPolling() {
    final current = viewModel.getOrderById(widget.orderId);
    final isTerminal = current?.isTerminal ?? false;
    final shouldPoll =
        widget.enableAutoPolling && _inForeground && !isTerminal;

    if (!shouldPoll) {
      _pollTimer?.cancel();
      _pollTimer = null;
      return;
    }

    _pollTimer ??= Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_inForeground) return;
      final latest = viewModel.getOrderById(widget.orderId);
      if (latest?.isTerminal == true) {
        _pollTimer?.cancel();
        _pollTimer = null;
        return;
      }
      viewModel.loadOrderDetail(widget.orderId);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: viewModel,
      builder: (context, _) {
        final currentOrder = viewModel.getOrderById(widget.orderId);

        return Scaffold(
          backgroundColor: WkmColors.background,
          appBar: AppBar(
            backgroundColor: Colors.white,
            foregroundColor: WkmColors.dark,
            elevation: 0.5,
            leading: wkmBackButton(() => Navigator.pop(context)),
            titleSpacing: 0,
            title: wkmAppBarTitle(
              'Detail Pesanan',
              subtitle: currentOrder?.orderNumber ?? '#${widget.orderId}',
            ),
            actions: [
              IconButton(
                tooltip: 'Perbarui Status',
                onPressed: _isRefreshing ? null : _refreshOrder,
                icon: const Icon(Icons.refresh, color: WkmColors.orange),
              ),
            ],
          ),
          body: currentOrder == null
              ? _buildNotFound(context)
              : SafeArea(
                  child: RefreshIndicator(
                    color: WkmColors.orange,
                    onRefresh: _refreshOrder,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                      children: [
                        _buildInfoCard(currentOrder),
                        const SizedBox(height: 14),
                        _buildTimelineCard(currentOrder),
                        const SizedBox(height: 14),
                        _buildItemsCard(currentOrder),
                        const SizedBox(height: 14),
                        _buildTotalCard(currentOrder),
                        const SizedBox(height: 18),
                        if (!currentOrder.isTerminal) ...[
                          wkmOutlineButton(
                            label: 'Lacak Pesanan',
                            height: 46,
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => TrackingScreen(
                                  orderId: widget.orderId,
                                  orderViewModel: viewModel,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        wkmPrimaryButton(
                          label: 'Kembali ke Daftar Pesanan',
                          height: 48,
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }

  Widget _buildNotFound(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off, size: 48, color: WkmColors.muted),
            const SizedBox(height: 12),
            const Text(
              'Pesanan tidak ditemukan',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: WkmColors.dark,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Coba periksa kembali daftar pesanan kamu.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: WkmColors.muted,
              ),
            ),
            const SizedBox(height: 16),
            wkmPrimaryButton(
              label: 'Muat Ulang',
              onPressed: _refreshOrder,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(Order order) {
    final typeSummary = order.tableNumber.isNotEmpty
        ? '${order.orderType} · ${order.tableNumber}'
        : order.orderType;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WkmColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                wkmStatusIcon(order.status),
                size: 18,
                color: order.isCancelled
                    ? WkmColors.danger
                    : order.isCompleted
                    ? WkmColors.success
                    : WkmColors.orange,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  order.status,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: WkmColors.dark,
                  ),
                ),
              ),
              Text(
                order.orderNumber,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: WkmColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            typeSummary,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              color: WkmColors.dark,
            ),
          ),
          const Divider(height: 20, color: WkmColors.border),
          if (order.tableNumber.isNotEmpty)
            _infoRow('Nomor Meja', order.tableNumber),
          _infoRow('Metode Pembayaran', order.paymentMethod),
          _infoRow('Status Pembayaran', order.paymentStatus),
          _infoRow('Waktu Pesan', order.date),
          _infoRow('Terakhir Diperbarui', order.updatedAt),
          if (order.etaLabel != null && order.etaLabel!.isNotEmpty)
            _infoRow(
              'Estimasi Selesai',
              order.etaQueuePosition != null && order.etaQueuePosition! > 0
                  ? '${order.etaLabel} (Antrean #${order.etaQueuePosition})'
                  : order.etaLabel!,
            ),
          if (order.note.isNotEmpty) _infoRow('Catatan', order.note),
        ],
      ),
    );
  }

  Widget _buildTimelineCard(Order order) {
    if (order.isCancelled) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: WkmColors.danger),
        ),
        child: const Row(
          children: [
            Icon(Icons.cancel_outlined, color: WkmColors.danger, size: 22),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Pesanan ini telah dibatalkan.',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: WkmColors.danger,
                ),
              ),
            ),
          ],
        ),
      );
    }

    const steps = <(String, String)>[
      ('accepted', 'Pesanan diterima'),
      ('processing', 'Sedang disiapkan'),
      ('ready', 'Siap diambil'),
      ('completed', 'Pesanan selesai'),
    ];
    final flowOrder = ['pending', 'accepted', 'processing', 'ready', 'completed'];
    final currentRank = flowOrder.indexOf(order.backendStatus);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WkmColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Timeline Pesanan',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              color: WkmColors.dark,
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < steps.length; i++) ...[
            Builder(
              builder: (_) {
                final stepRank = flowOrder.indexOf(steps[i].$1);
                final reached = currentRank >= stepRank && currentRank != -1;
                final isCurrent = currentRank == stepRank;
                return Row(
                  children: [
                    Icon(
                      reached
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      size: 18,
                      color: reached ? WkmColors.orange : WkmColors.disabled,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        steps[i].$2,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight:
                              isCurrent ? FontWeight.bold : FontWeight.normal,
                          color: reached ? WkmColors.dark : WkmColors.muted,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            if (i < steps.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  Widget _buildItemsCard(Order order) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WkmColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Daftar Menu',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              color: WkmColors.dark,
            ),
          ),
          const SizedBox(height: 10),
          ...order.details.map((detail) {
            final qty = (detail['quantity'] as num?)?.toInt() ?? 1;
            final name = (detail['menuName'] ?? 'Menu').toString();
            final subtotal = (detail['subtotal'] as num?)?.toInt() ?? 0;
            final note = (detail['note'] ?? '').toString();
            final extraShot = detail['extraShot'] == true;
            final extras = <String>[
              if (extraShot) 'Extra Shot',
              if (note.isNotEmpty) note,
            ];

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${qty}x $name',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: WkmColors.dark,
                          ),
                        ),
                        if (extras.isNotEmpty)
                          Text(
                            extras.join(' · '),
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11.5,
                              color: WkmColors.muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    wkmRupiah(subtotal),
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: WkmColors.dark,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildTotalCard(Order order) {
    final hasBreakdown =
        order.subtotal > 0 || order.tax > 0 || order.discount > 0;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WkmColors.border),
      ),
      child: Column(
        children: [
          if (hasBreakdown) ...[
            _priceRow('Subtotal', wkmRupiah(order.subtotal)),
            if (order.discount > 0)
              _priceRow(
                'Diskon',
                '-${wkmRupiah(order.discount)}',
                valueColor: WkmColors.success,
              ),
            if (order.tax > 0) _priceRow('Pajak', wkmRupiah(order.tax)),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Divider(height: 1, color: WkmColors.border),
            ),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Pesanan',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: WkmColors.dark,
                ),
              ),
              Text(
                wkmRupiah(order.price),
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: WkmColors.orange,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _priceRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              color: WkmColors.muted,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: valueColor ?? WkmColors.dark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: WkmColors.muted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: WkmColors.dark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
