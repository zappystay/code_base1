import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/service_model.dart';

class ServiceRepository {
  final SupabaseClient _client;

  ServiceRepository(this._client);

  Future<List<KitchenItem>> getKitchenItems(String propertyId) async {
    try {
      final response = await _client
          .from('kitchen')
          .select()
          .eq('property_id', propertyId)
          .isFilter('deleted_at', null)
          .order('category', ascending: true);

      return (response as List)
          .map((json) => KitchenItem.fromJson(json as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw Exception('Failed to fetch kitchen items: ${e.message}');
    }
  }

  Future<List<KitchenItem>> getAllKitchenItems() async {
    try {
      final response = await _client
          .from('kitchen')
          .select()
          .isFilter('deleted_at', null)
          .order('category', ascending: true);

      return (response as List)
          .map((json) => KitchenItem.fromJson(json as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw Exception('Failed to fetch kitchen items: ${e.message}');
    }
  }

  Future<List<LaundryItem>> getLaundryItems(String propertyId) async {
    try {
      final response = await _client
          .from('laundry')
          .select()
          .eq('property_id', propertyId)
          .isFilter('deleted_at', null)
          .order('name', ascending: true);

      return (response as List)
          .map((json) => LaundryItem.fromJson(json as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw Exception('Failed to fetch laundry items: ${e.message}');
    }
  }

  Future<List<LaundryItem>> getAllLaundryItems() async {
    try {
      final response = await _client
          .from('laundry')
          .select()
          .isFilter('deleted_at', null)
          .order('name', ascending: true);

      return (response as List)
          .map((json) => LaundryItem.fromJson(json as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw Exception('Failed to fetch laundry items: ${e.message}');
    }
  }

  Future<List<RoomKeepingItem>> getRoomKeepingItems(String propertyId) async {
    try {
      final response = await _client
          .from('room_keeping')
          .select()
          .eq('property_id', propertyId)
          .isFilter('deleted_at', null)
          .order('name', ascending: true);

      return (response as List)
          .map((json) => RoomKeepingItem.fromJson(json as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw Exception('Failed to fetch room keeping items: ${e.message}');
    }
  }

  Future<List<RoomKeepingItem>> getAllRoomKeepingItems() async {
    try {
      final response = await _client
          .from('room_keeping')
          .select()
          .isFilter('deleted_at', null)
          .order('name', ascending: true);

      return (response as List)
          .map((json) => RoomKeepingItem.fromJson(json as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw Exception('Failed to fetch room keeping items: ${e.message}');
    }
  }
}
