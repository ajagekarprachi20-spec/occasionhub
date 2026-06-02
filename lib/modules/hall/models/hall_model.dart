class HallModel {
  const HallModel({
    required this.id,
    required this.name,
    required this.description,
    required this.location,
    required this.capacity,
    required this.price,
    required this.imageUrl,
    required this.vendorUid,
  });

  final String id;
  final String name;
  final String description;
  final String location;
  final int capacity;
  final double price;
  final String imageUrl;
  final String vendorUid;

  factory HallModel.fromJson(Map<String, dynamic> json) {
    final capacityValue = json['capacity'];
    final priceValue = json['price'];

    return HallModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      location: (json['location'] ?? '').toString(),
      capacity: capacityValue is num
          ? capacityValue.toInt()
          : int.tryParse(capacityValue?.toString() ?? '') ?? 0,
      price: priceValue is num
          ? priceValue.toDouble()
          : double.tryParse(priceValue?.toString() ?? '') ?? 0,
      imageUrl: (json['image_url'] ?? '').toString(),
      vendorUid: (json['vendor_uid'] ?? '').toString(),
    );
  }
}
