class DecorationModel {
  final String id;
  final String name;
  final String theme;
  final String type;
  final double price;
  final String imageUrl;
  final String vendorUid;

  DecorationModel({
    required this.id,
    required this.name,
    required this.theme,
    required this.type,
    required this.price,
    required this.imageUrl,
    required this.vendorUid,
  });

  factory DecorationModel.fromJson(Map<String, dynamic> json) {
    return DecorationModel(
      id: json['id'],
      name: json['name'],
      theme: json['theme'],
      type: json['type'],
      price: (json['price'] as num).toDouble(),
      imageUrl: json['image_url'],
      vendorUid: json['vendor_uid'],
    );
  }
}