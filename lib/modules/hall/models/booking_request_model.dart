class BookingRequestModel {
  final String id;
  final String hallId;
  final String hallName;
  final String vendorId;
  final String userId;
  final String userName;
  final String eventDate;
  final String status;

  BookingRequestModel({
    required this.id,
    required this.hallId,
    required this.hallName,
    required this.vendorId,
    required this.userId,
    required this.userName,
    required this.eventDate,
    required this.status,
  });

  factory BookingRequestModel.fromMap(Map<String, dynamic> map, String id) {
    return BookingRequestModel(
      id: id,
      hallId: map['hallId'],
      hallName: map['hallName'],
      vendorId: map['vendorId'],
      userId: map['userId'],
      userName: map['userName'],
      eventDate: map['eventDate'],
      status: map['status'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'hallId': hallId,
      'hallName': hallName,
      'vendorId': vendorId,
      'userId': userId,
      'userName': userName,
      'eventDate': eventDate,
      'status': status,
      'createdAt': DateTime.now(),
    };
  }
}
