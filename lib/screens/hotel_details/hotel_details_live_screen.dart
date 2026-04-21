import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_constants.dart';
import '../../models/hotel_model.dart';
import '../../models/order_model.dart';
import '../../repositories/hotel_repository.dart';
import '../../repositories/order_repository.dart';
import '../../services/supabase_service.dart';
import '../../services/auth_service.dart';
import '../../services/stay_session.dart';
import '../../widgets/custom_icon_widget.dart';
import '../../routes/app_routes.dart';
import '../../screens/orders/orders_screen.dart';
import '../../screens/profile/profile_screen.dart';
import '../../screens/checkout/checkout_screen.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_drawer.dart';
import '../../repositories/precheckin_repository.dart';
import '../../models/precheckin_model.dart';

class HotelDetailsLiveScreen extends StatefulWidget {
  final HotelProperty hotel;
  final bool isEmbedded;

  const HotelDetailsLiveScreen({
    super.key,
    required this.hotel,
    this.isEmbedded = false,
  });

  @override
  State<HotelDetailsLiveScreen> createState() => _HotelDetailsLiveScreenState();
}

class _HotelDetailsLiveScreenState extends State<HotelDetailsLiveScreen> {
  late final HotelRepository _repo;
  late final OrderRepository _orderRepo;
  List<ServiceModel> _services = [];
  List<ServiceOrder> _recentOrders = [];
  bool _isLoading = true;
  bool _isFavorite = false;
  bool _isCheckingOut = false;
  String? _roomType;
  final PageController _pageController = PageController();

  // Pre-checkin state
  late final PreCheckinRepository _preCheckinRepo;
  PreCheckinRequest? _preCheckinRequest;

  // Bottom nav index for checked-in mode: 0=Home, 1=Offers, 2=Inbox, 3=Account
  int _checkedInNavIndex = 0;

  bool get _isCheckedIn =>
      StaySession.instance.hasActiveStay &&
      StaySession.instance.propertyId == widget.hotel.propertyId;

  /// True if user has an accepted pre-checkin for this property
  bool get _hasAcceptedPreCheckin =>
      _preCheckinRequest != null &&
      (_preCheckinRequest!.isAccepted || _preCheckinRequest!.isCheckedIn);

  /// True if user can access services (checked-in OR pre-checkin accepted)
  bool get _canAccessServices => _isCheckedIn || _hasAcceptedPreCheckin;

  @override
  void initState() {
    super.initState();
    _repo = HotelRepository(SupabaseService.instance.client);
    _orderRepo = OrderRepository(SupabaseService.instance.client);
    _preCheckinRepo = PreCheckinRepository(SupabaseService.instance.client);
    _loadServices();
    _loadRecentOrders();
    _loadRoomType();
    _loadPreCheckinStatus();
    StaySession.instance.addListener(_onSessionChanged);
  }

