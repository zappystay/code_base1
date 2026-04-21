/// Represents a pre-checkin request made by a user for an upcoming stay.
class PreCheckinRequest {
  final String requestId;
  final String userId;
  final String propertyId;
  final String stayId;
  final String? roomId;
  final PreCheckinStatus status;
  final DateTime reqCreatedat;
  final DateTime reqUpdatedat;

  PreCheckinRequest({
    required this.requestId,
    required this.userId,
    required this.propertyId,
    required this.stayId,
    this.roomId,
    required this.status,
    required this.reqCreatedat,
    required this.reqUpdatedat,
  });

  factory PreCheckinRequest.fromJson(Map<String, dynamic> json) {
    return PreCheckinRequest(
      requestId: json['request_id'] as String,
      userId: json['user_id'] as String,
      propertyId: json['property_id'] as String,
      stayId: json['stay_id'] as String,
      roomId: json['room_id'] as String?,
      status: PreCheckinStatus.fromString(
        json['status'] as String? ?? 'requested',
      ),
      reqCreatedat: json['req_createdat'] != null
          ? DateTime.tryParse(json['req_createdat'].toString()) ??
                DateTime.now()
          : DateTime.now(),
      reqUpdatedat: json['req_updatedat'] != null
          ? DateTime.tryParse(json['req_updatedat'].toString()) ??
                DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'request_id': requestId,
    'user_id': userId,
    'property_id': propertyId,
    'stay_id': stayId,
    'room_id': roomId,
    'status': status.value,
    'req_createdat': reqCreatedat.toIso8601String(),
    'req_updatedat': reqUpdatedat.toIso8601String(),
  };

  bool get isRequested => status == PreCheckinStatus.requested;
  bool get isAccepted => status == PreCheckinStatus.accepted;
  bool get isCheckedIn => status == PreCheckinStatus.checkedIn;

  /// Returns true if the user can place orders (accepted or checked_in)
  bool get canPlaceOrders =>
      status == PreCheckinStatus.accepted ||
      status == PreCheckinStatus.checkedIn;
}

enum PreCheckinStatus {
  requested,
  accepted,
  checkedIn;

  static PreCheckinStatus fromString(String value) {
    switch (value) {
      case 'accepted':
        return PreCheckinStatus.accepted;
      case 'checked_in':
        return PreCheckinStatus.checkedIn;
      case 'requested':
      default:
        return PreCheckinStatus.requested;
    }
  }

  String get value {
    switch (this) {
      case PreCheckinStatus.requested:
        return 'requested';
      case PreCheckinStatus.accepted:
        return 'accepted';
      case PreCheckinStatus.checkedIn:
        return 'checked_in';
    }
  }

  String get displayLabel {
    switch (this) {
      case PreCheckinStatus.requested:
        return 'Waiting for Approval';
      case PreCheckinStatus.accepted:
        return 'Pre-Checkin Approved';
      case PreCheckinStatus.checkedIn:
        return 'Checked In';
    }
  }
}
