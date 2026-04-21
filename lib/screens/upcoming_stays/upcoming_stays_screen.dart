import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/precheckin_model.dart';
import '../../repositories/precheckin_repository.dart';
import '../../services/stay_session.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/skeleton_loader.dart';
import './widgets/precheckin_widgets.dart';
import 'widgets/precheckin_widgets.dart';

class UpcomingStaysScreen extends StatefulWidget {
  const UpcomingStaysScreen({super.key});

  @override
  State<UpcomingStaysScreen> createState() => _UpcomingStaysScreenState();
}

class _UpcomingStaysScreenState extends State<UpcomingStaysScreen> {
  List<Map<String, dynamic>> _stays = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadUpcomingStays();
  }

  Future<void> _loadUpcomingStays() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      // Use main_user_id — the correct column name in the stay table
      String userId = StaySession.instance.userId;
      if (userId.isEmpty) {
        final resolved = await StaySession.resolveUserId();
        if (resolved == null || resolved.isEmpty) {
          setState(() {
            _stays = [];
            _isLoading = false;
          });
          return;
        }
        userId = resolved;
      }

      final response = await SupabaseService.instance.client
          .from('stay')
          .select('*, hotel_property:hotel_id(name, city, address_ln1)')
          .eq('main_user_id', userId)
          .eq('status', 'Upcoming')
          .order('check_in_date', ascending: true);

      if (mounted) {
        setState(() {
          _stays = List<Map<String, dynamic>>.from(response as List);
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

  String _formatDate(String? raw) {
    if (raw == null) return '--';
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    const months = [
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
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]}, ${dt.year}';
  }

  int _nightCount(String? checkIn, String? checkOut) {
    if (checkIn == null || checkOut == null) return 0;
    final ci = DateTime.tryParse(checkIn);
    final co = DateTime.tryParse(checkOut);
    if (ci == null || co == null) return 0;
    return co.difference(ci).inDays;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundDark,
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(context),
          SliverToBoxAdapter(child: _buildBody(context)),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 120,
      pinned: true,
      backgroundColor: AppTheme.backgroundDark,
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
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        title: Text(
          'Upcoming Stays',
          style: GoogleFonts.dmSans(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: -0.3,
          ),
        ),
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppTheme.surfaceDark, AppTheme.backgroundDark],
            ),
          ),
          child: Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 40, 20, 0),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primaryDark.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppTheme.primaryDark.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.hotel_outlined,
                      size: 12,
                      color: AppTheme.primaryDark,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${_stays.length} ${_stays.length == 1 ? 'Stay' : 'Stays'}',
                      style: GoogleFonts.dmSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return Column(
        children: [
          const SizedBox(height: 24),
          const ZappyLoadingScreen(message: 'Fetching your stays...'),
          const SizedBox(height: 32),
          const StayCardSkeleton(),
          const StayCardSkeleton(),
        ],
      );
    }

    if (_error != null) {
      return SizedBox(
        height: MediaQuery.of(context).size.height * 0.6,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE50914).withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.wifi_off,
                    size: 32,
                    color: Color(0xFFE50914),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Unable to load stays',
                  style: GoogleFonts.dmSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Check your connection and try again',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    color: Colors.white54,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: _loadUpcomingStays,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE50914),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'Retry',
                    style: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_stays.isEmpty) {
      return SizedBox(
        height: MediaQuery.of(context).size.height * 0.6,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFFE50914).withValues(alpha: 0.2),
                      const Color(0xFFE50914).withValues(alpha: 0.0),
                    ],
                  ),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.hotel_outlined,
                  size: 40,
                  color: Color(0xFFE50914),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'No upcoming stays',
                style: GoogleFonts.dmSans(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Your upcoming reservations will\nappear here',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  color: Colors.white54,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadUpcomingStays,
      color: const Color(0xFFE50914),
      backgroundColor: const Color(0xFF141B2D),
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        itemCount: _stays.length,
        itemBuilder: (context, index) => _StayCard(
          stay: _stays[index],
          formatDate: _formatDate,
          nightCount: _nightCount,
          index: index,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Stay Card — now with Pre-Checkin + Early Checkin buttons
// ─────────────────────────────────────────────────────────────────────────────

class _StayCard extends StatefulWidget {
  final Map<String, dynamic> stay;
  final String Function(String?) formatDate;
  final int Function(String?, String?) nightCount;
  final int index;

  const _StayCard({
    required this.stay,
    required this.formatDate,
    required this.nightCount,
    required this.index,
  });

  @override
  State<_StayCard> createState() => _StayCardState();
}

class _StayCardState extends State<_StayCard> {
  PreCheckinRequest? _preCheckinRequest;
  bool _isLoadingPreCheckin = true;
  bool _isSubmitting = false;

  late final PreCheckinRepository _repo;

  @override
  void initState() {
    super.initState();
    _repo = PreCheckinRepository(SupabaseService.instance.client);
    _loadPreCheckinStatus();
  }

  Future<void> _loadPreCheckinStatus() async {
    final stayId = widget.stay['stay_id'] as String? ?? '';
    if (stayId.isEmpty) {
      setState(() => _isLoadingPreCheckin = false);
      return;
    }
    try {
      final request = await _repo.getRequestForStay(stayId: stayId);
      if (mounted) {
        setState(() {
          _preCheckinRequest = request;
          _isLoadingPreCheckin = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingPreCheckin = false);
    }
  }

  Future<void> _onPreCheckinTap() async {
    final hotel = widget.stay['hotel_property'] as Map<String, dynamic>?;
    final hotelName = hotel?['name'] as String? ?? 'the hotel';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModalState) => PreCheckinConfirmationModal(
          hotelName: hotelName,
          isLoading: _isSubmitting,
          onCancel: () => Navigator.pop(ctx),
          onConfirm: () async {
            setModalState(() => _isSubmitting = true);
            await _submitPreCheckin(ctx);
          },
        ),
      ),
    );
  }

  Future<void> _submitPreCheckin(BuildContext modalCtx) async {
    final stayId = widget.stay['stay_id'] as String? ?? '';
    final propertyId = widget.stay['hotel_id'] as String? ?? '';
    final userId = StaySession.instance.userId;

    if (stayId.isEmpty || propertyId.isEmpty || userId.isEmpty) {
      if (mounted) Navigator.pop(modalCtx);
      Fluttertoast.showToast(
        msg: 'Unable to submit request. Please try again.',
        backgroundColor: AppTheme.primaryDark,
        textColor: Colors.white,
      );
      setState(() => _isSubmitting = false);
      return;
    }

    try {
      final request = await _repo.createRequest(
        userId: userId,
        propertyId: propertyId,
        stayId: stayId,
      );
      if (mounted) {
        Navigator.pop(modalCtx);
        setState(() {
          _preCheckinRequest = request;
          _isSubmitting = false;
        });
        Fluttertoast.showToast(
          msg: '✅ Pre-Checkin request sent!',
          backgroundColor: const Color(0xFF16A34A),
          textColor: Colors.white,
          toastLength: Toast.LENGTH_LONG,
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(modalCtx);
        setState(() => _isSubmitting = false);
        final msg = e.toString().contains('already exists')
            ? 'A pre-checkin request already exists for this stay.'
            : 'Failed to submit request. Please try again.';
        Fluttertoast.showToast(
          msg: msg,
          backgroundColor: AppTheme.primaryDark,
          textColor: Colors.white,
          toastLength: Toast.LENGTH_LONG,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hotel = widget.stay['hotel_property'] as Map<String, dynamic>?;
    final hotelName = hotel?['name'] as String? ?? 'Hotel';
    final city = hotel?['city'] as String? ?? '';
    final checkIn = widget.stay['check_in_date'] as String?;
    final checkOut = widget.stay['check_out_date'] as String?;
    final nights = widget.nightCount(checkIn, checkOut);
    final stayId = widget.stay['stay_id'] as String? ?? '';
    final shortId = stayId.length > 8
        ? 'STY-${stayId.substring(0, 8).toUpperCase()}'
        : 'STY-$stayId';

    final List<List<Color>> gradients = [
      [const Color(0xFF1A0A2E), const Color(0xFF16213E)],
      [const Color(0xFF0D1B2A), const Color(0xFF1B2838)],
      [const Color(0xFF1A0A0A), const Color(0xFF2D1515)],
    ];
    final grad = gradients[widget.index % gradients.length];

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: grad,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header with hotel name
          Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE50914), Color(0xFFB81D24)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFE50914).withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.hotel, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hotelName,
                        style: GoogleFonts.dmSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (city.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 12,
                              color: Colors.white38,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              city,
                              style: GoogleFonts.dmSans(
                                fontSize: 12,
                                color: Colors.white38,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF16A34A).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(0xFF16A34A).withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    'UPCOMING',
                    style: GoogleFonts.dmSans(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF4ADE80),
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Date details
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _DateBlock(
                        label: 'CHECK-IN',
                        value: widget.formatDate(checkIn),
                        icon: Icons.flight_land_rounded,
                        accentColor: const Color(0xFF4ADE80),
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 50,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                    Expanded(
                      child: _DateBlock(
                        label: 'CHECK-OUT',
                        value: widget.formatDate(checkOut),
                        icon: Icons.flight_takeoff_rounded,
                        accentColor: const Color(0xFFE50914),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.tag, size: 13, color: Colors.white30),
                        const SizedBox(width: 5),
                        Text(
                          shortId,
                          style: GoogleFonts.dmSans(
                            fontSize: 12,
                            color: Colors.white30,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.1),
                        ),
                      ),
                      child: Text(
                        '$nights ${nights == 1 ? 'night' : 'nights'}',
                        style: GoogleFonts.dmSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  ],
                ),
                // ── Pre-Checkin Section ──────────────────────────────────────
                const SizedBox(height: 16),
                Container(
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
                const SizedBox(height: 16),
                _buildPreCheckinSection(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreCheckinSection() {
    // Loading state
    if (_isLoadingPreCheckin) {
      return Container(
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white24),
            ),
          ),
        ),
      );
    }

    // Already has a pre-checkin request — show status card
    if (_preCheckinRequest != null) {
      return PreCheckinStatusCard(
        request: _preCheckinRequest!,
        onOrderNow: _preCheckinRequest!.isAccepted
            ? () {
                Fluttertoast.showToast(
                  msg: 'Order placement coming soon!',
                  backgroundColor: AppTheme.cardDark,
                  textColor: Colors.white,
                );
              }
            : null,
      );
    }

    // No request yet — show Pre-Checkin + Early Checkin buttons
    return Column(
      children: [
        // Pre-Checkin button (primary CTA)
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _onPreCheckinTap,
            icon: const Icon(Icons.hotel_class_rounded, size: 16),
            label: Text(
              'Pre-Checkin',
              style: GoogleFonts.dmSans(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryDark,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Early Checkin button (secondary, coming soon)
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              Fluttertoast.showToast(
                msg: 'Early Checkin — Coming Soon!',
                backgroundColor: AppTheme.cardDark,
                textColor: Colors.white70,
              );
            },
            icon: Icon(
              Icons.access_time_rounded,
              size: 16,
              color: Colors.white38,
            ),
            label: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Early Checkin',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white38,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Text(
                    'SOON',
                    style: GoogleFonts.dmSans(
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      color: Colors.white30,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 13),
              side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Reusable date block widget
// ─────────────────────────────────────────────────────────────────────────────

class _DateBlock extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color accentColor;

  const _DateBlock({
    required this.label,
    required this.value,
    required this.icon,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 12, color: accentColor),
              const SizedBox(width: 5),
              Text(
                label,
                style: GoogleFonts.dmSans(
                  fontSize: 10,
                  color: Colors.white38,
                  letterSpacing: 1.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.dmSans(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
    );
  }
}
