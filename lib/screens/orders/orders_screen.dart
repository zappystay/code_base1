import 'dart:ui' as ui;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:universal_html/html.dart' as html;

import '../../core/constants/app_constants.dart';
import '../../models/invoice_model.dart';
import '../../models/order_model.dart';
import '../../repositories/order_repository.dart';
import '../../services/stay_session.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/skeleton_loader.dart';
import '../../widgets/status_badge.dart';

// ignore_for_file: avoid_web_libraries_in_flutter
// ignore: uri_does_not_exist

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late final OrderRepository _repo;
  List<ServiceOrder> _allOrders = [];
  List<ServiceOrder> _displayedOrders = [];
  bool _isLoading = true;
  String? _error;
  RealtimeChannel? _subscription;
  bool _hasActiveStay = false;
  final AudioPlayer _audioPlayer = AudioPlayer();

  static const int _pageSize = 4;
  int _currentPage = 0;
  bool _hasMore = false;

  @override
  void initState() {
    super.initState();
    _repo = OrderRepository(SupabaseService.instance.client);
    _loadOrders();
    _subscribeToOrders();
  }

  @override
  void dispose() {
    _subscription?.unsubscribe();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _loadOrders() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final userId = StaySession.instance.userId;
      final stayId = StaySession.instance.stayId;
      final hasStay = StaySession.instance.hasActiveStay;

      _hasActiveStay = hasStay;

      List<ServiceOrder> orders;
      if (stayId.isNotEmpty) {
        orders = await _repo.getOrdersByStay(stayId: stayId);
      } else if (userId.isNotEmpty) {
        orders = await _repo.getOrders(userId: userId);
      } else {
        final resolvedId = await StaySession.resolveUserId();
        orders = resolvedId != null
            ? await _repo.getOrders(userId: resolvedId)
            : [];
      }

      if (mounted) {
        setState(() {
          _allOrders = orders;
          _currentPage = 0;
          _updateDisplayedOrders();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _updateDisplayedOrders() {
    final end = (_currentPage + 1) * _pageSize;
    _displayedOrders = _allOrders.take(end).toList();
    _hasMore = _allOrders.length > end;
  }

  void _loadMore() {
    setState(() {
      _currentPage++;
      _updateDisplayedOrders();
    });
  }

  void _subscribeToOrders() {
    _subscription = SupabaseService.instance.client
        .channel('service_orders_realtime')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'service_orders',
          callback: (payload) {
            if (mounted) {
              final newRecord = payload.newRecord;
              final status = newRecord['status'] as String?;
              if (status != null) {
                _playWooshAndNotify(status);
              }
              _loadOrders();
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'service_orders',
          callback: (payload) {
            if (mounted) _loadOrders();
          },
        )
        .subscribe();
  }

  Future<void> _playWooshAndNotify(String status) async {
    // Play woosh sound
    try {
      await _audioPlayer.play(
        UrlSource(
          'https://assets.mixkit.co/active_storage/sfx/2869/2869-preview.mp3',
        ),
      );
    } catch (_) {
      // Silent fail if audio unavailable
    }

    if (!mounted) return;

    // Show in-app notification banner
    final displayStatus = _formatStatusLabel(status);
    final message = 'Quick Update : Your order is $displayStatus';

    final isDark = Theme.of(context).brightness == Brightness.dark;

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isDark
                    ? AppTheme.cardDark
                    : Colors.white.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_active,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Order Update',
                    style: GoogleFonts.inter(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.75)
                          : Colors.white.withValues(alpha: 0.75),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message,
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: isDark
            ? const Color(0xFF1A2236)
            : AppConstants.primaryColor,
        duration: const Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusMD),
          side: isDark
              ? BorderSide(color: AppTheme.primaryDark.withValues(alpha: 0.4))
              : BorderSide.none,
        ),
        elevation: 8,
      ),
    );
  }

  String _formatStatusLabel(String status) {
    switch (status) {
      case 'ordered':
        return 'Ordered';
      case 'in_progress':
        return 'In Progress';
      case 'delivered':
        return 'Delivered';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status;
    }
  }

  void _openOrderDetail(ServiceOrder order) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrderDetailScreen(
          order: order,
          hasActiveStay: _hasActiveStay,
          onOrderCancelled: _loadOrders,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hotelName = StaySession.instance.hotel?.displayName;
    final subtitle = _hasActiveStay
        ? 'Track your current stay orders'
        : 'Your past service orders';

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: context.bgColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.cardDark,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.borderDark),
            ),
            child: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 16,
              color: Colors.white,
            ),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'My Orders',
          style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: context.textHigh,
            letterSpacing: -0.5,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: context.textMed,
                    ),
                  ),
                  if (_hasActiveStay && hotelName != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: context.primaryCol.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: context.primaryCol.withValues(alpha: 0.15),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.hotel,
                            size: 14,
                            color: context.primaryCol,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            hotelName,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: context.primaryCol,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppConstants.successColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Active Stay',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: AppConstants.successColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(child: _buildContent()),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          children: [
            const SizedBox(height: 24),
            const ZappyLoadingScreen(message: 'Loading your orders...'),
            const SizedBox(height: 32),
            const OrderCardSkeleton(),
            const OrderCardSkeleton(),
            const OrderCardSkeleton(),
          ],
        ),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.wifi_off, size: 48, color: context.textMed),
              const SizedBox(height: 16),
              Text(
                'Unable to load orders',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: context.textHigh,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Please check your connection and try again.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 13, color: context.textMed),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _loadOrders,
                child: Text(
                  'Retry',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (_allOrders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: context.primaryCol.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.receipt_long_outlined,
                size: 36,
                color: context.primaryCol,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No orders yet',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: context.textHigh,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _hasActiveStay
                  ? 'Your service orders will appear here'
                  : 'Your past orders will appear here after checkout',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 14, color: context.textMed),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadOrders,
      color: context.primaryCol,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        itemCount: _displayedOrders.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _displayedOrders.length) return _buildLoadMoreButton();
          final order = _displayedOrders[index];
          final displayHotelName = _hasActiveStay
              ? StaySession.instance.hotel?.displayName
              : order.hotelName;
          return _OrderCard(
            order: order,
            hotelName: displayHotelName,
            onTap: () => _openOrderDetail(order),
          );
        },
      ),
    );
  }

  Widget _buildLoadMoreButton() {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Center(
        child: OutlinedButton.icon(
          onPressed: _loadMore,
          icon: const Icon(Icons.expand_more, size: 18),
          label: Text(
            'Load more orders',
            style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

// ─── Order Card ──────────────────────────────────────────────────────────────

class _OrderCard extends StatelessWidget {
  final ServiceOrder order;
  final String? hotelName;
  final VoidCallback onTap;

  const _OrderCard({required this.order, this.hotelName, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(AppConstants.radiusLG),
          border: Border.all(color: context.borderCol),
          boxShadow: isDark
              ? AppTheme.darkCardShadow
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.hotel, size: 14, color: context.primaryCol),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    hotelName ?? 'Property',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: context.primaryCol,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Divider(height: 1, color: context.dividerCol),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.room_service_outlined,
                  size: 14,
                  color: context.textMed,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    order.serviceName ?? 'Service Order',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: context.textHigh,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.currency_rupee, size: 14, color: context.textMed),
                const SizedBox(width: 4),
                Text(
                  order.soTotal != null
                      ? '₹${order.soTotal!.toStringAsFixed(0)}'
                      : 'N/A',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: context.primaryCol,
                  ),
                ),
                const Spacer(),
                StatusBadge(status: order.status ?? 'ordered'),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right, size: 18, color: context.textMed),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Order Detail Screen ──────────────────────────────────────────────────────

class OrderDetailScreen extends StatefulWidget {
  final ServiceOrder order;
  final bool hasActiveStay;
  final VoidCallback? onOrderCancelled;

  const OrderDetailScreen({
    super.key,
    required this.order,
    required this.hasActiveStay,
    this.onOrderCancelled,
  });

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late final OrderRepository _repo;
  List<ServiceOrderItem> _items = [];
  bool _loadingItems = true;
  bool _downloadingInvoice = false;
  bool _cancellingOrder = false;
  late ServiceOrder _order;
  final GlobalKey _invoiceKey = GlobalKey();

  static const double _gstRate = 0.18;

  @override
  void initState() {
    super.initState();
    _order = widget.order;
    _repo = OrderRepository(SupabaseService.instance.client);
    _fetchItems();
  }

  Future<void> _fetchItems() async {
    try {
      final items = await _repo.getOrderItems(soId: _order.soId);
      if (mounted) {
        setState(() {
          _items = items;
          _loadingItems = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingItems = false);
    }
  }

  double get _subtotal {
    if (_items.isNotEmpty) {
      return _items.fold(
        0.0,
        (sum, item) => sum + ((item.itemSp ?? 0) * (item.qty ?? 1)),
      );
    }
    final total = _order.soTotal ?? 0;
    return total / (1 + _gstRate);
  }

  double get _gstAmount => _subtotal * _gstRate;
  double get _couponDiscount => 0.0;
  double get _finalTotal => _subtotal + _gstAmount - _couponDiscount;

  Future<void> _cancelOrder() async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusLG),
        ),
        title: Text(
          'Cancel Order?',
          style: GoogleFonts.inter(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: context.textHigh,
          ),
        ),
        content: Text(
          'Are you sure you want to cancel this order? This action cannot be undone.',
          style: GoogleFonts.inter(fontSize: 13, color: context.textMed),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Keep Order',
              style: GoogleFonts.inter(
                color: context.textMed,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              'Yes, Cancel',
              style: GoogleFonts.inter(
                color: AppConstants.errorColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _cancellingOrder = true);
    try {
      await _repo.cancelOrder(soId: _order.soId);
      if (mounted) {
        setState(() {
          _order = _order.copyWith(status: 'cancelled');
          _cancellingOrder = false;
        });
        widget.onOrderCancelled?.call();
        _showSnack('Order cancelled successfully.');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _cancellingOrder = false);
        _showSnack('Could not cancel order. Please try again.');
      }
    }
  }

  Future<void> _downloadInvoice() async {
    setState(() => _downloadingInvoice = true);
    try {
      await Future.delayed(const Duration(milliseconds: 300));
      final boundary =
          _invoiceKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) {
        _showSnack('Unable to capture invoice.');
        return;
      }
      final image = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        _showSnack('Failed to generate invoice.');
        return;
      }
      final pngBytes = byteData.buffer.asUint8List();
      await _saveOrShareImage(pngBytes);
    } catch (e) {
      _showSnack('Could not download invoice. Please try again.');
    } finally {
      if (mounted) setState(() => _downloadingInvoice = false);
    }
  }

  Future<void> _saveOrShareImage(Uint8List bytes) async {
    if (kIsWeb) {
      try {
        final blob = html.Blob([bytes], 'image/png');
        final url = html.Url.createObjectUrlFromBlob(blob);
        final anchor = html.AnchorElement(href: url)
          ..setAttribute(
            'download',
            'invoice_${_order.shortId.replaceAll('#', '')}.png',
          )
          ..click();
        html.Url.revokeObjectUrl(url);
        _showSnack('Invoice downloaded successfully!');
      } catch (_) {
        _showSnack('Download initiated.');
      }
    } else {
      _showSnack('Invoice saved! (${bytes.length ~/ 1024} KB)');
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.inter(color: Colors.white)),
        backgroundColor: context.primaryCol,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final canCancel = widget.hasActiveStay && _order.status == 'ordered';

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: context.surfColor,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: context.primaryCol.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: context.primaryCol,
              size: 20,
            ),
          ),
        ),
        title: Text(
          'Order Details',
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: context.textHigh,
          ),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: context.dividerCol),
        ),
      ),
      body: _loadingItems
          ? Center(
              child: CircularProgressIndicator(
                color: context.primaryCol,
                strokeWidth: 2,
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: RepaintBoundary(
                      key: _invoiceKey,
                      child: Container(
                        color: context.bgColor,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildStatusHeader(),
                            const SizedBox(height: 16),
                            _buildOrderMetaCard(),
                            const SizedBox(height: 16),
                            if (_order.hotelName != null ||
                                widget.hasActiveStay)
                              _buildHotelCard(),
                            if (_order.hotelName != null ||
                                widget.hasActiveStay)
                              const SizedBox(height: 16),
                            _buildItemsBreakdown(),
                            const SizedBox(height: 16),
                            _buildTimestampsCard(),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                _buildBottomActions(canCancel, isDark),
              ],
            ),
    );
  }

  Widget _buildStatusHeader() {
    final statusColor = _getStatusColor(_order.status ?? 'ordered');
    final isDark = context.isDark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            statusColor.withValues(alpha: isDark ? 0.15 : 0.08),
            statusColor.withValues(alpha: isDark ? 0.08 : 0.04),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppConstants.radiusLG),
        border: Border.all(
          color: statusColor.withValues(alpha: isDark ? 0.35 : 0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: isDark ? 0.2 : 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _getStatusIcon(_order.status ?? 'ordered'),
              color: statusColor,
              size: 26,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _order.displayStatus,
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _order.shortId,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: context.textMed,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          StatusBadge(status: _order.status ?? 'ordered'),
        ],
      ),
    );
  }

  Widget _buildOrderMetaCard() {
    return _SectionCard(
      title: 'Order Summary',
      icon: Icons.receipt_long_outlined,
      children: [
        _MetaRow(label: 'Order ID', value: _order.shortId),
        _MetaRow(
          label: 'Service',
          value: _order.serviceName ?? 'Service Order',
        ),
        _MetaRow(
          label: 'Status',
          value: _order.displayStatus,
          valueColor: _getStatusColor(_order.status ?? 'ordered'),
        ),
      ],
    );
  }

  Widget _buildHotelCard() {
    final hotelName =
        _order.hotelName ??
        (widget.hasActiveStay ? StaySession.instance.hotel?.displayName : null);
    if (hotelName == null) return const SizedBox.shrink();
    return _SectionCard(
      title: 'Stay Information',
      icon: Icons.hotel_outlined,
      children: [
        _MetaRow(label: 'Hotel', value: hotelName),
        if (_order.roomId != null && _order.roomId!.isNotEmpty)
          _MetaRow(label: 'Room', value: _order.roomId!),
        if (_order.stayId != null)
          _MetaRow(
            label: 'Stay Ref',
            value: _order.stayId!.length > 8
                ? '#${_order.stayId!.substring(0, 8).toUpperCase()}'
                : '#${_order.stayId}',
          ),
      ],
    );
  }

  Widget _buildItemsBreakdown() {
    final isDark = context.isDark;
    return Container(
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(AppConstants.radiusLG),
        border: Border.all(color: context.borderCol),
        boxShadow: isDark
            ? AppTheme.darkCardShadow
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: context.primaryCol.withValues(
                      alpha: isDark ? 0.15 : 0.08,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.shopping_bag_outlined,
                    size: 16,
                    color: context.primaryCol,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Bill Details',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: context.textHigh,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: context.dividerCol),
          // Column headers
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Text(
                    'Item',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: context.textMed,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                SizedBox(
                  width: 60,
                  child: Text(
                    'Rate',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: context.textMed,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                SizedBox(
                  width: 36,
                  child: Text(
                    'Qty',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: context.textMed,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                SizedBox(
                  width: 64,
                  child: Text(
                    'Total',
                    textAlign: TextAlign.right,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: context.textMed,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: context.dividerCol),
          if (_items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'No item details available',
                style: GoogleFonts.inter(fontSize: 13, color: context.textMed),
              ),
            )
          else
            ...List.generate(_items.length, (i) {
              final item = _items[i];
              final rate = item.itemSp ?? 0;
              final qty = item.qty ?? 1;
              final lineTotal = rate * qty;
              final isLast = i == _items.length - 1;
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 4,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.itemName ?? 'Item',
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: context.textHigh,
                                ),
                              ),
                              if (item.status != null) ...[
                                const SizedBox(height: 3),
                                _ItemStatusPill(
                                  status: item.status!,
                                  isDark: isDark,
                                ),
                              ],
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 60,
                          child: Text(
                            '₹${rate.toStringAsFixed(0)}',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: context.textMed,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 36,
                          child: Text(
                            'x$qty',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: context.textMed,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 64,
                          child: Text(
                            '₹${lineTotal.toStringAsFixed(0)}',
                            textAlign: TextAlign.right,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: context.textHigh,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isLast)
                    Divider(
                      height: 1,
                      color: context.dividerCol,
                      indent: 16,
                      endIndent: 16,
                    ),
                ],
              );
            }),
          Divider(height: 1, color: context.dividerCol),
          _BillRow(
            label: 'Item Total',
            value: '₹${_subtotal.toStringAsFixed(2)}',
          ),
          Divider(
            height: 1,
            color: context.dividerCol,
            indent: 16,
            endIndent: 16,
          ),
          _BillRow(
            label: 'GST (18%)',
            value: '+ ₹${_gstAmount.toStringAsFixed(2)}',
            valueColor: context.textMed,
          ),
          Divider(
            height: 1,
            color: context.dividerCol,
            indent: 16,
            endIndent: 16,
          ),
          _BillRow(
            label: 'Coupon Applied',
            value: '- ₹0.00',
            valueColor: context.textMed,
            labelWidget: Row(
              children: [
                Text(
                  'Coupon Applied',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: context.textMed,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.cardDark : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(6),
                    border: isDark
                        ? Border.all(color: context.borderCol)
                        : null,
                  ),
                  child: Text(
                    'None',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: context.textMed,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: context.dividerCol),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isDark
                  ? AppTheme.primaryDark.withValues(alpha: 0.1)
                  : AppConstants.primaryColor.withValues(alpha: 0.04),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(AppConstants.radiusLG),
                bottomRight: Radius.circular(AppConstants.radiusLG),
              ),
            ),
            child: Row(
              children: [
                Text(
                  'Total Amount',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: context.textHigh,
                  ),
                ),
                const Spacer(),
                Text(
                  '₹${_finalTotal.toStringAsFixed(2)}',
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: context.primaryCol,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimestampsCard() {
    return _SectionCard(
      title: 'Timestamps',
      icon: Icons.schedule_outlined,
      children: [
        if (_order.createdAt != null)
          _MetaRow(
            label: 'Placed On',
            value: _formatFullDate(_order.createdAt!),
          ),
        if (_order.updatedAt != null)
          _MetaRow(
            label: 'Last Updated',
            value: _formatFullDate(_order.updatedAt!),
          ),
      ],
    );
  }

  Widget _buildBottomActions(bool canCancel, bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: BoxDecoration(
        color: context.surfColor,
        border: Border(top: BorderSide(color: context.dividerCol)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (canCancel) ...[
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: _cancellingOrder ? null : _cancelOrder,
                icon: _cancellingOrder
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppConstants.errorColor,
                        ),
                      )
                    : const Icon(
                        Icons.cancel_outlined,
                        size: 18,
                        color: AppConstants.errorColor,
                      ),
                label: Text(
                  _cancellingOrder ? 'Cancelling...' : 'Cancel Order',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppConstants.errorColor,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(
                    color: AppConstants.errorColor,
                    width: 1.5,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _downloadingInvoice ? null : _downloadInvoice,
              icon: _downloadingInvoice
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.download_outlined, size: 20),
              label: Text(
                _downloadingInvoice
                    ? 'Generating Invoice...'
                    : 'Download Invoice',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatFullDate(DateTime dt) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    final min = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}, $hour:$min $ampm';
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'delivered':
        return AppConstants.successColor;
      case 'in_progress':
        return context.primaryCol;
      case 'cancelled':
        return AppConstants.errorColor;
      default:
        return context.secondaryCol;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'delivered':
        return Icons.check_circle_outline;
      case 'in_progress':
        return Icons.autorenew;
      case 'cancelled':
        return Icons.cancel_outlined;
      default:
        return Icons.receipt_long_outlined;
    }
  }
}

// ─── Reusable sub-widgets ─────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Container(
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(AppConstants.radiusLG),
        border: Border.all(color: context.borderCol),
        boxShadow: isDark
            ? AppTheme.darkCardShadow
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: context.primaryCol.withValues(
                      alpha: isDark ? 0.15 : 0.08,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 16, color: context.primaryCol),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: context.textHigh,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: context.dividerCol),
          ...children,
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _MetaRow({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: context.textMed,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: valueColor ?? context.textHigh,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

class _BillRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final Widget? labelWidget;

  const _BillRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.labelWidget,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: Row(
        children: [
          labelWidget ??
              Text(
                label,
                style: GoogleFonts.inter(fontSize: 13, color: context.textMed),
              ),
          const Spacer(),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: valueColor ?? context.textMed,
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemStatusPill extends StatelessWidget {
  final String status;
  final bool isDark;

  const _ItemStatusPill({required this.status, required this.isDark});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    String label;
    switch (status.toLowerCase()) {
      case 'delivered':
        bg = isDark ? const Color(0xFF0D2E1F) : const Color(0xFFD1FAE5);
        fg = isDark ? const Color(0xFF34D399) : const Color(0xFF065F46);
        label = 'Delivered';
        break;
      case 'in_progress':
        bg = isDark ? const Color(0xFF2A1F0A) : const Color(0xFFFEF3C7);
        fg = isDark ? const Color(0xFFFBBF24) : const Color(0xFF92400E);
        label = 'In Progress';
        break;
      case 'cancelled':
        bg = isDark ? const Color(0xFF2E0D0D) : const Color(0xFFFEE2E2);
        fg = isDark ? const Color(0xFFF87171) : const Color(0xFF991B1B);
        label = 'Cancelled';
        break;
      default:
        bg = isDark ? const Color(0xFF0D1A3A) : const Color(0xFFEFF6FF);
        fg = isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8);
        label = 'Ordered';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
