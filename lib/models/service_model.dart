class KitchenItem {
  final String itemId;
  final String? servId;
  final String? propertyId;
  final String? category;
  final String? imageUrl;
  final String? name;
  final double? mrp;
  final double? discount;
  final String? description;
  final int? prepTime;
  final bool? isVeg;
  final bool? inStock;
  final List<dynamic>? addons;
  final String? tag;
  final double? rating;
  int quantity;

  KitchenItem({
    required this.itemId,
    this.servId,
    this.propertyId,
    this.category,
    this.imageUrl,
    this.name,
    this.mrp,
    this.discount,
    this.description,
    this.prepTime,
    this.isVeg,
    this.inStock,
    this.addons,
    this.tag,
    this.rating,
    this.quantity = 0,
  });

  factory KitchenItem.fromJson(Map<String, dynamic> json) {
    return KitchenItem(
      itemId: json['item_id'] as String,
      servId: json['serv_id'] as String?,
      propertyId: json['property_id'] as String?,
      category: json['category'] as String?,
      imageUrl: json['image_url'] as String?,
      name: json['name'] as String?,
      mrp: json['mrp'] != null ? double.tryParse(json['mrp'].toString()) : null,
      discount: json['discount'] != null
          ? double.tryParse(json['discount'].toString())
          : null,
      description: json['description'] as String?,
      prepTime: json['prep_time'] as int?,
      isVeg: json['is_veg'] as bool?,
      inStock: json['in_stock'] as bool?,
      addons: json['addons'] as List<dynamic>?,
      tag: json['tag'] as String?,
      rating: json['rating'] != null
          ? double.tryParse(json['rating'].toString())
          : null,
    );
  }

  double get effectivePrice {
    if (mrp == null) return 0;
    if (discount != null && discount! > 0) {
      return mrp! - (mrp! * discount! / 100);
    }
    return mrp!;
  }

  String get displayName => name ?? 'Item';
}

class LaundryItem {
  final String itemId;
  final String? servId;
  final String? propertyId;
  final String? typeOfService;
  final int? expectedTat;
  final bool? isExpressAvailable;
  final double? expPrice;
  final int? expTat;
  final String? name;
  final double? price;
  final double? discount;
  int quantity;
  bool isExpress;

  LaundryItem({
    required this.itemId,
    this.servId,
    this.propertyId,
    this.typeOfService,
    this.expectedTat,
    this.isExpressAvailable,
    this.expPrice,
    this.expTat,
    this.name,
    this.price,
    this.discount,
    this.quantity = 0,
    this.isExpress = false,
  });

  factory LaundryItem.fromJson(Map<String, dynamic> json) {
    return LaundryItem(
      itemId: json['item_id'] as String,
      servId: json['serv_id'] as String?,
      propertyId: json['property_id'] as String?,
      typeOfService: json['type_of_service'] as String?,
      expectedTat: json['expected_tat'] as int?,
      isExpressAvailable: json['is_express_available'] as bool?,
      expPrice: json['exp_price'] != null
          ? double.tryParse(json['exp_price'].toString())
          : null,
      expTat: json['exp_tat'] as int?,
      name: json['name'] as String?,
      price: json['price'] != null
          ? double.tryParse(json['price'].toString())
          : null,
      discount: json['discount'] != null
          ? double.tryParse(json['discount'].toString())
          : null,
    );
  }

  double get effectivePrice {
    if (isExpress && expPrice != null) return expPrice!;
    if (price == null) return 0;
    if (discount != null && discount! > 0) {
      return price! - (price! * discount! / 100);
    }
    return price!;
  }

  String get displayName => name ?? 'Item';
  String get turnaroundDisplay {
    if (isExpress && expTat != null) return '$expTat hrs (Express)';
    if (expectedTat != null) return '$expectedTat hrs';
    return 'Standard';
  }
}

class RoomKeepingItem {
  final String itemId;
  final String? servId;
  final String? propertyId;
  final String? name;
  final String? imageUrl;
  final String? description;
  final double? mrp;
  final double? discount;
  final int? freeUnitCnt;
  int quantity;

  RoomKeepingItem({
    required this.itemId,
    this.servId,
    this.propertyId,
    this.name,
    this.imageUrl,
    this.description,
    this.mrp,
    this.discount,
    this.freeUnitCnt,
    this.quantity = 0,
  });

  factory RoomKeepingItem.fromJson(Map<String, dynamic> json) {
    return RoomKeepingItem(
      itemId: json['item_id'] as String,
      servId: json['serv_id'] as String?,
      propertyId: json['property_id'] as String?,
      name: json['name'] as String?,
      imageUrl: json['image_url'] as String?,
      description: json['description'] as String?,
      mrp: json['mrp'] != null ? double.tryParse(json['mrp'].toString()) : null,
      discount: json['discount'] != null
          ? double.tryParse(json['discount'].toString())
          : null,
      freeUnitCnt: json['free_unit_cnt'] as int?,
    );
  }

  double get effectivePrice {
    if (mrp == null) return 0;
    if (discount != null && discount! > 0) {
      return mrp! - (mrp! * discount! / 100);
    }
    return mrp!;
  }

  bool get isFree => freeUnitCnt != null && freeUnitCnt! > 0;
  String get displayName => name ?? 'Item';
}
