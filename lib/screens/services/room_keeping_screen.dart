import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/constants/app_constants.dart';
import '../../models/service_model.dart';
import '../../repositories/service_repository.dart';
import '../../repositories/order_repository.dart';
import '../../services/supabase_service.dart';
import '../../services/stay_session.dart';
import '../../widgets/quantity_selector.dart';
import '../../theme/app_theme.dart';
import '../../widgets/skeleton_loader.dart';

class RoomKeepingScreen extends StatefulWidget {
  const RoomKeepingScreen({super.key});

  @override
  State<RoomKeepingScreen> createState() => _RoomKeepingScreenState();
}

class _RoomKeepingScreenState extends State<RoomKeepingScreen> {
  late final ServiceRepository _serviceRepo;
  late final OrderRepository _orderRepo;
  List<RoomKeepingItem> _items = [];
  bool _isLoading = true;
  bool _isPlacingOrder = false;
  String? _error;
  String? _propertyId;
  String? _servId;
  String? _stayId;
  String? _userId;
  String? _roomId;

  @override
  void initState() {
    super.initState();
    _serviceRepo = ServiceRepository(SupabaseService.instance.client);
    _orderRepo = OrderRepository(SupabaseService.instance.client);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map<String, dynamic>) {
      _propertyId = args['propertyId'] as String?;
      _servId = args['servId'] as String?;
      _stayId = args['stayId'] as String?;
      _userId = args['userId'] as String?;
      _roomId = args['roomId'] as String?;
    }
    _stayId ??= StaySession.instance.stayId.isNotEmpty
        ? StaySession.instance.stayId
        : null;
    _userId ??= StaySession.instance.userId.isNotEmpty
        ? StaySession.instance.userId
        : null;
    _roomId ??= StaySession.instance.roomId.isNotEmpty
        ? StaySession.instance.roomId
        : null;
    _loadItems();
  }

  Future<void> _loadItems() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final items = _propertyId != null
          ? await _serviceRepo.getRoomKeepingItems(_propertyId!)
          : await _serviceRepo.getAllRoomKeepingItems();
      if (mounted) {
        setState(() {
          _items = items;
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

  List<RoomKeepingItem> get _cartItems =>
      _items.where((i) => i.quantity > 0).toList();
  double get _cartTotal =>
      _cartItems.fold(0, (sum, i) => sum + i.effectivePrice * i.quantity);

  bool get _canOrder =>
      _stayId != null &&
      _userId != null &&
      _stayId!.isNotEmpty &&
      _userId!.isNotEmpty;

  Future<void> _placeOrder() async {
    if (_cartItems.isEmpty) return;
    if (!_canOrder) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'You must be checked in to place an order.',
            style: GoogleFonts.inter(color: Colors.white),
          ),
          backgroundColor: AppConstants.errorColor,
        ),
      );
      return;
    }

    setState(() => _isPlacingOrder = true);
    try {
      final servId =
          _servId ?? (_items.isNotEmpty ? _items.first.servId : null) ?? '';

      final orderItems = _cartItems
          .map(
            (i) => {
              'item_name': i.displayName,
              'item_sp': i.effectivePrice,
              'qty': i.quantity,
              'cost': i.effectivePrice * i.quantity,
              'status': 'ordered',
            },
          )
          .toList();

      await _orderRepo.placeOrder(
        servId: servId,
        stayId: _stayId!,
        userId: _userId!,
        roomId: _roomId ?? '',
        total: _cartTotal,
        items: orderItems,
      );

      if (mounted) {
        setState(() {
          for (final item in _items) {
            item.quantity = 0;
          }
          _isPlacingOrder = false;
        });
        _showSuccess();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isPlacingOrder = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to place request: $e',
              style: GoogleFonts.inter(color: Colors.white),
            ),
            backgroundColor: AppConstants.errorColor,
          ),
        );
      }
    }
  }

  void _showSuccess() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusXL),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: Color(0xFFD1FAE5),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check,
                color: Color(0xFF059669),
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Request Sent!',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppConstants.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your housekeeping request has been received.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: AppConstants.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppConstants.primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.radiusMD),
                  ),
                ),
                child: Text(
                  'Done',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundDark,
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
              Icons.arrow_back_ios_new,
              size: 16,
              color: Colors.white,
            ),
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Housekeeping',
          style: GoogleFonts.dmSans(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
      body: _isLoading
          ? SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: Column(
                children: [
                  const SizedBox(height: 24),
                  const ZappyLoadingScreen(message: 'Loading services...'),
                  const SizedBox(height: 32),
                  const ServiceItemSkeleton(),
                  const ServiceItemSkeleton(),
                  const ServiceItemSkeleton(),
                  const ServiceItemSkeleton(),
                ],
              ),
            )
          : _error != null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryDark.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.error_outline,
                      size: 32,
                      color: AppTheme.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Failed to load items',
                    style: GoogleFonts.dmSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: _loadItems,
                    child: Text(
                      'Retry',
                      style: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            )
          : _items.isEmpty
          ? Center(
              child: Text(
                'No housekeeping items available',
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  color: AppConstants.textSecondary,
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              itemCount: _items.length,
              itemBuilder: (context, index) => _RoomKeepingItemCard(
                item: _items[index],
                onQuantityChanged: (qty) =>
                    setState(() => _items[index].quantity = qty),
              ),
            ),
      bottomNavigationBar: _cartItems.isNotEmpty ? _buildCartBar() : null,
    );
  }

  Widget _buildCartBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        border: Border(top: BorderSide(color: AppTheme.borderDark)),
        boxShadow: AppTheme.darkCardShadow,
      ),
      child: SizedBox(
        height: 52,
        child: ElevatedButton(
          onPressed: _isPlacingOrder ? null : _placeOrder,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryDark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConstants.radiusMD),
            ),
            elevation: 0,
          ),
          child: _isPlacingOrder
              ? const CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Place Request',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    if (_cartTotal > 0)
                      Text(
                        '₹${_cartTotal.toStringAsFixed(0)}',
                        style: GoogleFonts.inter(
                          color: AppTheme.accentDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _RoomKeepingItemCard extends StatelessWidget {
  final RoomKeepingItem item;
  final ValueChanged<int> onQuantityChanged;

  const _RoomKeepingItemCard({
    required this.item,
    required this.onQuantityChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(AppConstants.radiusLG),
        border: Border.all(color: AppTheme.borderDark),
        boxShadow: AppTheme.darkCardShadow,
      ),
      child: Row(
        children: [
          if (item.imageUrl != null && item.imageUrl!.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: CachedNetworkImage(
                imageUrl: item.imageUrl!,
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => Container(
                  width: 56,
                  height: 56,
                  color: AppTheme.elevatedDark,
                  child: const Icon(
                    Icons.cleaning_services,
                    color: AppTheme.textMediumEmphasisDark,
                    size: 24,
                  ),
                ),
              ),
            )
          else
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppTheme.primaryDark.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.cleaning_services,
                color: AppTheme.primaryDark,
                size: 24,
              ),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.displayName,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textHighEmphasisDark,
                  ),
                ),
                if (item.description != null &&
                    item.description!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.description!,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: AppTheme.textMediumEmphasisDark,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 4),
                item.isFree
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppConstants.successColor.withValues(
                            alpha: 0.12,
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Free (${item.freeUnitCnt} units)',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppConstants.successColor,
                          ),
                        ),
                      )
                    : Text(
                        '₹${item.effectivePrice.toStringAsFixed(0)}',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryDark,
                        ),
                      ),
              ],
            ),
          ),
          QuantitySelector(
            quantity: item.quantity,
            onIncrement: () => onQuantityChanged(item.quantity + 1),
            onDecrement: () => onQuantityChanged(item.quantity - 1),
          ),
        ],
      ),
    );
  }
}
