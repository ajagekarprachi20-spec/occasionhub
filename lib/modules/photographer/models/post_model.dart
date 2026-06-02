class PostModel {
  final String id;
  final String mediaUrl;
  final String mediaType;
  final String caption;
  final String vendorId;
  final int likesCount;
  final bool isLiked;
  final DateTime? createdAt;

  PostModel({
    required this.id,
    required this.mediaUrl,
    required this.mediaType,
    required this.caption,
    required this.vendorId,
    required this.likesCount,
    required this.isLiked,
    this.createdAt,
  });

  factory PostModel.fromMap(Map<String, dynamic> map) {
    return PostModel(
      id: map['id'].toString(),

      mediaUrl: (map['image_url'] ?? map['media_url'] ?? '').toString(),
      mediaType: (map['media_type'] ?? map['type'] ?? 'image').toString(),

      caption: (map['caption'] ?? '').toString(),
      vendorId: (map['vendor_id'] ?? '').toString(),

      likesCount: map['likes_count'] is num
          ? (map['likes_count'] as num).toInt()
          : 0,

      isLiked: map['is_liked'] == true,

      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
    );
  }
}
