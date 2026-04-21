import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/precheckin_model.dart';

class PreCheckinRepository {
  final SupabaseClient _client;

  PreCheckinRepository(this._client);

  /// Fetch the active pre-checkin request for a given stay_id.
  /// Returns null if no request exists.
  Future<PreCheckinRequest?> getRequestForStay({required String stayId}) async {
    try {
      final response = await _client
          .from('precheckin_request')
          .select()
          .eq('stay_id', stayId)
          .inFilter('status', ['requested', 'accepted', 'checked_in'])
          .order('req_createdat', ascending: false)
          .limit(1);

      final list = response as List;
      if (list.isEmpty) return null;
      return PreCheckinRequest.fromJson(list.first as Map<String, dynamic>);
    } on PostgrestException catch (e) {
      throw Exception('Failed to fetch pre-checkin request: ${e.message}');
    }
  }

  /// Create a new pre-checkin request.
  /// Throws if a duplicate active request already exists for this stay.
  Future<PreCheckinRequest> createRequest({
    required String userId,
    required String propertyId,
    required String stayId,
  }) async {
    try {
      final response = await _client
          .from('precheckin_request')
          .insert({
            'user_id': userId,
            'property_id': propertyId,
            'stay_id': stayId,
            'status': 'requested',
          })
          .select()
          .single();

      return PreCheckinRequest.fromJson(response as Map<String, dynamic>);
    } on PostgrestException catch (e) {
      // Unique index violation — duplicate request for this stay
      if (e.code == '23505') {
        throw Exception('A pre-checkin request already exists for this stay.');
      }
      throw Exception('Failed to create pre-checkin request: ${e.message}');
    }
  }

  /// Fetch the latest pre-checkin request for a user + property combination.
  Future<PreCheckinRequest?> getRequestForUserAndProperty({
    required String userId,
    required String propertyId,
  }) async {
    try {
      final response = await _client
          .from('precheckin_request')
          .select()
          .eq('user_id', userId)
          .eq('property_id', propertyId)
          .inFilter('status', ['requested', 'accepted', 'checked_in'])
          .order('req_createdat', ascending: false)
          .limit(1);

      final list = response as List;
      if (list.isEmpty) return null;
      return PreCheckinRequest.fromJson(list.first as Map<String, dynamic>);
    } on PostgrestException catch (e) {
      throw Exception('Failed to fetch pre-checkin request: ${e.message}');
    }
  }

  /// Batch fetch pre-checkin requests for a user across multiple property IDs.
  /// Returns a map of propertyId → PreCheckinRequest (latest active request).
  Future<Map<String, PreCheckinRequest>> getBatchRequestsForProperties({
    required String userId,
    required List<String> propertyIds,
  }) async {
    if (propertyIds.isEmpty) return {};
    try {
      final response = await _client
          .from('precheckin_request')
          .select()
          .eq('user_id', userId)
          .inFilter('property_id', propertyIds)
          .inFilter('status', ['requested', 'accepted', 'checked_in'])
          .order('req_createdat', ascending: false);

      final list = response as List;
      final Map<String, PreCheckinRequest> result = {};
      for (final item in list) {
        final req = PreCheckinRequest.fromJson(item as Map<String, dynamic>);
        // Keep only the latest request per property (list is ordered desc)
        if (!result.containsKey(req.propertyId)) {
          result[req.propertyId] = req;
        }
      }
      return result;
    } on PostgrestException catch (e) {
      throw Exception(
        'Failed to batch fetch pre-checkin requests: ${e.message}',
      );
    }
  }
}
