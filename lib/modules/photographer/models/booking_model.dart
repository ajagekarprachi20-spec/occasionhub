class BookingModel {
  final String id;
  final String status;
  final DateTime? date;
  final String photographyTitle;
  final String vendorId;
  final String userId;

  BookingModel({
    required this.id,
    required this.status,
    required this.date,
    required this.photographyTitle,
    required this.vendorId,
    required this.userId,
  });

  factory BookingModel.fromMap(Map<String, dynamic> map) {
    return BookingModel(
      id: map['id'].toString(),
      status: (map['status'] ?? 'pending').toString(),
      date: map['event_date'] != null
          ? DateTime.tryParse(map['event_date'].toString())
          : null,
      photographyTitle: (map['photography_title'] ?? '').toString(),
      vendorId: (map['vendor_id'] ?? '').toString(),
      userId: (map['user_id'] ?? '').toString(),
    );
  }
}
