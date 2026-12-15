import 'package:flutter/material.dart';

import '../../../data/order_store.dart';
import '../../../main.dart';
import '../../../theme/wkm_style.dart';
import '../models/order.dart';
import '../viewmodels/order_viewmodel.dart';
import '../viewmodels/tracking_viewmodel.dart';
import 'payment_screen.dart';

/// Layar tracking pesanan berbasis status nyata dari backend
/// (`GET /api/customer/orders/:id`). Tidak ada simulasi progres status lokal.
class TrackingScreen extends StatefulWidget {
  final String orderId;
  final OrderViewModel? orderViewModel;
  final bool enableAutoPolling;

  const TrackingScreen({
    super.key,
    required this.orderId,
    this.orderViewModel,
    this.enableAutoPolling = true,
  });

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen>
    with WidgetsBindingObserver {
  late final OrderViewModel orderViewModel;
  late final TrackingViewModel viewModel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    orderViewModel = widget.orderViewModel ?? OrderStore.instance.viewModel;
    viewModel = TrackingViewModel(
      repository: orderViewModel.repository,
      orderId: widget.orderId,
    );
    viewModel.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      viewModel.fetchStatus();
      if (widget.enableAutoPolling) {
        viewModel.startPolling(interval: const Duration(seconds: 5));
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      viewModel.fetchStatus();
      if (widget.enableAutoPolling && !viewModel.isTerminal) {
        viewModel.startPolling(interval: const Duration(seconds: 5));
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      viewModel.stopPolling();
    }
  }

  void _onChanged() {
    if (mounted) {
      orderViewModel.refresh();
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    viewModel.removeListener(_onChanged);
    viewModel.dispose();
    super.dispose();
  }

  void _goToOrders() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const MainNavigation(initialIndex: 2)),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = viewModel.order;

    return Scaffold(
      backgroundColor: WkmColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: wkmBackButton(_goToOrders),
        titleSpacing: 0,
        title: const Text(
          'Lacak Pesanan',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: WkmColors.dark,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Perbarui Status',
            onPressed: viewModel.isLoading ? null : () => viewModel.fetchStatus(),
            icon: const Icon(Icons.refresh, color: WkmColors.orange),
          ),
        ],
      ),
      body: SafeArea(
        child: viewModel.isLoading && order == null
            ? const Center(
                child: CircularProgressIndicator(color: WkmColors.orange),
              )
            : order == null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.receipt_long_outlined,
                        size: 56,
                        color: WkmColors.muted,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        viewModel.errorMessage ?? 'Pesanan tidak ditemukan.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          color: WkmColors.muted,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => viewModel.fetchStatus(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: WkmColors.orange,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Muat Ulang'),
                      ),
                    ],
                  ),
                ),
              )
            : RefreshIndicator(
                color: WkmColors.orange,
                onRefresh: () => viewModel.fetchStatus(),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    _buildHeaderCard(order),
                    const SizedBox(height: 14),
                    if (viewModel.errorMessage != null) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: WkmColors.danger.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          viewModel.errorMessage!,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            color: WkmColors.danger,
                          ),
                        ),
                      ),
                    ],
                    _buildStatusTimeline(order),
                    if (order.canCancel) ...[
                      const SizedBox(height: 14),
                      wkmPrimaryButton(
                        label: 'Lanjutkan Pembayaran',
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PaymentCodeScreen(
                                orderId: order.id,
                                totalAmount: order.price,
                                viewModel: orderViewModel,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                    const SizedBox(height: 14),
                    _buildItemsCard(order),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildHeaderCard(Order order) {
    final statusColor = order.isCancelled
        ? WkmColors.danger
        : order.isCompleted
        ? WkmColors.success
        : WkmColors.orange;

    return Container(
      padding: const EdgeInsets.all(16),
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
              Expanded(
                child: Text(
                  order.orderNumber,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: WkmColors.dark,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  order.status,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${order.orderType}${order.tableNumber.isNotEmpty ? ' · ${order.tableNumber}' : ''} · ${order.paymentMethod}',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: WkmColors.muted,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(
                'Pembayaran: ${order.paymentStatus}',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: order.isPaid ? WkmColors.success : WkmColors.orange,
                ),
              ),
              const Spacer(),
              Text(
                wkmRupiah(order.price),
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: WkmColors.dark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Terakhir diperbarui: ${order.updatedAt}',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              color: WkmColors.muted,
            ),
          ),
          if (order.etaLabel != null && order.etaLabel!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.schedule_outlined,
                  size: 15,
                  color: WkmColors.orange,
                ),
                const SizedBox(width: 4),
                Text(
                  'Estimasi selesai: ${order.etaLabel}'
                  '${order.etaQueuePosition != null && order.etaQueuePosition! > 0 ? ' · Antrean #${order.etaQueuePosition}' : ''}',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: WkmColors.dark,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusTimeline(Order order) {
    if (order.isCancelled) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: WkmColors.danger),
        ),
        child: const Row(
          children: [
            Icon(Icons.cancel_outlined, color: WkmColors.danger, size: 28),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Pesanan ini telah dibatalkan.',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: WkmColors.danger,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final currentIdx = viewModel.currentStepIndex;
    const steps = <(String, String)>[
      ('pending', 'Pesanan Dibuat / Menunggu Pembayaran'),
      ('accepted', 'Pesanan Diterima Kasir'),
      ('processing', 'Sedang Disiapkan di Dapur'),
      ('ready', 'Pesanan Siap Diambil / Disajikan'),
      ('completed', 'Pesanan Selesai'),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WkmColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Status Pesanan',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: WkmColors.dark,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < steps.length; i++) ...[
            Row(
              children: [
                Icon(
                  i <= currentIdx
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  size: 20,
                  color: i <= currentIdx
                      ? WkmColors.orange
                      : WkmColors.disabled,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    steps[i].$2,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.5,
                      fontWeight:
                          i == currentIdx ? FontWeight.bold : FontWeight.normal,
                      color: i <= currentIdx
                          ? WkmColors.dark
                          : WkmColors.muted,
                    ),
                  ),
                ),
              ],
            ),
            if (i < steps.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _buildItemsCard(Order order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WkmColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Rincian Item',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: WkmColors.dark,
            ),
          ),
          const SizedBox(height: 10),
          ...order.details.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${item['quantity']}x ${item['menuName']}',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12.5,
                        color: WkmColors.dark,
                      ),
                    ),
                  ),
                  Text(
                    wkmRupiah((item['subtotal'] as num?)?.toInt() ?? 0),
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: WkmColors.dark,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(color: WkmColors.border),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: WkmColors.dark,
                ),
              ),
              Text(
                wkmRupiah(order.price),
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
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
}
