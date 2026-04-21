import 'package:flutter/material.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/main_navigator.dart';
import '../screens/hotel_details/hotel_details_live_screen.dart';
import '../screens/services/kitchen_screen.dart';
import '../screens/services/laundry_screen.dart';
import '../screens/services/room_keeping_screen.dart';
import '../screens/checkout/checkout_screen.dart';
import '../models/hotel_model.dart';
import '../presentation/phone_login_screen/phone_login_screen.dart';
import '../presentation/otp_verification_screen/otp_verification_screen.dart';
import '../screens/upcoming_stays/upcoming_stays_screen.dart';
import '../core/app_transitions.dart';

class AppRoutes {
  static const String initial = '/';
  static const String splash = '/';
  static const String mainNav = '/main';
  static const String hotelDetails = '/hotel-details-screen';
  static const String kitchenService = '/kitchen-service-screen';
  static const String laundryService = '/laundry-service-screen';
  static const String roomKeeping = '/room-keeping-screen';
  static const String phoneLogin = '/phone-login-screen';
  static const String otpVerification = '/otp-verification-screen';
  static const String checkout = '/checkout';
  static const String upcomingStays = '/upcoming-stays';

  /// Returns an animated [Route] for the given route name.
  /// Used as the sole route handler in [MaterialApp.onGenerateRoute].
  static Route<dynamic>? generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case initial:
        return AppPageRoute(
          page: const SplashScreen(),
          transitionType: AppTransitionType.fade,
          settings: settings,
        );

      case mainNav:
        return AppPageRoute(
          page: const MainNavigator(),
          transitionType: AppTransitionType.fade,
          settings: settings,
        );

      case hotelDetails:
        final hotel = settings.arguments as HotelProperty?;
        return AppPageRoute(
          page: hotel != null
              ? HotelDetailsLiveScreen(hotel: hotel)
              : const MainNavigator(),
          transitionType: AppTransitionType.slideUp,
          settings: settings,
        );

      case kitchenService:
        return AppPageRoute(
          page: const KitchenScreen(),
          transitionType: AppTransitionType.slideUp,
          settings: settings,
        );

      case laundryService:
        return AppPageRoute(
          page: const LaundryScreen(),
          transitionType: AppTransitionType.slideUp,
          settings: settings,
        );

      case roomKeeping:
        return AppPageRoute(
          page: const RoomKeepingScreen(),
          transitionType: AppTransitionType.slideUp,
          settings: settings,
        );

      case phoneLogin:
        return AppPageRoute(
          page: const PhoneLoginScreen(),
          transitionType: AppTransitionType.fadeScale,
          settings: settings,
        );

      case otpVerification:
        return AppPageRoute(
          page: const OtpVerificationScreen(),
          transitionType: AppTransitionType.slideRight,
          settings: settings,
        );

      case checkout:
        return AppPageRoute(
          page: const CheckoutScreen(),
          transitionType: AppTransitionType.slideUp,
          settings: settings,
        );

      case upcomingStays:
        return AppPageRoute(
          page: const UpcomingStaysScreen(),
          transitionType: AppTransitionType.slideRight,
          settings: settings,
        );

      default:
        return null;
    }
  }
}
