class HotelProperty {
  final String propertyId;
  final String? divisionId;
  final String? name;
  final String? email;
  final String? webUrl;
  final String? logoUrl;
  final bool? isActive;
  final String? propertyType;
  final String? contactNumber;
  final String? addressLn1;
  final String? city;
  final String? state;
  final String? pincode;
  final double? latitude;
  final double? longitude;
  final String? defaultCurrency;
  final DateTime? createdAt;

  HotelProperty({
    required this.propertyId,
    this.divisionId,
    this.name,
    this.email,
    this.webUrl,
    this.logoUrl,
    this.isActive,
    this.propertyType,
    this.contactNumber,
    this.addressLn1,
    this.city,
    this.state,
    this.pincode,
    this.latitude,
    this.longitude,
    this.defaultCurrency,
    this.createdAt,
  });

  factory HotelProperty.fromJson(Map<String, dynamic> json) {
    return HotelProperty(
      propertyId: json['property_id'] as String,
      divisionId: json['division_id'] as String?,
      name: json['name'] as String?,
      email: json['email'] as String?,
      webUrl: json['web_url'] as String?,
      logoUrl: json['logo_url'] as String?,
      isActive: json['is_active'] as bool?,
      propertyType: json['property_type'] as String?,
      contactNumber: json['contact_number'] as String?,
      addressLn1: json['address_ln1'] as String?,
      city: json['city'] as String?,
      state: json['state'] as String?,
      pincode: json['pincode'] as String?,
      latitude: json['latitude'] != null
          ? double.tryParse(json['latitude'].toString())
          : null,
      longitude: json['longitude'] != null
          ? double.tryParse(json['longitude'].toString())
          : null,
      defaultCurrency: json['default_currency'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'property_id': propertyId,
    'division_id': divisionId,
    'name': name,
    'email': email,
    'web_url': webUrl,
    'logo_url': logoUrl,
    'is_active': isActive,
    'property_type': propertyType,
    'contact_number': contactNumber,
    'address_ln1': addressLn1,
    'city': city,
    'state': state,
    'pincode': pincode,
    'latitude': latitude,
    'longitude': longitude,
    'default_currency': defaultCurrency,
  };

  String get displayName => name ?? 'Unknown Hotel';
  String get displayCity => city ?? 'Unknown City';
  String get displayAddress => [
    addressLn1,
    city,
    state,
  ].where((e) => e != null && e.isNotEmpty).join(', ');
  String get currency => defaultCurrency ?? 'INR';
}

class ServiceModel {
  final String servId;
  final String? name;
  final String? type;

  ServiceModel({required this.servId, this.name, this.type});

  factory ServiceModel.fromJson(Map<String, dynamic> json) {
    return ServiceModel(
      servId: json['serv_id'] as String,
      name: json['name'] as String?,
      type: json['type'] as String?,
    );
  }

  String get displayName => name ?? 'Service';
  String get iconName {
    final t = (type ?? name ?? '').toLowerCase();
    if (t.contains('kitchen') ||
        t.contains('food') ||
        t.contains('room service')) {
      return 'room_service';
    }
    if (t.contains('laundry')) return 'local_laundry_service';
    if (t.contains('keep') || t.contains('house') || t.contains('clean')) {
      return 'cleaning_services';
    }
    if (t.contains('restaurant')) return 'restaurant_menu';
    if (t.contains('spa')) return 'spa';
    if (t.contains('gym') || t.contains('fitness')) return 'fitness_center';
    return 'room_service';
  }

  String get routeName {
    final t = (type ?? name ?? '').toLowerCase();
    if (t.contains('kitchen') ||
        t.contains('food') ||
        t.contains('room service')) {
      return '/kitchen-service-screen';
    }
    if (t.contains('laundry')) return '/laundry-service-screen';
    if (t.contains('keep') || t.contains('house') || t.contains('clean')) {
      return '/room-keeping-screen';
    }
    return '/kitchen-service-screen';
  }

  String get description {
    final t = (type ?? name ?? '').toLowerCase();
    if (t.contains('kitchen') ||
        t.contains('food') ||
        t.contains('room service')) {
      return 'Gourmet dining delivered to your room';
    }
    if (t.contains('laundry')) return 'Express & standard laundry care';
    if (t.contains('keep') || t.contains('house') || t.contains('clean')) {
      return 'Room cleaning & extra amenities';
    }
    return 'Premium hotel service';
  }
}
