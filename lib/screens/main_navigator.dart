import 'package:flutter/material.dart';

import '../services/stay_session.dart';
import '../widgets/custom_bottom_bar.dart';
import '../models/hotel_model.dart';
import '../repositories/hotel_repository.dart';
import '../services/supabase_service.dart';
import '../theme/app_theme.dart';
import './home/home_screen.dart';
import './orders/orders_screen.dart';
import './profile/profile_screen.dart';
import './hotel_details/hotel_details_live_screen.dart';

class MainNavigator extends StatefulWidget {
  const MainNavigator({super.key});

  @override
  State<MainNavigator> createState() => _MainNavigatorState();
}

class _MainNavigatorState extends State<MainNavigator> {
  int _currentIndex = 0;
  HotelProperty? _checkedInHotel;
  bool _loadingHotel = false;

  @override
  void initState() {
    super.initState();
    StaySession.instance.addListener(_onSessionChanged);
    _loadCheckedInHotel();
  }

  @override
  void dispose() {
    StaySession.instance.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    if (mounted) {
      setState(() {});
      _loadCheckedInHotel();
    }
  }

  Future<void> _loadCheckedInHotel() async {
    final session = StaySession.instance;
    if (!session.hasActiveStay || session.propertyId.isEmpty) {
      if (mounted) setState(() => _checkedInHotel = null);
      return;
    }
    if (_loadingHotel) return;
    _loadingHotel = true;
    try {
      final repo = HotelRepository(SupabaseService.instance.client);
      final hotel = await repo.getHotelById(session.propertyId);
      if (mounted) setState(() => _checkedInHotel = hotel);
    } catch (_) {
      if (mounted) setState(() => _checkedInHotel = null);
    } finally {
      _loadingHotel = false;
    }
  }

  bool get _hasActiveStay => StaySession.instance.hasActiveStay;

  List<Widget> _buildScreens() {
    // Tabs: Discover, [My Hotel if checked in], My Orders, Profile
    final screens = <Widget>[
      const HomeScreen(),
      const OrdersScreen(),
      const ProfileScreen(),
    ];
    if (_hasActiveStay && _checkedInHotel != null) {
      // Insert "My Hotel" tab at index 1 (after Discover)
      screens.insert(
        1,
        HotelDetailsLiveScreen(hotel: _checkedInHotel!, isEmbedded: true),
      );
    }
    return screens;
  }

  @override
  Widget build(BuildContext context) {
    final screens = _buildScreens();
    final safeIndex = _currentIndex.clamp(0, screens.length - 1);

    return Scaffold(
      backgroundColor: context.bgColor,
      body: IndexedStack(index: safeIndex, children: screens),
      bottomNavigationBar: CustomBottomBar(
        currentIndex: safeIndex,
        hasActiveStay: _hasActiveStay,
        onTap: (index) => setState(() => _currentIndex = index),
      ),
    );
  }
}
