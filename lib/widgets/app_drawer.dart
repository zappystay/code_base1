import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/constants/app_constants.dart';
import '../services/auth_service.dart';
import '../services/stay_session.dart';
import '../screens/orders/orders_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/invoices/invoices_screen.dart';
import '../screens/upcoming_stays/upcoming_stays_screen.dart';
import '../routes/app_routes.dart';
import '../theme/app_theme.dart';

/// Opens the full-screen-height left drawer.
void openAppDrawer(BuildContext context, {bool isCheckedIn = false}) {
  Navigator.of(context).push(
    _DrawerRoute(builder: (_) => _AppDrawerContent(isCheckedIn: isCheckedIn)),
  );
}

// Custom page route that slides in from the left and covers full screen height
class _DrawerRoute extends PageRoute<void> {
  final WidgetBuilder builder;

  _DrawerRoute({required this.builder});

  @override
  Color? get barrierColor => Colors.black.withValues(alpha: 0.7);

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => 'Dismiss';

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 280);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return builder(context);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final slide = Tween<Offset>(
      begin: const Offset(-1.0, 0.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));

    return Stack(
      children: [
        // Scrim
        FadeTransition(
          opacity: animation,
          child: GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(color: Colors.black.withValues(alpha: 0.7)),
          ),
        ),
        // Drawer panel
        SlideTransition(position: slide, child: child),
      ],
    );
  }
}

class _AppDrawerContent extends StatelessWidget {
  final bool isCheckedIn;

  const _AppDrawerContent({required this.isCheckedIn});

