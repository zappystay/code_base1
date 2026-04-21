import 'package:flutter/material.dart';
import '../models/hotel_model.dart';
import '../models/invoice_model.dart';
import '../services/auth_service.dart';
import '../services/supabase_service.dart';

/// Holds the current user's session context (stay, room, hotel).
/// Populated after login and cleared on logout.
class StaySession extends ChangeNotifier {
  static StaySession? _instance;
  static StaySession get instance => _instance ??= StaySession._();
  StaySession._();

  UserModel? _user;
  ActiveStayInfo? _stayInfo;
  HotelProperty? _hotel;
  bool _isLoaded = false;

  UserModel? get user => _user;
  ActiveStayInfo? get stayInfo => _stayInfo;
  HotelProperty? get hotel => _hotel;
  bool get isLoaded => _isLoaded;
  bool get hasActiveStay => _stayInfo != null;
  bool get isMainUser => _stayInfo?.isMainUser ?? false;

  String get userId => _user?.userId ?? '';
  String get stayId => _stayInfo?.stayId ?? '';
  String get roomId => _stayInfo?.roomId ?? '';
  String get propertyId => _stayInfo?.propertyId ?? '';

  Future<void> load(String phoneNumber) async {
    try {
      _user = await AuthService.instance.upsertUser(phoneNumber);
      _stayInfo = await AuthService.instance.getActiveStayInfo(_user!.userId);

      if (_stayInfo != null && _stayInfo!.propertyId.isNotEmpty) {
        _hotel = await AuthService.instance.getHotelById(_stayInfo!.propertyId);
      }
    } catch (_) {
      // partial load is fine
    }
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> reload() async {
    if (_user == null) return;
    _stayInfo = await AuthService.instance.getActiveStayInfo(_user!.userId);
    if (_stayInfo != null && _stayInfo!.propertyId.isNotEmpty) {
      _hotel = await AuthService.instance.getHotelById(_stayInfo!.propertyId);
    } else {
      _hotel = null;
    }
    notifyListeners();
  }

  void clear() {
    _user = null;
    _stayInfo = null;
    _hotel = null;
    _isLoaded = false;
    notifyListeners();
  }

  /// Update the cached user model (e.g. after profile edit)
  void updateUser(UserModel updated) {
    _user = updated;
    notifyListeners();
  }

  /// Resolve app user_id from Supabase auth user (phone lookup)
  static Future<String?> resolveUserId() async {
    final authUser = AuthService.instance.currentUser;
    if (authUser == null) return null;
    final phone = authUser.phone?.isNotEmpty == true
        ? authUser.phone!
        : (authUser.userMetadata?['phone'] as String? ?? '');
    if (phone.isEmpty) return null;
    final normalised = phone.startsWith('+') ? phone : '+$phone';
    final resp = await SupabaseService.instance.client
        .from('users')
        .select('user_id')
        .eq('mobile_no', normalised)
        .maybeSingle();
    return resp?['user_id'] as String?;
  }
}