  @override
  void dispose() {
    _pageController.dispose();
    StaySession.instance.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadServices() async {
    try {
      final services = await _repo.getServicesForProperty(
        widget.hotel.propertyId,
      );
      if (mounted) {
        setState(() {
          _services = services;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadRecentOrders() async {
    try {
      final stayId = StaySession.instance.stayId;
      if (stayId.isEmpty) return;
      final orders = await _orderRepo.getOrdersByStay(stayId: stayId);
      if (mounted) {
        setState(() {
          _recentOrders = orders.take(3).toList();
        });
      }
    } catch (_) {}
  }

  Future<void> _loadRoomType() async {
    try {
      final roomId = StaySession.instance.roomId;
      if (roomId.isEmpty) return;
      final resp = await SupabaseService.instance.client
          .from('rooms')
          .select('type')
          .eq('room_id', roomId)
          .maybeSingle();
      if (mounted && resp != null) {
        setState(() {
          _roomType = resp['type'] as String?;
        });
      }
    } catch (_) {}
  }

  Future<void> _loadPreCheckinStatus() async {
    try {
      final userId = StaySession.instance.userId;
      final propertyId = widget.hotel.propertyId;
      if (userId.isEmpty || propertyId.isEmpty) return;
      final request = await _preCheckinRepo.getRequestForUserAndProperty(
        userId: userId,
        propertyId: propertyId,
      );
      if (mounted) {
        setState(() => _preCheckinRequest = request);
      }
    } catch (_) {}
  }

  void _navigateToService(ServiceModel service) {
    if (!_canAccessServices) {
      _showNotCheckedInDialog();
      return;
    }
    final stayId = _isCheckedIn
        ? StaySession.instance.stayId
        : (_preCheckinRequest?.stayId ?? '');
    final roomId = _isCheckedIn
        ? StaySession.instance.roomId
        : (_preCheckinRequest?.roomId ?? '');
    Navigator.of(context, rootNavigator: true).pushNamed(
      service.routeName,
      arguments: {
        'propertyId': widget.hotel.propertyId,
        'servId': service.servId,
        'serviceName': service.displayName,
        'stayId': stayId,
        'userId': StaySession.instance.userId,
        'roomId': roomId,
      },
    );
  }

  void _navigateToDefaultService(String route) {
    if (!_canAccessServices) {
      _showNotCheckedInDialog();
      return;
    }
    final stayId = _isCheckedIn
        ? StaySession.instance.stayId
        : (_preCheckinRequest?.stayId ?? '');
    final roomId = _isCheckedIn
        ? StaySession.instance.roomId
        : (_preCheckinRequest?.roomId ?? '');
    Navigator.of(context, rootNavigator: true).pushNamed(
      route,
      arguments: {
        'propertyId': widget.hotel.propertyId,
        'stayId': stayId,
        'userId': StaySession.instance.userId,
        'roomId': roomId,
      },
    );
  }

  void _showNotCheckedInDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusXL),
        ),
        title: Text(
          'Not Checked In',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w700,
            color: AppConstants.textPrimary,
          ),
        ),
        content: Text(
          'You need to be checked in at this hotel to order services.',
          style: GoogleFonts.inter(color: AppConstants.textSecondary),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppConstants.primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusMD),
              ),
            ),
            child: Text(
              'OK',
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

  Future<void> _handleCheckout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusXL),
        ),
        title: Text(
          'Confirm Checkout',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w700,
            color: AppConstants.textPrimary,
          ),
        ),
        content: Text(
          StaySession.instance.isMainUser
              ? 'This will check out all guests and free all rooms under your stay.'
              : 'This will check you out and free your room.',
          style: GoogleFonts.inter(color: AppConstants.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(
                color: AppConstants.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppConstants.errorColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusMD),
              ),
            ),
            child: Text(
              'Checkout',
              style: GoogleFonts.inter(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isCheckingOut = true);
    try {
      final stayId = StaySession.instance.stayId;
      final roomId = StaySession.instance.roomId;
      final isMain = StaySession.instance.isMainUser;

      if (isMain) {
        await AuthService.instance.checkoutMainUser(stayId);
      } else {
        await AuthService.instance.checkoutGuestUser(stayId, roomId);
      }

      StaySession.instance.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Checked out successfully. Thank you for staying!',
              style: GoogleFonts.inter(color: Colors.white),
            ),
            backgroundColor: AppConstants.successColor,
          ),
        );
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil('/main', (route) => false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCheckingOut = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Checkout failed: ${e.toString()}',
              style: GoogleFonts.inter(color: Colors.white),
            ),
            backgroundColor: AppConstants.errorColor,
          ),
        );
      }
    }
  }

  void _handleBackButton() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushNamedAndRemoveUntil('/main', (route) => false);
    }
  }

  void _openHamburgerMenu() {
    openAppDrawer(context, isCheckedIn: _isCheckedIn);
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckedIn && !widget.isEmbedded) {
      return _buildCheckedInScaffold();
    }
    return _buildGuestScaffold();
  }

  // ─── Checked-in layout with bottom nav bar ───────────────────────────────

  Widget _buildCheckedInScaffold() {
    final List<Widget> pages = [
      _buildCheckedInHomeBody(),
      const OrdersScreen(),
      const CheckoutScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      body: IndexedStack(index: _checkedInNavIndex, children: pages),
      bottomNavigationBar: _buildCheckedInBottomNav(),
    );
  }

  Widget _buildCheckedInBottomNav() {
    // 4 tabs: Home(0), Orders(1), Checkout(2), Account(3)
    // Each tab maps directly to the pages list index
    final items = [
      _NavItem(
        icon: Icons.home_outlined,
        activeIcon: Icons.home,
        label: 'Home',
      ),
      _NavItem(
        icon: Icons.receipt_long_outlined,
        activeIcon: Icons.receipt_long,
        label: 'Orders',
      ),
      _NavItem(
        icon: Icons.shopping_cart_checkout_outlined,
        activeIcon: Icons.shopping_cart_checkout,
        label: 'Checkout',
      ),
      _NavItem(
        icon: Icons.person_outline,
        activeIcon: Icons.person,
        label: 'Account',
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        border: const Border(
          top: BorderSide(color: AppTheme.borderDark, width: 0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: List.generate(items.length, (i) {
              final item = items[i];
              final isSelected = _checkedInNavIndex == i;
              final selectedColor = AppTheme.primaryDark;
              final unselectedColor = AppTheme.textMediumEmphasisDark;
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() => _checkedInNavIndex = i);
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(4),
                        decoration: isSelected
                            ? BoxDecoration(
                                color: selectedColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              )
                            : null,
                        child: Icon(
                          isSelected ? item.activeIcon : item.icon,
                          size: 22,
                          color: isSelected ? selectedColor : unselectedColor,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: isSelected ? selectedColor : unselectedColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 3,
                        width: isSelected ? 20 : 0,
                        decoration: BoxDecoration(
                          color: selectedColor,
                          borderRadius: BorderRadius.circular(2),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: selectedColor.withValues(alpha: 0.5),
                                    blurRadius: 6,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  // ─── Guest layout (not checked in) — dark theme ──────────

  Widget _buildGuestScaffold() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      body: _buildGuestHomeBody(),
    );
  }

  Widget _buildGuestHomeBody() {
    final session = StaySession.instance;
    final userName = session.user?.name ?? 'Guest';
    final hotel = widget.hotel;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Back button row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: _openHamburgerMenu,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppTheme.cardDark,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.borderDark),
                        ),
                        child: const Icon(
                          Icons.menu,
                          size: 18,
                          color: AppTheme.textHighEmphasisDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _handleBackButton,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppTheme.cardDark,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.borderDark),
                        ),
                        child: const Icon(
                          Icons.arrow_back_ios_new,
                          size: 16,
                          color: AppTheme.textHighEmphasisDark,
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    _DarkAvatarButton(
                      icon: Icons.notifications_outlined,
                      onTap: () {},
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => setState(() => _isFavorite = !_isFavorite),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppTheme.cardDark,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.borderDark),
                        ),
                        child: Icon(
                          _isFavorite ? Icons.favorite : Icons.favorite_border,
                          size: 18,
                          color: _isFavorite
                              ? AppTheme.primaryDark
                              : AppTheme.textMediumEmphasisDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Greeting row ──────────────────────────────────────────
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _greeting(),
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppTheme.textMediumEmphasisDark,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                Text(
                  userName,
                  style: GoogleFonts.inter(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textHighEmphasisDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Hotel info card ───────────────────────────────────────
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF2C3E6B), Color(0xFF1A2B5F)],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'EXPLORE',
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                color: Colors.white60,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              hotel.displayName.toUpperCase(),
                              style: GoogleFonts.inter(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: 0.3,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'Now',
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                color: Colors.white70,
                              ),
                            ),
                            const Icon(
                              Icons.wb_sunny_outlined,
                              color: Colors.amber,
                              size: 18,
                            ),
                            Text(
                              '20°',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 12,
                        color: Colors.white54,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          hotel.displayAddress.isNotEmpty
                              ? hotel.displayAddress
                              : hotel.displayCity,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: Colors.white54,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Not checked in badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.info_outline,
                          size: 14,
                          color: Colors.white70,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Check in to access all services',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: Colors.white70,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Services section ──────────────────────────────────────
            Text(
              'Services',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textHighEmphasisDark,
              ),
            ),
            const SizedBox(height: 12),
            _buildServicesRowDark(),
            const SizedBox(height: 20),

            // ── Hotel Offers banner ───────────────────────────────────
            _buildHotelOffersBanner(),
            const SizedBox(height: 20),

            // ── Amenities & Contact ───────────────────────────────────
            _buildAmenitiesDark(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // ─── Checked-in home body (reference image design) ───────────────────────

  Widget _buildCheckedInHomeBody() {
    final session = StaySession.instance;
    final userName = session.user?.name ?? 'Guest';
    final hotel = widget.hotel;

    // Parse check-in / checkout dates from stayInfo
    final stayInfo = session.stayInfo;
    final checkInRaw = stayInfo?.stay['check_in_date'];
    final checkOutRaw = stayInfo?.stay['check_out_date'];
    final checkIn = checkInRaw != null
        ? DateTime.tryParse(checkInRaw.toString())
        : null;
    final checkOut = checkOutRaw != null
        ? DateTime.tryParse(checkOutRaw.toString())
        : null;

    String formatDate(DateTime? dt) {
      if (dt == null) return '--';
      return '${dt.day.toString().padLeft(2, '0')} ${_monthAbbr(dt.month)}, ${dt.year}';
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Greeting row ──────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: _openHamburgerMenu,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppTheme.cardDark,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.borderDark),
                        ),
                        child: const Icon(
                          Icons.menu,
                          size: 18,
                          color: AppTheme.textHighEmphasisDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _greeting(),
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: AppTheme.textMediumEmphasisDark,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        Text(
                          userName,
                          style: GoogleFonts.inter(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textHighEmphasisDark,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Row(
                  children: [
                    _AvatarButton(
                      icon: Icons.notifications_outlined,
                      onTap: () {},
                    ),
                    const SizedBox(width: 8),
                    _AvatarButton(
                      icon: Icons.person_outline,
                      onTap: () => setState(() => _checkedInNavIndex = 3),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Hotel info card ───────────────────────────────────────
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF2C3E6B), Color(0xFF1A2B5F)],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'WELCOME TO',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              color: Colors.white60,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            hotel.displayName.toUpperCase(),
                            style: GoogleFonts.inter(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'Now',
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                color: Colors.white70,
                              ),
                            ),
                            const Icon(
                              Icons.wb_sunny_outlined,
                              color: Colors.amber,
                              size: 18,
                            ),
                            Text(
                              '20°',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 12,
                        color: Colors.white54,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _todayFormatted(),
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: Colors.white54,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Room number + room type
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Room No.',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: Colors.white60,
                            ),
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                session.roomId.isNotEmpty
                                    ? session.roomId
                                    : '---',
                                style: GoogleFonts.inter(
                                  fontSize: 36,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  height: 1.1,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.key_outlined,
                                      size: 10,
                                      color: Colors.white70,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      'Key',
                                      style: GoogleFonts.inter(
                                        fontSize: 10,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          // Room type badge
                          if (_roomType != null && _roomType!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.amber.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.amber.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Text(
                                _roomType!,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.amber,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const Spacer(),
                      // Check-in / checkout dates
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _DateChip(
                            label: 'CHECKED-IN',
                            value: formatDate(checkIn),
                          ),
                          const SizedBox(height: 6),
                          _DateChip(
                            label: 'CHECKOUT',
                            value: formatDate(checkOut),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Services section ──────────────────────────────────────
            Text(
              'Services',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppConstants.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            _buildServicesRow(),
            const SizedBox(height: 20),

            // ── Hotel Offers banner ───────────────────────────────────
            _buildHotelOffersBanner(),
            const SizedBox(height: 20),

            // ── My Service Requests ───────────────────────────────────
            _buildMyServiceRequests(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  /// Dark-themed services row for guest view
  Widget _buildServicesRowDark() {
    if (_isLoading) {
      return const SizedBox(
        height: 80,
        child: Center(
          child: CircularProgressIndicator(
            color: AppTheme.primaryDark,
            strokeWidth: 2,
          ),
        ),
      );
    }

    final List<Map<String, dynamic>> serviceItems = _services.isNotEmpty
        ? _services.map((s) {
            return {
              'icon': _serviceIcon(s),
              'label': s.displayName,
              'route': s.routeName,
              'service': s,
            };
          }).toList()
        : [
            {
              'icon': Icons.phone_in_talk_outlined,
              'label': 'Intercom',
              'route': null,
              'service': null,
            },
            {
              'icon': Icons.restaurant_outlined,
              'label': 'Dining',
              'route': '/kitchen-service-screen',
              'service': null,
            },
            {
              'icon': Icons.emergency_outlined,
              'label': 'SOS',
              'route': null,
              'service': null,
            },
            {
              'icon': Icons.receipt_long_outlined,
              'label': 'Folio',
              'route': null,
              'service': null,
            },
            {
              'icon': Icons.spa_outlined,
              'label': 'Amenities',
              'route': '/room-keeping-screen',
              'service': null,
            },
          ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: serviceItems.map((item) {
          return GestureDetector(
            onTap: () {
              final service = item['service'] as ServiceModel?;
              final route = item['route'] as String?;
              if (service != null) {
                _navigateToService(service);
              } else if (route != null) {
                _navigateToDefaultService(route);
              }
            },
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppTheme.cardDark,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.borderDark),
                    ),
                    child: Icon(
                      item['icon'] as IconData,
                      size: 24,
                      color: AppTheme.accentDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item['label'] as String,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textMediumEmphasisDark,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// Dark-themed amenities for guest view
  Widget _buildAmenitiesDark() {
    final amenities = [
      {'icon': 'wifi', 'label': 'Free WiFi'},
      {'icon': 'pool', 'label': 'Pool'},
      {'icon': 'spa', 'label': 'Spa'},
      {'icon': 'fitness_center', 'label': 'Gym'},
      {'icon': 'restaurant', 'label': 'Dining'},
      {'icon': 'local_parking', 'label': 'Parking'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Amenities',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppTheme.textHighEmphasisDark,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: amenities.map((a) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.cardDark,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.borderDark),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomIconWidget(
                    iconName: a['icon'] as String,
                    color: AppTheme.accentDark,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    a['label'] as String,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textHighEmphasisDark,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildHotelOffersBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4A90D9), Color(0xFF1A2B5F)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Exclusive Offers',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Special deals just for you',
                  style: GoogleFonts.inter(fontSize: 11, color: Colors.white70),
                ),
              ],
            ),
          ),
          const Icon(Icons.local_offer, color: Colors.amber, size: 32),
        ],
      ),
    );
  }

  Widget _buildServicesRow() {
    if (_isLoading) {
      return const SizedBox(
        height: 80,
        child: Center(
          child: CircularProgressIndicator(
            color: AppTheme.primaryDark,
            strokeWidth: 2,
          ),
        ),
      );
    }

    final List<Map<String, dynamic>> serviceItems = _services.isNotEmpty
        ? _services.map((s) {
            return {
              'icon': _serviceIcon(s),
              'label': s.displayName,
              'route': s.routeName,
              'service': s,
            };
          }).toList()
        : [
            {
              'icon': Icons.phone_in_talk_outlined,
              'label': 'Intercom',
              'route': null,
              'service': null,
            },
            {
              'icon': Icons.restaurant_outlined,
              'label': 'Dining',
              'route': '/kitchen-service-screen',
              'service': null,
            },
            {
              'icon': Icons.emergency_outlined,
              'label': 'SOS',
              'route': null,
              'service': null,
            },
            {
              'icon': Icons.receipt_long_outlined,
              'label': 'Folio',
              'route': null,
              'service': null,
            },
            {
              'icon': Icons.spa_outlined,
              'label': 'Amenities',
              'route': '/room-keeping-screen',
              'service': null,
            },
          ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: serviceItems.map((item) {
          return GestureDetector(
            onTap: () {
              final service = item['service'] as ServiceModel?;
              final route = item['route'] as String?;
              if (service != null) {
                _navigateToService(service);
              } else if (route != null) {
                _navigateToDefaultService(route);
              }
            },
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppTheme.cardDark,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.borderDark),
                    ),
                    child: Icon(
                      item['icon'] as IconData,
                      size: 24,
                      color: AppTheme.accentDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item['label'] as String,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textMediumEmphasisDark,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMyServiceRequests() {
    if (_recentOrders.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'My Service Requests',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppConstants.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        ..._recentOrders.map(
          (order) => _ServiceRequestTile(
            order: order,
            hasActiveStay: _isCheckedIn,
            onTap: () {},
          ),
        ),
      ],
    );
  }

  IconData _serviceIcon(ServiceModel s) {
    final name = s.displayName.toLowerCase();
    if (name.contains('dine') ||
        name.contains('food') ||
        name.contains('restaurant')) {
      return Icons.restaurant_outlined;
    }
    if (name.contains('spa') || name.contains('wellness')) {
      return Icons.spa_outlined;
    }
    if (name.contains('gym') || name.contains('fitness')) {
      return Icons.fitness_center_outlined;
    }
    if (name.contains('room') || name.contains('housekeep')) {
      return Icons.bed_outlined;
    }
    if (name.contains('laundry')) return Icons.local_laundry_service_outlined;
    if (name.contains('transport') || name.contains('taxi')) {
      return Icons.directions_car_outlined;
    }
    if (name.contains('concierge')) return Icons.support_agent_outlined;
    if (name.contains('bar') || name.contains('drink')) {
      return Icons.local_bar_outlined;
    }
    return Icons.room_service_outlined;
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  String _todayFormatted() {
    final now = DateTime.now();
    return '${_dayName(now.weekday)}, ${_monthName(now.month)} ${now.day}, ${now.year}';
  }

  String _dayName(int d) =>
      ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][d - 1];

  String _monthName(int m) => [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ][m - 1];

  String _monthAbbr(int m) => [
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
  ][m - 1];
}

// ─── Helper widgets ───────────────────────────────────────────────────────────

class _AvatarButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _AvatarButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          shape: BoxShape.circle,
          border: Border.all(color: AppTheme.borderDark),
        ),
        child: Icon(icon, size: 18, color: AppTheme.textMediumEmphasisDark),
      ),
    );
  }
}

class _DarkAvatarButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _DarkAvatarButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          shape: BoxShape.circle,
          border: Border.all(color: AppTheme.borderDark),
        ),
        child: Icon(icon, size: 18, color: AppTheme.textMediumEmphasisDark),
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  final String label;
  final String value;

  const _DateChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 9,
            color: Colors.white54,
            letterSpacing: 0.8,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

class _ServiceRequestTile extends StatelessWidget {
  final ServiceOrder order;
  final bool hasActiveStay;
  final VoidCallback onTap;

  const _ServiceRequestTile({
    required this.order,
    required this.hasActiveStay,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color statusColor;
    switch (order.status) {
      case 'delivered':
        statusColor = AppConstants.successColor;
        break;
      case 'in_progress':
        statusColor = AppConstants.secondaryColor;
        break;
      case 'cancelled':
        statusColor = AppConstants.errorColor;
        break;
      default:
        statusColor = AppConstants.primaryColor;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderDark),
          boxShadow: AppTheme.darkCardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.primaryDark.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.room_service_outlined,
                size: 20,
                color: AppTheme.primaryDark,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.serviceName ?? 'Service Request',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textHighEmphasisDark,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    order.shortId,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: AppTheme.textMediumEmphasisDark,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                order.displayStatus,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: statusColor,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right,
              size: 16,
              color: AppTheme.textMediumEmphasisDark,
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

class _ContactRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _ContactRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppConstants.primaryColor),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: AppConstants.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