  Future<void> _handleLogout(BuildContext context) async {
    Navigator.of(context).pop(); // close drawer
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusXL),
          side: const BorderSide(color: AppTheme.borderDark),
        ),
        title: Text(
          'Logout',
          style: GoogleFonts.dmSans(
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        content: Text(
          'Are you sure you want to logout?',
          style: GoogleFonts.dmSans(color: AppTheme.textMediumEmphasisDark),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.dmSans(
                color: AppTheme.textMediumEmphasisDark,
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
              'Logout',
              style: GoogleFonts.dmSans(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await AuthService.instance.signOut();
      StaySession.instance.clear();
      if (context.mounted) {
        Navigator.of(
          context,
          rootNavigator: true,
        ).pushNamedAndRemoveUntil(AppRoutes.phoneLogin, (route) => false);
      }
    }
  }

  Future<void> _handleCheckout(BuildContext context) async {
    Navigator.of(context).pop(); // close drawer
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusXL),
          side: const BorderSide(color: AppTheme.borderDark),
        ),
        title: Text(
          'Confirm Checkout',
          style: GoogleFonts.dmSans(
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        content: Text(
          StaySession.instance.isMainUser
              ? 'This will check out all guests and free all rooms under your stay.'
              : 'This will check you out and free your room.',
          style: GoogleFonts.dmSans(color: AppTheme.textMediumEmphasisDark),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.dmSans(
                color: AppTheme.textMediumEmphasisDark,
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
              style: GoogleFonts.dmSans(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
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

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Checked out successfully. Thank you for staying!',
                style: GoogleFonts.dmSans(color: Colors.white),
              ),
              backgroundColor: AppTheme.cardDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AppTheme.borderDark),
              ),
            ),
          );
          Navigator.of(
            context,
            rootNavigator: true,
          ).pushNamedAndRemoveUntil('/main', (route) => false);
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Checkout failed: ${e.toString()}',
                style: GoogleFonts.dmSans(color: Colors.white),
              ),
              backgroundColor: AppConstants.errorColor,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final drawerWidth = screenWidth * 0.78;

    return Align(
      alignment: Alignment.centerLeft,
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: drawerWidth,
          height: double.infinity,
          decoration: const BoxDecoration(
            color: AppTheme.surfaceDark,
            border: Border(
              right: BorderSide(color: AppTheme.borderDark, width: 1),
            ),
          ),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with cinematic gradient
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF1A0A0D), Color(0xFF141414)],
                    ),
                    border: Border(
                      bottom: BorderSide(color: AppTheme.borderDark),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppTheme.primaryDark.withValues(
                                alpha: 0.15,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppTheme.primaryDark.withValues(
                                  alpha: 0.3,
                                ),
                              ),
                            ),
                            child: const Icon(
                              Icons.menu,
                              color: AppTheme.primaryDark,
                              size: 22,
                            ),
                          ),
                          GestureDetector(
                            onTap: () => Navigator.of(context).pop(),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppTheme.borderDark),
                              ),
                              child: const Icon(
                                Icons.close,
                                color: Colors.white54,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Menu',
                        style: GoogleFonts.dmSans(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Quick access to your account',
                        style: GoogleFonts.dmSans(
                          fontSize: 13,
                          color: AppTheme.textMediumEmphasisDark,
                        ),
                      ),
                    ],
                  ),
                ),

                // Menu items
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Column(
                      children: [
                        _DrawerItem(
                          icon: Icons.history_outlined,
                          label: 'Previous Orders',
                          subtitle: 'View your past service requests',
                          onTap: () {
                            Navigator.of(context).pop();
                            Navigator.of(context, rootNavigator: true).push(
                              MaterialPageRoute(
                                builder: (_) => const OrdersScreen(),
                              ),
                            );
                          },
                        ),
                        _DrawerItem(
                          icon: Icons.person_outline,
                          label: 'Profile',
                          subtitle: 'Manage your account details',
                          onTap: () {
                            Navigator.of(context).pop();
                            Navigator.of(context, rootNavigator: true).push(
                              MaterialPageRoute(
                                builder: (_) => const ProfileScreen(),
                              ),
                            );
                          },
                        ),
                        _DrawerItem(
                          icon: Icons.receipt_long_outlined,
                          label: 'Invoices',
                          subtitle: 'Download your billing history',
                          onTap: () {
                            Navigator.of(context).pop();
                            Navigator.of(context, rootNavigator: true).push(
                              MaterialPageRoute(
                                builder: (_) => const InvoicesScreen(),
                              ),
                            );
                          },
                        ),
                        _DrawerItem(
                          icon: Icons.hotel_outlined,
                          label: 'Upcoming Stays',
                          subtitle: 'View your upcoming reservations',
                          onTap: () {
                            Navigator.of(context).pop();
                            Navigator.of(context, rootNavigator: true).push(
                              MaterialPageRoute(
                                builder: (_) => const UpcomingStaysScreen(),
                              ),
                            );
                          },
                        ),
                        if (isCheckedIn) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 4,
                            ),
                            child: Container(
                              height: 1,
                              color: AppTheme.borderDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          _DrawerItem(
                            icon: Icons.logout_rounded,
                            label: 'Checkout',
                            subtitle: 'Check out from your current stay',
                            iconColor: AppConstants.errorColor,
                            labelColor: AppConstants.errorColor,
                            onTap: () => _handleCheckout(context),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                // Logout button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(height: 1, color: AppTheme.borderDark),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: GestureDetector(
                    onTap: () => _handleLogout(context),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: AppConstants.errorColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppConstants.errorColor.withValues(
                            alpha: 0.25,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.logout_rounded,
                            size: 18,
                            color: AppConstants.errorColor,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Logout',
                            style: GoogleFonts.dmSans(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppConstants.errorColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? labelColor;

  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
    this.iconColor,
    this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveIconColor = iconColor ?? AppTheme.primaryDark;
    final effectiveLabelColor = labelColor ?? Colors.white;

    return InkWell(
      onTap: onTap,
      splashColor: AppTheme.primaryDark.withValues(alpha: 0.06),
      highlightColor: AppTheme.primaryDark.withValues(alpha: 0.03),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: effectiveIconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: effectiveIconColor.withValues(alpha: 0.2),
                ),
              ),
              child: Icon(icon, size: 20, color: effectiveIconColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.dmSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: effectiveLabelColor,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      color: AppTheme.textMediumEmphasisDark,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: 18,
              color: AppTheme.textDisabledDark,
            ),
          ],
        ),
      ),
    );
  }
}
