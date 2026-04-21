class Invoice {
  final String invoiceId;
  final String? soId;
  final String? stayId;
  final double? totalAmount;
  final String? paymentStatus;
  final String? paymentMethod;
  final DateTime? createdAt;
  final String? orderStatus;

  Invoice({
    required this.invoiceId,
    this.soId,
    this.stayId,
    this.totalAmount,
    this.paymentStatus,
    this.paymentMethod,
    this.createdAt,
    this.orderStatus,
  });

  factory Invoice.fromJson(Map<String, dynamic> json) {
    return Invoice(
      invoiceId: json['invoice_id'] as String,
      soId: json['so_id'] as String?,
      stayId: json['stay_id'] as String?,
      totalAmount: json['total_amount'] != null
          ? double.tryParse(json['total_amount'].toString())
          : null,
      paymentStatus: json['payment_status'] as String?,
      paymentMethod: json['payment_method'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      orderStatus: json['service_orders'] != null
          ? (json['service_orders'] as Map<String, dynamic>)['status']
                as String?
          : null,
    );
  }

  bool get isPaid => paymentStatus == 'paid';
  String get shortId => invoiceId.length > 8
      ? 'INV-${invoiceId.substring(0, 8).toUpperCase()}'
      : 'INV-$invoiceId';
  String get shortOrderRef => soId != null && soId!.length > 8
      ? '#${soId!.substring(0, 8).toUpperCase()}'
      : '#${soId ?? ""}';
}

class UserModel {
  final String userId;
  final String? name;
  final String? mobileNo;
  final String? email;
  final String? dob;
  final String? gender;
  final String? role;
  final String? addressLine1;
  final String? city;
  final String? state;
  final String? pincode;
  final String? profileUrl;

  UserModel({
    required this.userId,
    this.name,
    this.mobileNo,
    this.email,
    this.dob,
    this.gender,
    this.role,
    this.addressLine1,
    this.city,
    this.state,
    this.pincode,
    this.profileUrl,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      userId: json['user_id'] as String,
      name: json['name'] as String?,
      mobileNo: json['mobile_no'] as String?,
      email: json['email'] as String?,
      dob: json['dob'] as String?,
      gender: json['gender'] as String?,
      role: json['role'] as String?,
      addressLine1: json['address_line_1'] as String?,
      city: json['city'] as String?,
      state: json['state'] as String?,
      pincode: json['pincode'] as String?,
      profileUrl: json['profile_url'] as String?,
    );
  }

  String get displayName => name ?? 'Guest';
  String get initials {
    if (name == null || name!.isEmpty) return 'G';
    final parts = name!.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return name![0].toUpperCase();
  }
}
