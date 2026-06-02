class PhotographyModel {
  final String id;
  final String title;
  final String type;
  final double price;
  final String description;
  final String imageUrl;
  final String vendorId;
  final DateTime? createdAt;

  PhotographyModel({
    required this.id,
    required this.title,
    required this.type,
    required this.price,
    required this.description,
    required this.imageUrl,
    required this.vendorId,
    this.createdAt,
  });

  factory PhotographyModel.fromMap(Map<String, dynamic> map) {
    return PhotographyModel(
      id: map['id'].toString(),
      title: (map['title'] ?? '').toString(),
      type: (map['type'] ?? '').toString(),
      price: double.tryParse(map['price'].toString()) ?? 0.0,
      description: (map['description'] ?? '').toString(),
      imageUrl: (map['image_url'] ?? '').toString(),
      vendorId: (map['vendor_id'] ?? '').toString(),
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
    );
  }
}
