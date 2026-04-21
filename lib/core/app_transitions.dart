import 'package:flutter/material.dart';

/// Custom page transitions for ZappyStay app.
/// - Hotel Details: slide up + fade
/// - Invoices: slide from right + fade
/// - Orders: slide from right + fade
/// - Profile: fade + scale
/// - Services (Kitchen, Laundry, Room Keeping): slide up + fade
/// - Default: slide from right

enum AppTransitionType { slideRight, slideUp, fadeScale, fade }

class AppPageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;
  final AppTransitionType transitionType;

  AppPageRoute({
    required this.page,
    this.transitionType = AppTransitionType.slideRight,
    super.settings,
  }) : super(
         pageBuilder: (context, animation, secondaryAnimation) => page,
         transitionDuration: const Duration(milliseconds: 350),
         reverseTransitionDuration: const Duration(milliseconds: 300),
         transitionsBuilder: (context, animation, secondaryAnimation, child) {
           return _buildTransition(
             transitionType,
             animation,
             secondaryAnimation,
             child,
           );
         },
       );

  static Widget _buildTransition(
    AppTransitionType type,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    switch (type) {
      case AppTransitionType.slideUp:
        return SlideTransition(
          position:
              Tween<Offset>(
                begin: const Offset(0.0, 0.08),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
              ),
          child: FadeTransition(
            opacity: Tween<double>(begin: 0.0, end: 1.0).animate(
              CurvedAnimation(
                parent: animation,
                curve: const Interval(0.0, 0.7, curve: Curves.easeOut),
              ),
            ),
            child: child,
          ),
        );

      case AppTransitionType.fadeScale:
        return FadeTransition(
          opacity: Tween<double>(
            begin: 0.0,
            end: 1.0,
          ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.95, end: 1.0).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        );

      case AppTransitionType.fade:
        return FadeTransition(
          opacity: Tween<double>(begin: 0.0, end: 1.0).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeInOut),
          ),
          child: child,
        );

      case AppTransitionType.slideRight:
      default:
        return SlideTransition(
          position:
              Tween<Offset>(
                begin: const Offset(0.08, 0.0),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
              ),
          child: FadeTransition(
            opacity: Tween<double>(begin: 0.0, end: 1.0).animate(
              CurvedAnimation(
                parent: animation,
                curve: const Interval(0.0, 0.7, curve: Curves.easeOut),
              ),
            ),
            child: child,
          ),
        );
    }
  }
}
