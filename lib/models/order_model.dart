class ServiceOrder {
  final String soId;
  final String? servId;
  final String? stayId;
  final String? userId;
  final String? roomId;
  final String? userPhoneNo;
  final String? orderType;
  final double? soTotal;
  final String? status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? serviceName;
  final String? hotelName;

  ServiceOrder({
    required this.soId,
    this.servId,
    this.stayId,
    this.userId,
    this.roomId,
    this.userPhoneNo,
    this.orderType,
    this.soTotal,
    this.status,
    this.createdAt,
    this.updatedAt,
    this.serviceName,
    this.hotelName,
  });

  factory ServiceOrder.fromJson(Map<String, dynamic> json) {
    // Extract hotel name from nested stay -> hotel_property join
    String? hotelName;
    if (json['stay'] != null) {
      final stay = json['stay'] as Map<String, dynamic>;
      if (stay['hotel_property'] != null) {
        final hotel = stay['hotel_property'] as Map<String, dynamic>;
        hotelName =
            hotel['display_name'] as String? ?? hotel['name'] as String?;
      }
    }

    return ServiceOrder(
      soId: json['so_id'] as String,
      servId: json['serv_id'] as String?,
      stayId: json['stay_id'] as String?,
      userId: json['user_id'] as String?,
      roomId: json['room_id'] as String?,
      userPhoneNo: json['user_phone_no'] as String?,
      orderType: json['order_type'] as String?,
      soTotal: json['so_total'] != null
          ? double.tryParse(json['so_total'].toString())
          : null,
      status: json['status'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
      serviceName: json['services'] != null
          ? (json['services'] as Map<String, dynamic>)['name'] as String?
          : null,
      hotelName: hotelName,
    );
  }

  String get displayStatus {
    switch (status) {
      case 'ordered':
        return 'Ordered';
      case 'in_progress':
        return 'In Progress';
      case 'delivered':
        return 'Delivered';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status ?? 'Unknown';
    }
  }

  String get shortId =>
      soId.length > 8 ? '#${soId.substring(0, 8).toUpperCase()}' : '#$soId';

  ServiceOrder copyWith({
    String? soId,
    String? servId,
    String? stayId,
    String? userId,
    String? roomId,
    String? userPhoneNo,
    String? orderType,
    double? soTotal,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? serviceName,
    String? hotelName,
  }) {
    return ServiceOrder(
      soId: soId ?? this.soId,
      servId: servId ?? this.servId,
      stayId: stayId ?? this.stayId,
      userId: userId ?? this.userId,
      roomId: roomId ?? this.roomId,
      userPhoneNo: userPhoneNo ?? this.userPhoneNo,
      orderType: orderType ?? this.orderType,
      soTotal: soTotal ?? this.soTotal,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      serviceName: serviceName ?? this.serviceName,
      hotelName: hotelName ?? this.hotelName,
    );
  }
}

class ServiceOrderItem {
  final String soiId;
  final String? soId;
  final String? servId;
  final String? itemName;
  final double? itemSp;
  final int? qty;
  final double? cost;
  final String? status;

  ServiceOrderItem({
    required this.soiId,
    this.soId,
    this.servId,
    this.itemName,
    this.itemSp,
    this.qty,
    this.cost,
    this.status,
  });

  factory ServiceOrderItem.fromJson(Map<String, dynamic> json) {
    return ServiceOrderItem(
      soiId: json['soi_id'] as String,
      soId: json['so_id'] as String?,
      servId: json['serv_id'] as String?,
      itemName: json['item_name'] as String?,
      itemSp: json['item_sp'] != null
          ? double.tryParse(json['item_sp'].toString())
          : null,
      qty: json['qty'] as int?,
      cost: json['cost'] != null
          ? double.tryParse(json['cost'].toString())
          : null,
      status: json['status'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'so_id': soId,
    'serv_id': servId,
    'item_name': itemName,
    'item_sp': itemSp,
    'qty': qty,
    'cost': cost,
    'status': status,
  };
}
