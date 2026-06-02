import 'package:flutter/material.dart';
import '../services/photography_service.dart';

class PostCard extends StatefulWidget {
  final Map data;

  const PostCard(this.data, {super.key});

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  final service = PhotographyService();

  late bool isLiked;
  late int likes;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    isLiked = widget.data['is_liked'] ?? false;
    likes = widget.data['likes_count'] ?? 0;
  }

  Future<void> toggleLike() async {
    if (isLoading) return;

    setState(() => isLoading = true);

    try {
      final success = await service.toggleLike(
        widget.data['id'],
        isLiked: isLiked, // ✅ FIXED HERE
      );

      if (success) {
        setState(() {
          isLiked = !isLiked;
          likes += isLiked ? 1 : -1;
        });
      } else {
        debugPrint("Like failed from backend");
      }
    } catch (e) {
      debugPrint("Like error: $e");
    }

    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius:
            const BorderRadius.vertical(top: Radius.circular(15)),
            child: Image.network(
              widget.data['media_url'] ?? '',
              height: 220,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
              const Icon(Icons.broken_image, size: 100),
            ),
          ),
          ListTile(
            title: Text(widget.data['caption'] ?? ""),
            subtitle: Text("$likes likes"),
            trailing: IconButton(
              icon: Icon(
                isLiked ? Icons.favorite : Icons.favorite_border,
                color: Colors.red,
              ),
              onPressed: isLoading ? null : toggleLike,
            ),
          ),
        ],
      ),
    );
  }
}