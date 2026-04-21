import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_constants.dart';
import '../../models/order_model.dart';
import '../../repositories/order_repository.dart';
import '../../services/auth_service.dart';
import '../../services/stay_session.dart';
import '../../services/supabase_service.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_theme.dart';
import 'package:universal_html/html.dart'
    as html; // ignore: avoid_web_libraries_in_flutter

// ignore_for_file: avoid_web_libraries_in_flutter
// ignore: uri_does_not_exist

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  late final OrderRepository _repo;
  List<ServiceOrder> _orders = [];
  bool _isLoading = true;
  bool _isCheckingOut = false;
  bool _isDownloadingBill = false;
  String? _error;
  int _selectedPaymentIndex = 0;

  // Coupon / discount state
  final TextEditingController _couponController = TextEditingController();
  bool _couponApplied = false;
  String? _couponError;
  static const String _validCoupon = 'ZAP10';
  static const double _discountPercent = 10.0;

  final GlobalKey _billKey = GlobalKey();

  static const List<_PaymentOption> _paymentOptions = [
    _PaymentOption(
      icon: Icons.credit_card_rounded,
      label: 'Credit / Debit Card',
      subtitle: 'Visa, Mastercard, RuPay',
    ),
    _PaymentOption(
      icon: Icons.account_balance_wallet_rounded,
      label: 'UPI',
      subtitle: 'GPay, PhonePe, Paytm',
    ),
    _PaymentOption(
      icon: Icons.account_balance_rounded,
      label: 'Net Banking',
      subtitle: 'All major banks',
    ),
    _PaymentOption(
      icon: Icons.payments_rounded,
      label: 'Pay at Counter',
      subtitle: 'Cash or card at front desk',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _repo = OrderRepository(SupabaseService.instance.client);
    _loadOrders();
  }

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  Future<void> _loadOrders() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final stayId = StaySession.instance.stayId;
      final orders = stayId.isNotEmpty
          ? await _repo.getOrdersByStay(stayId: stayId)
          : [];
      if (mounted) {
        setState(() {
          _orders = orders as List<ServiceOrder>;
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

  double get _grandTotal =>
      _orders.fold(0.0, (sum, o) => sum + (o.soTotal ?? 0.0));

  int get _totalItems => _orders.length;

  double get _discountAmount =>
      _couponApplied ? (_grandTotal * _discountPercent / 100) : 0.0;

  double get _finalTotal => _grandTotal - _discountAmount;

  Future<void> _downloadBill() async {
    setState(() => _isDownloadingBill = true);
    try {
      await Future.delayed(const Duration(milliseconds: 300));
      final boundary =
          _billKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        _showSnack('Unable to capture bill. Please try again.');
        return;
      }
      final image = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        _showSnack('Failed to generate bill image.');
        return;
      }
      final pngBytes = byteData.buffer.asUint8List();
      await _saveBillImage(pngBytes);
    } catch (e) {
      _showSnack('Could not download bill. Please try again.');
    } finally {
      if (mounted) setState(() => _isDownloadingBill = false);
    }
  }

  Future<void> _saveBillImage(Uint8List bytes) async {
    if (kIsWeb) {
      try {
        final blob = html.Blob([bytes], 'image/png');
        final url = html.Url.createObjectUrlFromBlob(blob);
        final anchor = html.AnchorElement(href: url)
          ..setAttribute(
            'download',
            'checkout_bill_${DateTime.now().millisecondsSinceEpoch}.png',
          )
          ..click();
        html.Url.revokeObjectUrl(url);
        _showSnack('Bill downloaded successfully!');
      } catch (_) {
        _showSnack('Download initiated.');
      }
    } else {
      _showSnack('Bill captured (${bytes.length ~/ 1024} KB).');
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.inter(color: Colors.white)),
        backgroundColor: AppConstants.primaryColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _confirmCheckout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _ConfirmCheckoutDialog(
        total: _finalTotal,
        paymentMethod: _paymentOptions[_selectedPaymentIndex].label,
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isCheckingOut = true);

    try {
      final session = StaySession.instance;
      if (session.isMainUser) {
        await AuthService.instance.checkoutMainUser(session.stayId);
      } else {
        await AuthService.instance.checkoutGuestUser(
          session.stayId,
          session.roomId,
        );
      }

      session.clear();

      if (mounted) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => _CheckoutSuccessDialog(
            paymentMethod: _paymentOptions[_selectedPaymentIndex].label,
          ),
        );
        if (mounted) {
          Navigator.pushNamedAndRemoveUntil(
            context,
            AppRoutes.mainNav,
            (route) => false,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCheckingOut = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Checkout failed. Please try again.',
              style: GoogleFonts.inter(color: Colors.white),
            ),
            backgroundColor: AppConstants.errorColor,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConstants.radiusMD),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        backgroundColor: context.surfColor,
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
          'Checkout',
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: context.textHigh,
            letterSpacing: -0.3,
          ),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: context.dividerCol),
        ),
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                color: context.primaryCol,
                strokeWidth: 2,
              ),
            )
          : _error != null
          ? _buildError()
          : _buildContent(),
      bottomNavigationBar: _isLoading || _error != null
          ? null
          : _buildBottomBar(),
    );
  }

  Widget _buildError() {
    return Center(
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
    );
  }

  Widget _buildContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RepaintBoundary(
            key: _billKey,
            child: Container(
              color: context.bgColor,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStayInfoCard(),
                  const SizedBox(height: 24),
                  _buildOrdersSummary(),
                  const SizedBox(height: 24),
                  _buildCouponSection(),
                  const SizedBox(height: 24),
                  _buildBillSummary(),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          _buildPaymentSection(),
          const SizedBox(height: 16),
          // Download Bill button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _isDownloadingBill ? null : _downloadBill,
              icon: _isDownloadingBill
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: context.primaryCol,
                      ),
                    )
                  : const Icon(Icons.download_outlined, size: 18),
              label: Text(
                _isDownloadingBill
                    ? 'Generating Bill...'
                    : 'Download Complete Bill',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStayInfoCard() {
    final session = StaySession.instance;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryDark, Color(0xFF8B0000)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppConstants.radiusLG),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryDark.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.hotel, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.hotel?.displayName ?? 'Your Stay',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  session.isMainUser ? 'Main Guest' : 'Guest',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$_totalItems order${_totalItems != 1 ? 's' : ''}',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersSummary() {
    final isDark = context.isDark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Order Summary',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: context.textHigh,
          ),
        ),
        const SizedBox(height: 12),
        if (_orders.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: context.cardColor,
              borderRadius: BorderRadius.circular(AppConstants.radiusLG),
              border: Border.all(color: context.borderCol),
            ),
            child: Center(
              child: Column(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 36,
                    color: context.textMed.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'No orders placed during this stay',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: context.textMed,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          Container(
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
              children: List.generate(_orders.length, (i) {
                final order = _orders[i];
                final isLast = i == _orders.length - 1;
                return Column(
                  children: [
                    _OrderRow(order: order),
                    if (!isLast)
                      Divider(
                        height: 1,
                        indent: 16,
                        endIndent: 16,
                        color: context.dividerCol,
                      ),
                  ],
                );
              }),
            ),
          ),
      ],
    );
  }

  Widget _buildPaymentSection() {
    final isDark = context.isDark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Payment Method',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: context.textHigh,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Payment gateway integration coming soon',
          style: GoogleFonts.inter(fontSize: 12, color: context.textMed),
        ),
        const SizedBox(height: 12),
        Container(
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
            children: List.generate(_paymentOptions.length, (i) {
              final option = _paymentOptions[i];
              final isSelected = _selectedPaymentIndex == i;
              final isLast = i == _paymentOptions.length - 1;
              return Column(
                children: [
                  _PaymentOptionTile(
                    option: option,
                    isSelected: isSelected,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedPaymentIndex = i);
                    },
                  ),
                  if (!isLast)
                    Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: context.dividerCol,
                    ),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildCouponSection() {
    final isDark = context.isDark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Promo Code',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: context.textHigh,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(AppConstants.radiusLG),
            border: Border.all(
              color: _couponApplied
                  ? AppConstants.successColor
                  : _couponError != null
                  ? AppConstants.errorColor
                  : context.borderCol,
              width: _couponApplied || _couponError != null ? 1.5 : 1,
            ),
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
          child: Row(
            children: [
              Icon(
                Icons.local_offer_outlined,
                size: 18,
                color: _couponApplied
                    ? AppConstants.successColor
                    : context.textMed,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _couponController,
                  enabled: !_couponApplied,
                  textCapitalization: TextCapitalization.characters,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: context.textHigh,
                    letterSpacing: 1.2,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Enter promo code',
                    hintStyle: GoogleFonts.inter(
                      fontSize: 13,
                      color: context.textMed,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (_) {
                    if (_couponError != null) {
                      setState(() => _couponError = null);
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              if (_couponApplied)
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _couponApplied = false;
                      _couponController.clear();
                      _couponError = null;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppConstants.errorColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Remove',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppConstants.errorColor,
                      ),
                    ),
                  ),
                )
              else
                GestureDetector(
                  onTap: _applyCoupon,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: context.primaryCol,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Apply',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (_couponApplied) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                size: 14,
                color: AppConstants.successColor,
              ),
              const SizedBox(width: 5),
              Text(
                '10% discount applied! You save ₹${_discountAmount.toStringAsFixed(2)}',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppConstants.successColor,
                ),
              ),
            ],
          ),
        ] else if (_couponError != null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.error_outline,
                size: 13,
                color: AppConstants.errorColor,
              ),
              const SizedBox(width: 5),
              Text(
                _couponError!,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: AppConstants.errorColor,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  void _applyCoupon() {
    final code = _couponController.text.trim().toUpperCase();
    if (code.isEmpty) {
      setState(() => _couponError = 'Please enter a promo code');
      return;
    }
    if (code == _validCoupon) {
      setState(() {
        _couponApplied = true;
        _couponError = null;
      });
      _showSnack('🎉 Code ZAP10 applied! 10% discount activated.');
    } else {
      setState(() => _couponError = 'Invalid promo code. Try ZAP10');
    }
  }

  Widget _buildBillSummary() {
    final serviceTotal = _grandTotal;
    const taxes = 0.0;
    final grandTotal = serviceTotal + taxes;
    final isDark = context.isDark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bill Summary',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: context.textHigh,
          ),
        ),
        const SizedBox(height: 12),
        Container(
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
            children: [
              _BillRow(
                label: 'Service Orders ($_totalItems)',
                value: '₹${serviceTotal.toStringAsFixed(2)}',
              ),
              const SizedBox(height: 10),
              _BillRow(
                label: 'Taxes & Fees',
                value: taxes == 0 ? 'Included' : '₹${taxes.toStringAsFixed(2)}',
                valueColor: context.textMed,
              ),
              if (_couponApplied) ...[
                const SizedBox(height: 10),
                _BillRow(
                  label: 'Discount (ZAP10 - 10%)',
                  value: '- ₹${_discountAmount.toStringAsFixed(2)}',
                  valueColor: AppConstants.successColor,
                ),
              ],
              const SizedBox(height: 14),
              Divider(height: 1, color: context.dividerCol),
              const SizedBox(height: 14),
              _BillRow(
                label: 'Total Amount',
                value: '₹${_finalTotal.toStringAsFixed(2)}',
                isBold: true,
                valueColor: context.primaryCol,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      decoration: BoxDecoration(
        color: context.surfColor,
        border: Border(top: BorderSide(color: context.dividerCol)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: context.textMed,
                  ),
                ),
                Text(
                  '₹${_finalTotal.toStringAsFixed(2)}',
                  style: GoogleFonts.inter(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: context.primaryCol,
                    letterSpacing: -0.5,
                  ),
                ),
                if (_couponApplied)
                  Text(
                    'Saved ₹${_discountAmount.toStringAsFixed(2)}',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppConstants.successColor,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _isCheckingOut ? null : _confirmCheckout,
                  child: _isCheckingOut
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          'Confirm Checkout',
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.2,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Sub-widgets ──────────────────────────────────────────────────────────────

class _OrderRow extends StatelessWidget {
  final ServiceOrder order;
  const _OrderRow({required this.order});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: context.primaryCol.withValues(
                alpha: context.isDark ? 0.15 : 0.08,
              ),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              Icons.receipt_long_outlined,
              color: context.primaryCol,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.serviceName ?? order.orderType ?? 'Service Order',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: context.textHigh,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  order.shortId,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: context.textMed,
                  ),
                ),
              ],
            ),
          ),
          Text(
            order.soTotal != null
                ? '₹${order.soTotal!.toStringAsFixed(2)}'
                : '—',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: context.textHigh,
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentOptionTile extends StatelessWidget {
  final _PaymentOption option;
  final bool isSelected;
  final VoidCallback onTap;

  const _PaymentOptionTile({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? context.primaryCol.withValues(alpha: isDark ? 0.12 : 0.04)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(AppConstants.radiusLG),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isSelected
                    ? context.primaryCol.withValues(alpha: isDark ? 0.2 : 0.12)
                    : context.surfColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                option.icon,
                size: 20,
                color: isSelected ? context.primaryCol : context.textMed,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    option.label,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: context.textHigh,
                    ),
                  ),
                  Text(
                    option.subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: context.textMed,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? context.primaryCol : context.borderCol,
                  width: isSelected ? 6 : 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BillRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  const _BillRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: isBold ? 15 : 13,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
            color: isBold ? context.textHigh : context.textMed,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: isBold ? 16 : 13,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w500,
            color: valueColor ?? context.textHigh,
          ),
        ),
      ],
    );
  }
}

