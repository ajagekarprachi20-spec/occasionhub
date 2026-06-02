import 'package:flutter/material.dart';
import '../models/post_model.dart';

class PhotographyPostCard extends StatelessWidget {
  final PostModel post;
  final VoidCallback onToggleLike;
  final VoidCallback onOpenMedia;
  final bool canLike;

  const PhotographyPostCard({
    super.key,
    required this.post,
    required this.onToggleLike,
    required this.onOpenMedia,
    this.canLike = true,
  });

  @override
  Widget build(BuildContext context) {
    final isVideo = post.mediaType.toLowerCase() == 'video';

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(16)),
            onTap: onOpenMedia,
            child: Stack(
              alignment: Alignment.center,
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(16)),
                  child: isVideo
                      ? Container(
                          height: 220,
                          width: double.infinity,
                          color: Colors.black87,
                          child: const Icon(
                            Icons.play_circle_fill_rounded,
                            size: 72,
                            color: Colors.white,
                          ),
                        )
                      : Image.network(
                          post.mediaUrl,
                          height: 220,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            height: 220,
                            color: Colors.grey.shade200,
                            alignment: Alignment.center,
                            child: const Icon(Icons.image_not_supported),
                          ),
                        ),
                ),
                if (isVideo)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Tap to watch video',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    post.caption.isEmpty ? 'Vendor post' : post.caption,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  onPressed: canLike ? onToggleLike : null,
                  icon: Icon(
                    post.isLiked ? Icons.favorite : Icons.favorite_border,
                    color: post.isLiked ? Colors.red : Colors.grey.shade700,
                  ),
                ),
                Text('${post.likesCount}'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
