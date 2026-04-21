import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/hotel_model.dart';
import '../models/invoice_model.dart';
import './supabase_service.dart';

class ActiveStayInfo {
  final Map<String, dynamic> stay;
  final String roomId;
  final bool isMainUser;

  ActiveStayInfo({
    required this.stay,
    required this.roomId,
    required this.isMainUser,
  });

  String get stayId => stay['stay_id'] as String;
  // stay table uses 'hotel_id' column (not 'property_id')
  String get propertyId => stay['hotel_id'] as String? ?? '';
}

class AuthService {
  static AuthService? _instance;
  static AuthService get instance => _instance ??= AuthService._();
  AuthService._();

  SupabaseClient get _client => SupabaseService.instance.client;

  // ── Auth ──────────────────────────────────────────────────────────────────

  Future<void> sendOtp(String phoneNumber) async {
    // Normalize to E.164: strip all spaces/dashes, ensure leading '+'
    final normalized = _normalizePhone(phoneNumber);
    await _client.auth.signInWithOtp(phone: normalized);
  }

  Future<AuthResponse> verifyOtp({
    required String phoneNumber,
    required String otpCode,
  }) async {
    final normalized = _normalizePhone(phoneNumber);
    return await _client.auth.verifyOTP(
      phone: normalized,
      token: otpCode,
      type: OtpType.sms,
    );
  }

  /// Normalizes a phone number to E.164 format.
  /// Strips spaces, dashes, parentheses; ensures a leading '+'.
  String _normalizePhone(String phone) {
    // Remove all non-digit characters except leading '+'
    String cleaned = phone.trim().replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (!cleaned.startsWith('+')) {
      cleaned = '+$cleaned';
    }
    return cleaned;
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  Session? get currentSession => _client.auth.currentSession;
  User? get currentUser => _client.auth.currentUser;

  // ── User Upsert ───────────────────────────────────────────────────────────

  Future<UserModel> upsertUser(String phoneNumber) async {
    final phone = phoneNumber.startsWith('+') ? phoneNumber : '+$phoneNumber';

    final existing = await _client
        .from('users')
        .select()
        .eq('mobile_no', phone)
        .maybeSingle();

    if (existing != null) {
      return UserModel.fromJson(existing);
    }

    final inserted = await _client
        .from('users')
        .insert({'name': '', 'email': '', 'mobile_no': phone})
        .select()
        .single();

    return UserModel.fromJson(inserted);
  }

  // ── Active Stay Check ─────────────────────────────────────────────────────

  /// Returns full ActiveStayInfo for [userId], checking both main_user_id
  /// and stay_guests table. Returns null if no active stay found.
  Future<ActiveStayInfo?> getActiveStayInfo(String userId) async {
    // 1. Check if user is main_user_id in an active stay
    final mainStay = await _client
        .from('stay')
        .select()
        .eq('main_user_id', userId)
        .eq('status', 'Active')
        .maybeSingle();

    if (mainStay != null) {
      final roomResp = await _client
          .from('stay_rooms')
          .select('room_id')
          .eq('stay_id', mainStay['stay_id'] as String)
          .limit(1)
          .maybeSingle();
      final roomId = roomResp?['room_id'] as String? ?? '';
      return ActiveStayInfo(stay: mainStay, roomId: roomId, isMainUser: true);
    }

    // 2. Check stay_guests table for co-users.
    // Fetch ALL stay_ids this user is enrolled in (use limit to avoid maybeSingle error).
    final guestEntries = await _client
        .from('stay_guests')
        .select('stay_id')
        .eq('user_id', userId);

    if ((guestEntries as List).isNotEmpty) {
      // Collect all stay_ids from guest entries
      final stayIds = guestEntries
          .map((e) => (e)['stay_id'] as String?)
          .where((id) => id != null)
          .cast<String>()
          .toList();

      if (stayIds.isNotEmpty) {
        // Find the active stay among all enrolled stays
        final activeStay = await _client
            .from('stay')
            .select()
            .inFilter('stay_id', stayIds)
            .eq('status', 'Active')
            .limit(1)
            .maybeSingle();

        if (activeStay != null) {
          final stayId = activeStay['stay_id'] as String;
          final roomResp = await _client
              .from('stay_rooms')
              .select('room_id')
              .eq('stay_id', stayId)
              .limit(1)
              .maybeSingle();
          final roomId = roomResp?['room_id'] as String? ?? '';
          return ActiveStayInfo(
            stay: activeStay,
            roomId: roomId,
            isMainUser: false,
          );
        }
      }
    }

    return null;
  }

  /// Legacy method kept for backward compat — returns raw stay map
  Future<Map<String, dynamic>?> getActiveStay(String userId) async {
    final info = await getActiveStayInfo(userId);
    return info?.stay;
  }

  /// Fetches a hotel property by [propertyId].
  Future<HotelProperty?> getHotelById(String propertyId) async {
    final response = await _client
        .from('hotel_property')
        .select()
        .eq('property_id', propertyId)
        .maybeSingle();

    if (response == null) return null;
    return HotelProperty.fromJson(response);
  }

  // ── Checkout Logic ────────────────────────────────────────────────────────

  /// Main user checkout: ends entire stay, frees all rooms.
  Future<void> checkoutMainUser(String stayId) async {
    // Get all rooms under this stay
    final stayRooms = await _client
        .from('stay_rooms')
        .select('room_id')
        .eq('stay_id', stayId);

    final roomIds = (stayRooms as List)
        .map((r) => (r as Map<String, dynamic>)['room_id'] as String?)
        .where((id) => id != null)
        .cast<String>()
        .toList();

    // Free all rooms
    if (roomIds.isNotEmpty) {
      await _client
          .from('rooms')
          .update({'is_booked': false})
          .inFilter('room_id', roomIds);
    }

    // End the stay — enum value is capitalized
    await _client
        .from('stay')
        .update({'status': 'Ended'})
        .eq('stay_id', stayId);
  }

  /// Non-main user checkout: only frees their room.
  Future<void> checkoutGuestUser(String stayId, String roomId) async {
    // Free only this room
    if (roomId.isNotEmpty) {
      await _client
          .from('rooms')
          .update({'is_booked': false})
          .eq('room_id', roomId);
    }

    // Remove guest from stay_guests
    final authUser = currentUser;
    if (authUser != null) {
      // Get app user id
      final phone = authUser.phone?.isNotEmpty == true
          ? authUser.phone!
          : (authUser.userMetadata?['phone'] as String? ?? '');
      if (phone.isNotEmpty) {
        final normalised = phone.startsWith('+') ? phone : '+$phone';
        final userResp = await _client
            .from('users')
            .select('user_id')
            .eq('mobile_no', normalised)
            .maybeSingle();
        final userId = userResp?['user_id'] as String?;
        if (userId != null) {
          await _client
              .from('stay_guests')
              .delete()
              .eq('stay_id', stayId)
              .eq('user_id', userId);
        }
      }
    }
  }
}