class _ConfirmCheckoutDialog extends StatelessWidget {
  final double total;
  final String paymentMethod;

  const _ConfirmCheckoutDialog({
    required this.total,
    required this.paymentMethod,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Dialog(
      backgroundColor: isDark ? AppTheme.cardDark : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusXL),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: context.primaryCol.withValues(
                  alpha: isDark ? 0.15 : 0.08,
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.logout_rounded,
                size: 30,
                color: context.primaryCol,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Confirm Checkout',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: context.textHigh,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You are about to check out and pay',
              style: GoogleFonts.inter(fontSize: 13, color: context.textMed),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.surfColor,
                borderRadius: BorderRadius.circular(AppConstants.radiusMD),
                border: isDark ? Border.all(color: context.borderCol) : null,
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Amount',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: context.textMed,
                        ),
                      ),
                      Text(
                        '₹${total.toStringAsFixed(2)}',
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: context.primaryCol,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Payment via',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: context.textMed,
                        ),
                      ),
                      Text(
                        paymentMethod,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: context.textHigh,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(
                      'Cancel',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600,
                        color: context.textMed,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(
                      'Checkout',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckoutSuccessDialog extends StatelessWidget {
  final String paymentMethod;
  const _CheckoutSuccessDialog({required this.paymentMethod});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Dialog(
      backgroundColor: isDark ? AppTheme.cardDark : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusXL),
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppConstants.successColor.withValues(
                  alpha: isDark ? 0.15 : 0.1,
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                size: 40,
                color: AppConstants.successColor,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Checked Out!',
              style: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: context.textHigh,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Thank you for staying with us.\nWe hope to see you again.',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: context.textMed,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.goldDark : AppConstants.goldLight,
                borderRadius: BorderRadius.circular(AppConstants.radiusMD),
                border: isDark
                    ? Border.all(
                        color: AppTheme.primaryDark.withValues(alpha: 0.3),
                      )
                    : null,
              ),
              child: Text(
                'Payment: $paymentMethod',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: context.secondaryCol,
                ),
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Done',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentOption {
  final IconData icon;
  final String label;
  final String subtitle;

  const _PaymentOption({
    required this.icon,
    required this.label,
    required this.subtitle,
  });
}
