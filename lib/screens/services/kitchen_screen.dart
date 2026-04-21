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

class KitchenScreen extends StatefulWidget {
  const KitchenScreen({super.key});

  @override
  State<KitchenScreen> createState() => _KitchenScreenState();
}

class _KitchenScreenState extends State<KitchenScreen> {
  late final ServiceRepository _serviceRepo;
  late final OrderRepository _orderRepo;
  List<KitchenItem> _items = [];
  bool _isLoading = true;
  bool _isPlacingOrder = false;
  String? _error;
  String? _propertyId;
  String? _servId;
  String? _serviceName;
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
      _serviceName = args['serviceName'] as String?;
      _stayId = args['stayId'] as String?;
      _userId = args['userId'] as String?;
      _roomId = args['roomId'] as String?;
    }
    // Fallback to StaySession if not passed via args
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
          ? await _serviceRepo.getKitchenItems(_propertyId!)
          : await _serviceRepo.getAllKitchenItems();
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

  List<KitchenItem> get _cartItems =>
      _items.where((i) => i.quantity > 0).toList();
  double get _cartTotal =>
      _cartItems.fold(0, (sum, i) => sum + i.effectivePrice * i.quantity);
  int get _cartCount => _cartItems.fold(0, (sum, i) => sum + i.quantity);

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
        _showOrderSuccess();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isPlacingOrder = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to place order: ${e.toString()}',
              style: GoogleFonts.inter(color: Colors.white),
            ),
            backgroundColor: AppConstants.errorColor,
          ),
        );
      }
    }
  }

  void _showOrderSuccess() {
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
              'Order Placed!',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppConstants.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your order has been received and will be delivered soon.',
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

  Map<String, List<KitchenItem>> get _groupedItems {
    final map = <String, List<KitchenItem>>{};
    for (final item in _items) {
      final cat = item.category ?? 'Other';
      map.putIfAbsent(cat, () => []).add(item);
    }
    return map;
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
          _serviceName ?? 'Room Service',
          style: GoogleFonts.dmSans(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        actions: [
          if (_cartCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Stack(
                alignment: Alignment.topRight,
                children: [
                  const Icon(
                    Icons.shopping_bag_outlined,
                    color: AppTheme.primaryDark,
                    size: 26,
                  ),
                  Container(
                    width: 16,
                    height: 16,
                    decoration: const BoxDecoration(
                      color: AppTheme.accentDark,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '$_cartCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      body: _isLoading
          ? SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: Column(
                children: [
                  const SizedBox(height: 24),
                  const ZappyLoadingScreen(message: 'Loading menu...'),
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
                    'Failed to load menu',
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
                'No menu items available',
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  color: AppTheme.textMediumEmphasisDark,
                ),
              ),
            )
          : _buildMenuList(),
      bottomNavigationBar: _cartItems.isNotEmpty ? _buildCartBar() : null,
    );
  }

  Widget _buildMenuList() {
    final grouped = _groupedItems;
    final categories = grouped.keys.toList();

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      itemCount: categories.length,
      itemBuilder: (context, catIndex) {
        final category = categories[catIndex];
        final items = grouped[category]!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                category,
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppConstants.textPrimary,
                ),
              ),
            ),
            ...items.map(
              (item) => _KitchenItemCard(
                item: item,
                onQuantityChanged: (qty) {
                  setState(() => item.quantity = qty);
                },
              ),
            ),
          ],
        );
      },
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
                      'Place Order ($_cartCount items)',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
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

class _KitchenItemCard extends StatelessWidget {
  final KitchenItem item;
  final ValueChanged<int> onQuantityChanged;

  const _KitchenItemCard({required this.item, required this.onQuantityChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(AppConstants.radiusLG),
        border: Border.all(color: AppTheme.borderDark),
        boxShadow: AppTheme.darkCardShadow,
      ),
      child: Row(
        children: [
          // Veg/Non-veg indicator + image
          Column(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: item.isVeg == true
                        ? AppConstants.successColor
                        : AppConstants.errorColor,
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Center(
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: item.isVeg == true
                          ? AppConstants.successColor
                          : AppConstants.errorColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: item.imageUrl != null && item.imageUrl!.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: item.imageUrl!,
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => Container(
                          width: 64,
                          height: 64,
                          color: AppTheme.elevatedDark,
                          child: const Icon(
                            Icons.restaurant,
                            color: AppTheme.textMediumEmphasisDark,
                            size: 28,
                          ),
                        ),
                      )
                    : Container(
                        width: 64,
                        height: 64,
                        color: AppTheme.elevatedDark,
                        child: const Icon(
                          Icons.restaurant,
                          color: AppTheme.textMediumEmphasisDark,
                          size: 28,
                        ),
                      ),
              ),
            ],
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      '₹${item.effectivePrice.toStringAsFixed(0)}',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryDark,
                      ),
                    ),
                    if (item.discount != null && item.discount! > 0) ...[
                      const SizedBox(width: 6),
                      Text(
                        '₹${item.mrp?.toStringAsFixed(0)}',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: AppTheme.textMediumEmphasisDark,
                          decoration: TextDecoration.lineThrough,
                          decorationColor: AppTheme.textMediumEmphasisDark,
                        ),
                      ),
                    ],
                    if (item.prepTime != null) ...[
                      const SizedBox(width: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.access_time,
                            size: 11,
                            color: AppTheme.textMediumEmphasisDark,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '${item.prepTime}m',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: AppTheme.textMediumEmphasisDark,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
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
