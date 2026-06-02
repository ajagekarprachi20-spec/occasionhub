class HallRequestModel {
  final String id;
  final String hallId;
  final String vendorUid;
  final String userUid;
  final String status;
  final String eventDate;

  HallRequestModel({
    required this.id,
    required this.hallId,
    required this.vendorUid,
    required this.userUid,
    required this.status,
    required this.eventDate,
  });

  factory HallRequestModel.fromMap(Map<String, dynamic> map) {
    return HallRequestModel(
      id: map['id'],
      hallId: map['hall_id'],
      vendorUid: map['vendor_uid'],
      userUid: map['user_uid'],
      status: map['status'],
      eventDate: map['event_date'],
    );
  }
}
