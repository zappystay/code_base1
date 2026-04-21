import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants/app_constants.dart';
import '../../main.dart';
import '../../models/invoice_model.dart';
import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../services/stay_session.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/skeleton_loader.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  UserModel? _user;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _loadUser() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      if (StaySession.instance.user != null) {
        if (mounted) {
          setState(() {
            _user = StaySession.instance.user;
            _isLoading = false;
          });
        }
        return;
      }

      final authUser = AuthService.instance.currentUser;
      if (authUser == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final phone = authUser.phone?.isNotEmpty == true
          ? authUser.phone!
          : (authUser.userMetadata?['phone'] as String? ?? '');

      UserModel? found;
      if (phone.isNotEmpty) {
        final normalised = phone.startsWith('+') ? phone : '+$phone';
        final response = await SupabaseService.instance.client
            .from('users')
            .select()
            .eq('mobile_no', normalised)
            .maybeSingle();
        if (response != null) found = UserModel.fromJson(response);
      }

      if (mounted) {
        setState(() {
          _user = found;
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

  Future<void> _openEditProfile() async {
    if (_user == null) return;
    final updated = await showModalBottomSheet<UserModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditProfileSheet(user: _user!),
    );
    if (updated != null && mounted) {
      setState(() => _user = updated);
      StaySession.instance.updateUser(updated);
    }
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
              Icons.arrow_back_ios_new_rounded,
              size: 16,
              color: Colors.white,
            ),
          ),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushReplacementNamed(context, '/main');
            }
          },
        ),
        title: Text(
          'Profile',
          style: GoogleFonts.dmSans(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const ZappyLoadingScreen(message: 'Loading profile...')
            : _error != null
            ? _buildError()
            : _buildProfile(),
      ),
    );
  }

  Widget _buildError() {
    return Center(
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
            'Unable to load profile',
            style: GoogleFonts.dmSans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _loadUser,
            child: Text(
              'Retry',
              style: GoogleFonts.dmSans(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfile() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Profile',
                style: GoogleFonts.dmSans(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
              _buildLogoutButton(),
            ],
          ),
          const SizedBox(height: 24),
          _buildAvatarSection(),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _openEditProfile,
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: Text(
                'Edit Profile',
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _buildThemeToggle(),
          const SizedBox(height: 24),
          _buildInfoSection(),
          if (StaySession.instance.hasActiveStay) ...[
            const SizedBox(height: 24),
            _buildActiveStaySection(),
          ],
          const SizedBox(height: 24),
          _buildAddressSection(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildLogoutButton() {
    return GestureDetector(
      onTap: _logout,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AppConstants.errorColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppConstants.radiusMD),
          border: Border.all(
            color: AppConstants.errorColor.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.logout_rounded,
              size: 16,
              color: AppConstants.errorColor,
            ),
            const SizedBox(width: 6),
            Text(
              'Logout',
              style: GoogleFonts.dmSans(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppConstants.errorColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _logout() async {
    final isDark = context.isDark;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? AppTheme.cardDark : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.radiusLG),
        ),
        title: Text(
          'Sign Out',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w700,
            color: context.textHigh,
          ),
        ),
        content: Text(
          'Are you sure you want to sign out?',
          style: GoogleFonts.inter(color: context.textMed),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(
                color: context.textMed,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppConstants.errorColor,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusMD),
              ),
            ),
            child: Text(
              'Sign Out',
              style: GoogleFonts.inter(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      StaySession.instance.clear();
      await AuthService.instance.signOut();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.phoneLogin,
          (route) => false,
        );
      }
    }
  }

  Widget _buildAvatarSection() {
    final user = _user;
    final isDark = context.isDark;
    final hasProfileImage =
        user?.profileUrl != null && user!.profileUrl!.isNotEmpty;
    return Center(
      child: Column(
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              gradient: hasProfileImage
                  ? null
                  : (isDark
                        ? const LinearGradient(
                            colors: [Color(0xFF1A2B5F), Color(0xFFD4AF37)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : const LinearGradient(
                            colors: [
                              AppConstants.primaryColor,
                              Color(0xFF2D4A9A),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )),
              shape: BoxShape.circle,
              boxShadow: isDark
                  ? [
                      BoxShadow(
                        color: AppTheme.primaryDark.withValues(alpha: 0.4),
                        blurRadius: 20,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : [
                      BoxShadow(
                        color: AppConstants.primaryColor.withValues(alpha: 0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
            ),
            child: hasProfileImage
                ? ClipOval(
                    child: Image.network(
                      user.profileUrl!,
                      width: 88,
                      height: 88,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Center(
                        child: Text(
                          user.initials,
                          style: GoogleFonts.inter(
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? AppTheme.backgroundDark
                                : Colors.white,
                          ),
                        ),
                      ),
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: isDark ? AppTheme.accentDark : Colors.white,
                          ),
                        );
                      },
                    ),
                  )
                : Center(
                    child: Text(
                      user?.initials ?? 'G',
                      style: GoogleFonts.inter(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppTheme.backgroundDark : Colors.white,
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 14),
          Text(
            user?.displayName ?? 'Guest User',
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: context.textHigh,
            ),
          ),
          if (user?.role != null) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.goldDark : AppConstants.goldLight,
                borderRadius: BorderRadius.circular(12),
                border: isDark
                    ? Border.all(
                        color: AppTheme.primaryDark.withValues(alpha: 0.3),
                      )
                    : null,
              ),
              child: Text(
                user!.role!,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? AppTheme.primaryDark
                      : AppConstants.secondaryColor,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildThemeToggle() {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeNotifier.instance,
      builder: (context, themeMode, _) {
        final isDark = themeMode == ThemeMode.dark;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            gradient: isDark
                ? const LinearGradient(
                    colors: [Color(0xFF131929), Color(0xFF1A2236)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: isDark ? null : Colors.white,
            borderRadius: BorderRadius.circular(AppConstants.radiusLG),
            border: Border.all(
              color: isDark
                  ? AppTheme.primaryDark.withValues(alpha: 0.35)
                  : AppConstants.borderColor,
              width: isDark ? 1.5 : 1,
            ),
            boxShadow: isDark
                ? [
                    BoxShadow(
                      color: AppTheme.primaryDark.withValues(alpha: 0.15),
                      blurRadius: 12,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                // Animated icon container
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: isDark
                        ? const LinearGradient(
                            colors: [Color(0xFF1A2B5F), Color(0xFF2A3A6F)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    color: isDark
                        ? null
                        : AppConstants.primaryColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: isDark
                        ? Border.all(
                            color: AppTheme.primaryDark.withValues(alpha: 0.4),
                          )
                        : null,
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, anim) => RotationTransition(
                      turns: anim,
                      child: FadeTransition(opacity: anim, child: child),
                    ),
                    child: Icon(
                      isDark
                          ? Icons.nights_stay_rounded
                          : Icons.wb_sunny_rounded,
                      key: ValueKey(isDark),
                      size: 20,
                      color: isDark
                          ? AppTheme.primaryDark
                          : AppConstants.primaryColor,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: Text(
                          isDark ? 'Dark Mode' : 'Light Mode',
                          key: ValueKey(isDark),
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: context.textHigh,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isDark
                            ? 'Premium midnight experience'
                            : 'Bright & clean interface',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: context.textMed,
                        ),
                      ),
                    ],
                  ),
                ),
                // Custom animated toggle
                GestureDetector(
                  onTap: () => ThemeNotifier.instance.toggle(),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    width: 52,
                    height: 28,
                    decoration: BoxDecoration(
                      gradient: isDark
                          ? const LinearGradient(
                              colors: [Color(0xFFD4AF37), Color(0xFFB8960C)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            )
                          : null,
                      color: isDark ? null : const Color(0xFFE5E7EB),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Stack(
                      children: [
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                          left: isDark ? 26 : 2,
                          top: 2,
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppTheme.backgroundDark
                                  : Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Icon(
                                isDark
                                    ? Icons.nights_stay_rounded
                                    : Icons.wb_sunny_rounded,
                                size: 12,
                                color: isDark
                                    ? AppTheme.primaryDark
                                    : const Color(0xFFD97706),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoSection() {
    final user = _user;
    final isDark = context.isDark;
    if (user == null) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(AppConstants.radiusLG),
          border: Border.all(color: context.borderCol),
        ),
        child: Center(
          child: Text(
            'No user data available',
            style: GoogleFonts.inter(fontSize: 14, color: context.textMed),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Personal Information',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: context.textHigh,
          ),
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
            children: [
              _InfoRow(
                icon: Icons.person_outline,
                label: 'Full Name',
                value: user.displayName,
              ),
              if (user.mobileNo != null) ...[
                Divider(height: 1, indent: 56, color: context.dividerCol),
                _InfoRow(
                  icon: Icons.phone_outlined,
                  label: 'Mobile',
                  value: user.mobileNo!,
                ),
              ],
              if (user.email != null && user.email!.isNotEmpty) ...[
                Divider(height: 1, indent: 56, color: context.dividerCol),
                _InfoRow(
                  icon: Icons.email_outlined,
                  label: 'Email',
                  value: user.email!,
                ),
              ],
              if (user.gender != null) ...[
                Divider(height: 1, indent: 56, color: context.dividerCol),
                _InfoRow(
                  icon: Icons.wc_outlined,
                  label: 'Gender',
                  value: user.gender!,
                ),
              ],
              if (user.dob != null && user.dob!.isNotEmpty) ...[
                Divider(height: 1, indent: 56, color: context.dividerCol),
                _InfoRow(
                  icon: Icons.cake_outlined,
                  label: 'Date of Birth',
                  value: user.dob!,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActiveStaySection() {
    final session = StaySession.instance;
    final isDark = context.isDark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Current Stay',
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
            gradient: isDark
                ? LinearGradient(
                    colors: [
                      AppTheme.primaryDark.withValues(alpha: 0.12),
                      AppTheme.accentDark.withValues(alpha: 0.06),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : LinearGradient(
                    colors: [
                      AppConstants.primaryColor.withValues(alpha: 0.06),
                      AppConstants.secondaryColor.withValues(alpha: 0.04),
                    ],
                  ),
            borderRadius: BorderRadius.circular(AppConstants.radiusLG),
            border: Border.all(
              color: isDark
                  ? AppTheme.primaryDark.withValues(alpha: 0.3)
                  : AppConstants.primaryColor.withValues(alpha: 0.15),
            ),
          ),
          child: Column(
            children: [
              _InfoRow(
                icon: Icons.hotel,
                label: 'Hotel',
                value: session.hotel?.displayName ?? 'Active Stay',
              ),
              if (session.roomId.isNotEmpty) ...[
                Divider(height: 1, indent: 56, color: context.dividerCol),
                _InfoRow(
                  icon: Icons.meeting_room_outlined,
                  label: 'Room',
                  value: session.roomId,
                ),
              ],
              Divider(height: 1, indent: 56, color: context.dividerCol),
              _InfoRow(
                icon: Icons.verified_outlined,
                label: 'Role',
                value: session.isMainUser ? 'Main Guest' : 'Guest',
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.checkout),
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: Text(
                    'Checkout',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAddressSection() {
    final user = _user;
    if (user == null) return const SizedBox.shrink();
    if (user.city == null && user.state == null && user.addressLine1 == null) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Address',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: context.textHigh,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(AppConstants.radiusLG),
            border: Border.all(color: context.borderCol),
            boxShadow: context.isDark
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
              if (user.addressLine1 != null)
                _InfoRow(
                  icon: Icons.home_outlined,
                  label: 'Address',
                  value: user.addressLine1!,
                ),
              if (user.city != null) ...[
                if (user.addressLine1 != null)
                  Divider(height: 1, indent: 56, color: context.dividerCol),
                _InfoRow(
                  icon: Icons.location_city_outlined,
                  label: 'City',
                  value: user.city!,
                ),
              ],
              if (user.state != null) ...[
                Divider(height: 1, indent: 56, color: context.dividerCol),
                _InfoRow(
                  icon: Icons.map_outlined,
                  label: 'State',
                  value: user.state!,
                ),
              ],
              if (user.pincode != null) ...[
                Divider(height: 1, indent: 56, color: context.dividerCol),
                _InfoRow(
                  icon: Icons.pin_drop_outlined,
                  label: 'Pincode',
                  value: user.pincode!,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Edit Profile Bottom Sheet ────────────────────────────────────────────────

class _EditProfileSheet extends StatefulWidget {
  final UserModel user;
  const _EditProfileSheet({required this.user});

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _dobCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _stateCtrl;
  late final TextEditingController _pincodeCtrl;
  String? _selectedGender;
  bool _isSaving = false;

  final List<String> _genders = [
    'Male',
    'Female',
    'Other',
    'Prefer not to say',
  ];

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.user.name ?? '');
    _emailCtrl = TextEditingController(text: widget.user.email ?? '');
    _dobCtrl = TextEditingController(text: widget.user.dob ?? '');
    _addressCtrl = TextEditingController(text: widget.user.addressLine1 ?? '');
    _cityCtrl = TextEditingController(text: widget.user.city ?? '');
    _stateCtrl = TextEditingController(text: widget.user.state ?? '');
    _pincodeCtrl = TextEditingController(text: widget.user.pincode ?? '');
    _selectedGender = widget.user.gender;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _dobCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _pincodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final updates = <String, dynamic>{
        'name': _nameCtrl.text.trim(),
        'email': _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
        'dob': _dobCtrl.text.trim().isEmpty ? null : _dobCtrl.text.trim(),
        'gender': _selectedGender,
        'address_line_1': _addressCtrl.text.trim().isEmpty
            ? null
            : _addressCtrl.text.trim(),
        'city': _cityCtrl.text.trim().isEmpty ? null : _cityCtrl.text.trim(),
        'state': _stateCtrl.text.trim().isEmpty ? null : _stateCtrl.text.trim(),
        'pincode': _pincodeCtrl.text.trim().isEmpty
            ? null
            : _pincodeCtrl.text.trim(),
      };

      await SupabaseService.instance.client
          .from('users')
          .update(updates)
          .eq('user_id', widget.user.userId);

      final updatedUser = UserModel(
        userId: widget.user.userId,
        name: _nameCtrl.text.trim().isEmpty
            ? widget.user.name
            : _nameCtrl.text.trim(),
        mobileNo: widget.user.mobileNo,
        email: _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
        dob: _dobCtrl.text.trim().isEmpty ? null : _dobCtrl.text.trim(),
        gender: _selectedGender,
        role: widget.user.role,
        addressLine1: _addressCtrl.text.trim().isEmpty
            ? null
            : _addressCtrl.text.trim(),
        city: _cityCtrl.text.trim().isEmpty ? null : _cityCtrl.text.trim(),
        state: _stateCtrl.text.trim().isEmpty ? null : _stateCtrl.text.trim(),
        pincode: _pincodeCtrl.text.trim().isEmpty
            ? null
            : _pincodeCtrl.text.trim(),
      );

      if (mounted) Navigator.of(context).pop(updatedUser);
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to update profile. Please try again.',
              style: GoogleFonts.inter(color: Colors.white),
            ),
            backgroundColor: AppConstants.errorColor,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardDark : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: context.borderCol,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Edit Profile',
                style: GoogleFonts.inter(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: context.textHigh,
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: context.surfColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.close, size: 18, color: context.textMed),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Flexible(
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildField(
                      controller: _nameCtrl,
                      label: 'Full Name',
                      icon: Icons.person_outline,
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Name is required'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    _buildField(
                      controller: _emailCtrl,
                      label: 'Email Address',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 14),
                    _buildField(
                      controller: _dobCtrl,
                      label: 'Date of Birth (DD/MM/YYYY)',
                      icon: Icons.cake_outlined,
                    ),
                    const SizedBox(height: 14),
                    _buildGenderDropdown(),
                    const SizedBox(height: 14),
                    _buildField(
                      controller: _addressCtrl,
                      label: 'Address Line 1',
                      icon: Icons.home_outlined,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _buildField(
                            controller: _cityCtrl,
                            label: 'City',
                            icon: Icons.location_city_outlined,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildField(
                            controller: _stateCtrl,
                            label: 'State',
                            icon: Icons.map_outlined,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _buildField(
                      controller: _pincodeCtrl,
                      label: 'Pincode',
                      icon: Icons.pin_drop_outlined,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _save,
                        child: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                'Save Changes',
                                style: GoogleFonts.inter(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    final isDark = context.isDark;
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      style: GoogleFonts.inter(
        fontSize: 14,
        color: context.textHigh,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 18, color: context.primaryCol),
      ),
    );
  }

  Widget _buildGenderDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _genders.contains(_selectedGender) ? _selectedGender : null,
      onChanged: (v) => setState(() => _selectedGender = v),
      style: GoogleFonts.inter(
        fontSize: 14,
        color: context.textHigh,
        fontWeight: FontWeight.w500,
      ),
      dropdownColor: context.isDark ? AppTheme.cardDark : Colors.white,
      decoration: InputDecoration(
        labelText: 'Gender',
        prefixIcon: Icon(
          Icons.wc_outlined,
          size: 18,
          color: context.primaryCol,
        ),
      ),
      items: _genders
          .map((g) => DropdownMenuItem(value: g, child: Text(g)))
          .toList(),
    );
  }
}

// ─── Shared Widgets ───────────────────────────────────────────────────────────

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: isDark
                  ? AppTheme.primaryDark.withValues(alpha: 0.15)
                  : AppConstants.primaryColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: context.primaryCol),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: context.textMed,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: context.textHigh,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
