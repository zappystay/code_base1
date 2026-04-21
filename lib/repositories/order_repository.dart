import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/order_model.dart';
import '../models/invoice_model.dart';

class OrderRepository {
  final SupabaseClient _client;

  OrderRepository(this._client);

  Future<List<ServiceOrder>> getOrders({String? userId}) async {
    try {
      var query = _client
          .from('service_orders')
          .select('*, services(name, type), stay:stay_id(hotel_id)')
          .isFilter('deleted_at', null);

      if (userId != null && userId.isNotEmpty) {
        query = query.eq('user_id', userId);
      }

      final response = await query.order('created_at', ascending: false);
      final orders = (response as List)
          .map((json) => ServiceOrder.fromJson(json as Map<String, dynamic>))
          .toList();

      // Enrich with hotel names via stay -> hotel_property lookup
      final stayIds = orders
          .where((o) => o.stayId != null && o.stayId!.isNotEmpty)
          .map((o) => o.stayId!)
          .toSet()
          .toList();

      if (stayIds.isNotEmpty) {
        try {
          final stayRows = await _client
              .from('stay')
              .select('stay_id, hotel_property:hotel_id(display_name, name)')
              .inFilter('stay_id', stayIds);

          final Map<String, String> stayHotelMap = {};
          for (final row in stayRows as List) {
            final sid = row['stay_id'] as String?;
            final hp = row['hotel_property'] as Map<String, dynamic>?;
            if (sid != null && hp != null) {
              stayHotelMap[sid] =
                  hp['display_name'] as String? ?? hp['name'] as String? ?? '';
            }
          }

          return orders
              .map(
                (o) => o.stayId != null && stayHotelMap.containsKey(o.stayId)
                    ? o.copyWith(hotelName: stayHotelMap[o.stayId])
                    : o,
              )
              .toList();
        } catch (_) {
          // Hotel name enrichment failed — return orders without hotel names
          return orders;
        }
      }

      return orders;
    } on PostgrestException catch (e) {
      throw Exception('Failed to fetch orders: ${e.message}');
    }
  }

  /// Fetch all orders for a given stay_id (for checked-in users)
  Future<List<ServiceOrder>> getOrdersByStay({required String stayId}) async {
    try {
      final response = await _client
          .from('service_orders')
          .select('*, services(name, type)')
          .eq('stay_id', stayId)
          .isFilter('deleted_at', null)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => ServiceOrder.fromJson(json as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw Exception('Failed to fetch orders by stay: ${e.message}');
    }
  }

  Future<ServiceOrder> placeOrder({
    required String servId,
    required String stayId,
    required String userId,
    required String roomId,
    required double total,
    required List<Map<String, dynamic>> items,
  }) async {
    try {
      final orderResponse = await _client
          .from('service_orders')
          .insert({
            'serv_id': servId.isNotEmpty ? servId : null,
            'stay_id': stayId,
            'user_id': userId,
            'room_id': roomId.isNotEmpty ? roomId : null,
            'so_total': total,
            'status': 'ordered',
            'order_type': 'silver',
          })
          .select()
          .single();

      final order = ServiceOrder.fromJson(orderResponse);

      if (items.isNotEmpty) {
        final itemsWithOrderId = items
            .map(
              (item) => {
                ...item,
                'so_id': order.soId,
                'serv_id': servId.isNotEmpty ? servId : null,
              },
            )
            .toList();

        await _client.from('service_order_items').insert(itemsWithOrderId);
      }

      return order;
    } on PostgrestException catch (e) {
      throw Exception('Failed to place order: ${e.message}');
    }
  }

  Future<List<ServiceOrderItem>> getOrderItems({required String soId}) async {
    try {
      final response = await _client
          .from('service_order_items')
          .select()
          .eq('so_id', soId)
          .order('created_at', ascending: true);

      return (response as List)
          .map(
            (json) => ServiceOrderItem.fromJson(json as Map<String, dynamic>),
          )
          .toList();
    } on PostgrestException catch (e) {
      throw Exception('Failed to fetch order items: ${e.message}');
    }
  }

  Future<List<Invoice>> getInvoices({String? stayId}) async {
    try {
      var query = _client
          .from('invoices')
          .select('*, service_orders(status, serv_id)');

      if (stayId != null && stayId.isNotEmpty) {
        query = query.eq('stay_id', stayId);
      }

      final response = await query.order('created_at', ascending: false);

      return (response as List)
          .map((json) => Invoice.fromJson(json as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw Exception('Failed to fetch invoices: ${e.message}');
    }
  }

  Future<UserModel?> getUserById(String userId) async {
    try {
      final response = await _client
          .from('users')
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (response == null) return null;
      return UserModel.fromJson(response);
    } on PostgrestException catch (e) {
      throw Exception('Failed to fetch user: ${e.message}');
    }
  }

  Future<List<UserModel>> getAllUsers() async {
    try {
      final response = await _client
          .from('users')
          .select()
          .isFilter('deleted_at', null)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => UserModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw Exception('Failed to fetch users: ${e.message}');
    }
  }

  Future<void> cancelOrder({required String soId}) async {
    try {
      await _client
          .from('service_orders')
          .update({'status': 'cancelled'})
          .eq('so_id', soId)
          .eq('status', 'ordered');
    } on PostgrestException catch (e) {
      throw Exception('Failed to cancel order: ${e.message}');
    }
  }
}
