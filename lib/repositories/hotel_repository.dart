import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/hotel_model.dart';

class HotelRepository {
  final SupabaseClient _client;

  HotelRepository(this._client);

  Future<List<HotelProperty>> getHotels({
    int page = 0,
    int pageSize = 10,
    String? searchQuery,
    String? cityFilter,
  }) async {
    try {
      var query = _client
          .from('hotel_property')
          .select()
          .isFilter('deleted_at', null)
          .eq('is_active', true);

      if (searchQuery != null && searchQuery.isNotEmpty) {
        query = query.ilike('name', '%$searchQuery%');
      }
      if (cityFilter != null && cityFilter.isNotEmpty) {
        query = query.ilike('city', '%$cityFilter%');
      }

      final response = await query
          .order('created_at', ascending: false)
          .range(page * pageSize, (page + 1) * pageSize - 1);

      return (response as List)
          .map((json) => HotelProperty.fromJson(json as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw Exception('Failed to fetch hotels: ${e.message}');
    }
  }

  Future<HotelProperty?> getHotelById(String propertyId) async {
    try {
      final response = await _client
          .from('hotel_property')
          .select()
          .eq('property_id', propertyId)
          .maybeSingle();

      if (response == null) return null;
      return HotelProperty.fromJson(response);
    } on PostgrestException catch (e) {
      throw Exception('Failed to fetch hotel: ${e.message}');
    }
  }

  Future<List<String>> getCities() async {
    try {
      final response = await _client
          .from('hotel_property')
          .select('city')
          .isFilter('deleted_at', null)
          .eq('is_active', true);

      final cities = (response as List)
          .map((e) => (e as Map<String, dynamic>)['city'] as String?)
          .where((c) => c != null && c.isNotEmpty)
          .cast<String>()
          .toSet()
          .toList();
      cities.sort();
      return cities;
    } catch (_) {
      return [];
    }
  }

  Future<List<ServiceModel>> getServicesForProperty(String propertyId) async {
    try {
      // Get services linked to this property via kitchen/laundry/room_keeping
      final kitchenResp = await _client
          .from('kitchen')
          .select('serv_id')
          .eq('property_id', propertyId)
          .isFilter('deleted_at', null)
          .limit(1);

      final laundryResp = await _client
          .from('laundry')
          .select('serv_id')
          .eq('property_id', propertyId)
          .isFilter('deleted_at', null)
          .limit(1);

      final keepingResp = await _client
          .from('room_keeping')
          .select('serv_id')
          .eq('property_id', propertyId)
          .isFilter('deleted_at', null)
          .limit(1);

      final servIds = <String>{};
      for (final r in kitchenResp as List) {
        final id = (r as Map<String, dynamic>)['serv_id'] as String?;
        if (id != null) servIds.add(id);
      }
      for (final r in laundryResp as List) {
        final id = (r as Map<String, dynamic>)['serv_id'] as String?;
        if (id != null) servIds.add(id);
      }
      for (final r in keepingResp as List) {
        final id = (r as Map<String, dynamic>)['serv_id'] as String?;
        if (id != null) servIds.add(id);
      }

      if (servIds.isEmpty) {
        // Return all services if no property-specific ones found
        final allServices = await _client
            .from('services')
            .select()
            .isFilter('deleted_at', null);
        return (allServices as List)
            .map((json) => ServiceModel.fromJson(json as Map<String, dynamic>))
            .toList();
      }

      final servicesResp = await _client
          .from('services')
          .select()
          .inFilter('serv_id', servIds.toList())
          .isFilter('deleted_at', null);

      return (servicesResp as List)
          .map((json) => ServiceModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw Exception('Failed to fetch services: ${e.message}');
    }
  }
}
