import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/constants/app_constants.dart';
import '../../models/hotel_model.dart';
import '../../models/precheckin_model.dart';
import '../../repositories/hotel_repository.dart';
import '../../repositories/precheckin_repository.dart';
import '../../routes/app_routes.dart';
import '../../services/supabase_service.dart';
import '../../services/stay_session.dart';
import '../../theme/app_theme.dart';
import '../../widgets/luxury_card.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/skeleton_loader.dart';
import '../upcoming_stays/widgets/precheckin_widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final HotelRepository _repo;
  late final PreCheckinRepository _preCheckinRepo;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<HotelProperty> _hotels = [];
  List<String> _cities = [];
  String? _selectedCity;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _error;
  int _page = 0;
  static const int _pageSize = 10;

  int _selectedTab = 0;
  bool _showFilterPanel = false;

  String? _upcomingPropertyId;

  /// Map of propertyId → stay_id for upcoming stays
  final Map<String, String> _upcomingStayIds = {};

  /// Map of propertyId → PreCheckinRequest (null means no request yet)
  final Map<String, PreCheckinRequest?> _preCheckinStatuses = {};

  @override
  void initState() {
    super.initState();
    _repo = HotelRepository(SupabaseService.instance.client);
    _preCheckinRepo = PreCheckinRepository(SupabaseService.instance.client);
    _loadInitial();
    _scrollController.addListener(_onScroll);
    _loadUpcomingStay();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _page = 0;
      _hotels = [];
      _hasMore = true;
    });
    await Future.wait([_loadHotels(), _loadCities()]);
  }

  Future<void> _loadUpcomingStay() async {
    try {
      String userId = StaySession.instance.userId;
      if (userId.isEmpty) {
        final resolved = await StaySession.resolveUserId();
        if (resolved == null || resolved.isEmpty) return;
        userId = resolved;
      }

      // Fetch all upcoming stays (not just 1) to support batch precheckin lookup
      final resp = await SupabaseService.instance.client
          .from('stay')
          .select('stay_id, hotel_id')
          .eq('main_user_id', userId)
          .eq('status', 'Upcoming')
          .order('check_in_date', ascending: true);

      final stays = resp as List;
      if (stays.isEmpty) return;

      final Map<String, String> stayIds = {};
      for (final s in stays) {
        final propertyId = s['hotel_id'] as String?;
        final stayId = s['stay_id'] as String?;
        if (propertyId != null && stayId != null) {
          stayIds[propertyId] = stayId;
        }
      }

      // Batch fetch precheckin statuses for all upcoming properties
      final propertyIds = stayIds.keys.toList();
      final preCheckinMap = await _preCheckinRepo.getBatchRequestsForProperties(
        userId: userId,
        propertyIds: propertyIds,
      );

      if (mounted) {
        setState(() {
          _upcomingPropertyId = stays.isNotEmpty
              ? stays.first['hotel_id'] as String?
              : null;
          _upcomingStayIds
            ..clear()
            ..addAll(stayIds);
          _preCheckinStatuses.clear();
          for (final pid in propertyIds) {
            _preCheckinStatuses[pid] = preCheckinMap[pid]; // null if no request
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _loadHotels() async {
    try {
      final hotels = await _repo.getHotels(
        page: _page,
        pageSize: _pageSize,
        searchQuery: _searchController.text,
        cityFilter: _selectedCity,
      );
      if (mounted) {
        setState(() {
          _hotels = hotels;
          _hasMore = hotels.length == _pageSize;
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

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasMore) return;
    setState(() => _isLoadingMore = true);
    try {
      final more = await _repo.getHotels(
        page: _page + 1,
        pageSize: _pageSize,
        searchQuery: _searchController.text,
        cityFilter: _selectedCity,
      );
      if (mounted) {
        setState(() {
          _page++;
          _hotels.addAll(more);
          _hasMore = more.length == _pageSize;
          _isLoadingMore = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _loadCities() async {
    final cities = await _repo.getCities();
    if (mounted) setState(() => _cities = cities);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  void _onSearch(String _) => _loadInitial();

  void _onCityFilter(String? city) {
    setState(() => _selectedCity = city);
    _loadInitial();
  }

  void _onTabSelected(int index) {
    setState(() {
      _selectedTab = index;
      if (index == 0) {
        _selectedCity = null;
        _showFilterPanel = false;
        _loadInitial();
      } else if (index == 1) {
        _showFilterPanel = !_showFilterPanel;
      } else if (index == 2) {
        _showFilterPanel = false;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Map view coming soon',
              style: GoogleFonts.dmSans(color: Colors.white),
            ),
            backgroundColor: AppConstants.primaryColor,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    });
  }

  List<HotelProperty> get _sortedHotels {
    if (_upcomingPropertyId == null) return _hotels;
    final idx = _hotels.indexWhere((h) => h.propertyId == _upcomingPropertyId);
    if (idx < 0) return _hotels;
    final sorted = List<HotelProperty>.from(_hotels);
    final upcoming = sorted.removeAt(idx);
    sorted.insert(0, upcoming);
    return sorted;
  }

  void _onPreCheckinStatusChanged(String propertyId, PreCheckinRequest? req) {
    if (mounted) {
      setState(() {
        _preCheckinStatuses[propertyId] = req;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            _buildSearchBar(),
            _buildTabBar(),
            if (_showFilterPanel && _cities.isNotEmpty) _buildCityFilter(),
            Expanded(child: _buildContent()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => openAppDrawer(
              context,
              isCheckedIn: StaySession.instance.hasActiveStay,
            ),
            child: Container(
              width: 40,
              height: 40,
              margin: const EdgeInsets.only(right: 14, top: 4),
              decoration: BoxDecoration(
                color: AppTheme.cardDark,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.borderDark),
              ),
              child: const Icon(Icons.menu, size: 18, color: Colors.white),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Discover',
                  style: GoogleFonts.dmSans(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Explore luxury hotels near you',
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color: AppTheme.textMediumEmphasisDark,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          // Netflix-style red dot indicator
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(top: 8),
            decoration: const BoxDecoration(
              color: AppTheme.primaryDark,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearch,
        style: GoogleFonts.dmSans(fontSize: 14, color: Colors.white),
        decoration: InputDecoration(
          hintText: 'Search hotels...',
          hintStyle: GoogleFonts.dmSans(
            fontSize: 14,
            color: AppTheme.textMediumEmphasisDark,
          ),
          prefixIcon: const Icon(
            Icons.search,
            color: AppTheme.textMediumEmphasisDark,
            size: 20,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? GestureDetector(
                  onTap: () {
                    _searchController.clear();
                    _loadInitial();
                  },
                  child: const Icon(
                    Icons.close,
                    color: AppTheme.textMediumEmphasisDark,
                    size: 18,
                  ),
                )
              : null,
          filled: true,
          fillColor: AppTheme.cardDark,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppTheme.borderDark),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppTheme.borderDark),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(
              color: AppTheme.primaryDark,
              width: 1.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    final tabs = [
      {'icon': Icons.grid_view_rounded, 'label': 'All'},
      {'icon': Icons.tune_rounded, 'label': 'Filter'},
      {'icon': Icons.map_outlined, 'label': 'Map'},
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final isSelected = _selectedTab == i;
          return GestureDetector(
            onTap: () => _onTabSelected(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.primaryDark : AppTheme.cardDark,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? AppTheme.primaryDark
                      : AppTheme.borderDark,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppTheme.primaryDark.withValues(alpha: 0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    tabs[i]['icon'] as IconData,
                    size: 15,
                    color: isSelected
                        ? Colors.white
                        : AppTheme.textMediumEmphasisDark,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    tabs[i]['label'] as String,
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? Colors.white
                          : AppTheme.textMediumEmphasisDark,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildCityFilter() {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          _CityChip(
            label: 'All Cities',
            isSelected: _selectedCity == null,
            onTap: () => _onCityFilter(null),
          ),
          ..._cities.map(
            (city) => _CityChip(
              label: city,
              isSelected: _selectedCity == city,
              onTap: () => _onCityFilter(city),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          children: [
            const SizedBox(height: 16),
            const ZappyLoadingScreen(message: 'Discovering hotels...'),
            const SizedBox(height: 32),
            const HotelListSkeleton(count: 3),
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
              const Icon(
                Icons.wifi_off,
                size: 48,
                color: AppTheme.textMediumEmphasisDark,
              ),
              const SizedBox(height: 16),
              Text(
                'Unable to load hotels',
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Please check your connection',
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  color: AppTheme.textMediumEmphasisDark,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _loadInitial,
                child: Text(
                  'Retry',
                  style: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_hotels.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.hotel,
              size: 56,
              color: AppTheme.textMediumEmphasisDark,
            ),
            const SizedBox(height: 16),
            Text(
              'No hotels found',
              style: GoogleFonts.dmSans(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try adjusting your search or filters',
              style: GoogleFonts.dmSans(
                fontSize: 13,
                color: AppTheme.textMediumEmphasisDark,
              ),
            ),
          ],
        ),
      );
    }

    final sorted = _sortedHotels;
    return RefreshIndicator(
      onRefresh: _loadInitial,
      color: AppTheme.primaryDark,
      backgroundColor: AppTheme.cardDark,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        itemCount: sorted.length + (_isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == sorted.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: CircularProgressIndicator(
                  color: AppTheme.primaryDark,
                  strokeWidth: 2,
                ),
              ),
            );
          }
          final hotel = sorted[index];
          final isUpcoming = _upcomingStayIds.containsKey(hotel.propertyId);
          final stayId = _upcomingStayIds[hotel.propertyId];
          // null key means no upcoming stay; key present but value null means upcoming but no request
          final preCheckinRequest = isUpcoming
              ? _preCheckinStatuses[hotel.propertyId]
              : null;
          return _HotelCard(
            hotel: hotel,
            isUpcoming: isUpcoming,
            stayId: stayId,
            preCheckinRequest: preCheckinRequest,
            onPreCheckinStatusChanged: (req) =>
                _onPreCheckinStatusChanged(hotel.propertyId, req),
            onTap: () => Navigator.of(
              context,
            ).pushNamed(AppRoutes.hotelDetails, arguments: hotel),
          );
        },
      ),
    );
  }
}

class _CityChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _CityChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryDark : AppTheme.cardDark,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppTheme.primaryDark : AppTheme.borderDark,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.primaryDark.withValues(alpha: 0.3),
                    blurRadius: 8,
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: GoogleFonts.dmSans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : AppTheme.textMediumEmphasisDark,
          ),
        ),
      ),
    );
  }
}

class _HotelCard extends StatefulWidget {
  final HotelProperty hotel;
  final VoidCallback onTap;
  final bool isUpcoming;
  final String? stayId;
  final PreCheckinRequest? preCheckinRequest;
  final ValueChanged<PreCheckinRequest?> onPreCheckinStatusChanged;

  const _HotelCard({
    required this.hotel,
    required this.onTap,
    required this.onPreCheckinStatusChanged,
    this.isUpcoming = false,
    this.stayId,
    this.preCheckinRequest,
  });

  @override
  State<_HotelCard> createState() => _HotelCardState();
}

class _HotelCardState extends State<_HotelCard> {
  bool _isSubmitting = false;

  Future<void> _onPreCheckinTap() async {
    if (widget.stayId == null) return;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _PreCheckinModalWrapper(hotelName: widget.hotel.displayName),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isSubmitting = true);
    try {
      String userId = StaySession.instance.userId;
      if (userId.isEmpty) {
        final resolved = await StaySession.resolveUserId();
        if (resolved == null || resolved.isEmpty) {
          setState(() => _isSubmitting = false);
          return;
        }
        userId = resolved;
      }

      final repo = PreCheckinRepository(SupabaseService.instance.client);
      final newRequest = await repo.createRequest(
        userId: userId,
        propertyId: widget.hotel.propertyId,
        stayId: widget.stayId!,
      );

      widget.onPreCheckinStatusChanged(newRequest);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Pre-Checkin request sent! Waiting for hotel approval.',
              style: GoogleFonts.dmSans(color: Colors.white, fontSize: 13),
            ),
            backgroundColor: AppTheme.cardDark,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: const BorderSide(color: AppTheme.borderDark),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.toString().replaceFirst('Exception: ', ''),
              style: GoogleFonts.dmSans(color: Colors.white, fontSize: 13),
            ),
            backgroundColor: AppTheme.primaryDark,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final req = widget.preCheckinRequest;
    final isCheckedIn = req?.isCheckedIn ?? false;

    // Determine which pre-checkin badge to show
    // CASE 5: checked_in → no badge
    // CASE 1: no upcoming → no badge
    final showPreCheckinBadge = widget.isUpcoming && !isCheckedIn;

    return LuxuryCard(
      margin: const EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.zero,
      onTap: widget.onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: Stack(
              children: [
                widget.hotel.logoUrl != null && widget.hotel.logoUrl!.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: widget.hotel.logoUrl!,
                        height: 200,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => _buildPlaceholder(),
                        errorWidget: (_, __, ___) => _buildPlaceholder(),
                      )
                    : _buildPlaceholder(),
                // Cinematic gradient overlay at bottom
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 80,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.7),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                // Discount strip — top left
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.local_offer_outlined,
                          size: 10,
                          color: AppTheme.secondaryDark,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '10% OFF on Checkout - USE CODE ZAP10',
                          style: GoogleFonts.dmSans(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.secondaryDark,
                            letterSpacing: 0.2,
                          ),
                        ),
                        const SizedBox(width: 5),
                        GestureDetector(
                          onTap: () {
                            final ctx = context;
                            Clipboard.setData(
                              const ClipboardData(text: 'ZAP10'),
                            );
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Code ZAP10 copied!',
                                  style: GoogleFonts.dmSans(
                                    color: Colors.white,
                                    fontSize: 13,
                                  ),
                                ),
                                backgroundColor: AppTheme.cardDark,
                                behavior: SnackBarBehavior.floating,
                                duration: const Duration(seconds: 2),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  side: const BorderSide(
                                    color: AppTheme.borderDark,
                                  ),
                                ),
                              ),
                            );
                          },
                          child: const Icon(
                            Icons.copy_rounded,
                            size: 10,
                            color: AppTheme.secondaryDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Top-right badges column: UPCOMING + Pre-Checkin
                Positioned(
                  top: 10,
                  right: 10,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // UPCOMING badge
                      if (widget.isUpcoming)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF16A34A),
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(
                                  0xFF16A34A,
                                ).withValues(alpha: 0.4),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            'UPCOMING',
                            style: GoogleFonts.dmSans(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      // Pre-Checkin badge (only when upcoming and not checked_in)
                      if (showPreCheckinBadge) ...[
                        const SizedBox(height: 6),
                        _buildPreCheckinBadge(req),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.hotel.displayName,
                        style: GoogleFonts.dmSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.secondaryDark.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppTheme.secondaryDark.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star,
                            size: 12,
                            color: AppTheme.secondaryDark,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '4.8',
                            style: GoogleFonts.dmSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.secondaryDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: AppTheme.textMediumEmphasisDark,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        widget.hotel.displayAddress.isNotEmpty
                            ? widget.hotel.displayAddress
                            : widget.hotel.displayCity,
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          color: AppTheme.textMediumEmphasisDark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                if (widget.hotel.propertyType != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryDark.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: AppTheme.primaryDark.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Text(
                      widget.hotel.propertyType!,
                      style: GoogleFonts.dmSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryDark,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Builds the pre-checkin badge based on current request status.
  Widget _buildPreCheckinBadge(PreCheckinRequest? req) {
    // CASE 2: No request yet → clickable "Pre-Checkin Available"
    if (req == null) {
      return GestureDetector(
        onTap: _isSubmitting ? null : _onPreCheckinTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFE50914), Color(0xFFB81D24)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryDark.withValues(alpha: 0.5),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 60,
                  height: 14,
                  child: Center(
                    child: SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.5,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.hotel_class_rounded,
                      size: 10,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Pre-Checkin Available',
                      style: GoogleFonts.dmSans(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
        ),
      );
    }

    // CASE 3: status = requested → disabled "Pre-Checkin Requested"
    if (req.isRequested) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppTheme.accentDark.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.accentDark.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 8,
              height: 8,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.accentDark),
              ),
            ),
            const SizedBox(width: 5),
            Text(
              'Pre-Checkin Requested',
              style: GoogleFonts.dmSans(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: AppTheme.accentDark,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      );
    }

    // CASE 4: status = accepted → highlighted "Pre-Checkin Approved"
    if (req.isAccepted) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFF16A34A).withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: const Color(0xFF4ADE80).withValues(alpha: 0.6),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF16A34A).withValues(alpha: 0.3),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle_rounded,
              size: 10,
              color: Color(0xFF4ADE80),
            ),
            const SizedBox(width: 4),
            Text(
              'Pre-Checkin Approved',
              style: GoogleFonts.dmSans(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF4ADE80),
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      );
    }

    // CASE 5: checked_in → no badge (handled by showPreCheckinBadge guard above)
    return const SizedBox.shrink();
  }

  Widget _buildPlaceholder() {
    return Container(
      height: 200,
      width: double.infinity,
      color: AppTheme.cardDark,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.hotel, size: 40, color: AppTheme.textDisabledDark),
          const SizedBox(height: 8),
          Text(
            'Hotel Image',
            style: GoogleFonts.dmSans(
              fontSize: 12,
              color: AppTheme.textDisabledDark,
            ),
          ),
        ],
      ),
    );
  }
}

/// Stateful wrapper for the confirmation modal to handle loading state internally.
class _PreCheckinModalWrapper extends StatefulWidget {
  final String hotelName;

  const _PreCheckinModalWrapper({required this.hotelName});

  @override
  State<_PreCheckinModalWrapper> createState() =>
      _PreCheckinModalWrapperState();
}

class _PreCheckinModalWrapperState extends State<_PreCheckinModalWrapper> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return PreCheckinConfirmationModal(
      hotelName: widget.hotelName,
      isLoading: _isLoading,
      onConfirm: () {
        setState(() => _isLoading = true);
        Navigator.of(context).pop(true);
      },
      onCancel: () => Navigator.of(context).pop(false),
    );
  }
}
