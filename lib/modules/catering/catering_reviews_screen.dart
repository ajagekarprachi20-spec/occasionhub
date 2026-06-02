import 'package:flutter/material.dart';

import 'catering_service_v2.dart';
import 'widgets/catering_ui.dart';

class CateringReviewsScreen extends StatefulWidget {
  const CateringReviewsScreen({super.key});

  @override
  State<CateringReviewsScreen> createState() => _CateringReviewsScreenState();
}

class _CateringReviewsScreenState extends State<CateringReviewsScreen> {
  final CateringServiceV2 service = CateringServiceV2();
  String role = 'user';

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    String fetchedRole = 'user';
    try {
      fetchedRole = await service.fetchRole();
    } catch (_) {}
    if (!mounted) {
      return;
    }
    setState(() => role = fetchedRole);
  }

  Future<void> _openReviewDialog({Map<String, dynamic>? review}) async {
    int rating = review?['rating'] is num
        ? (review!['rating'] as num).toInt()
        : int.tryParse((review?['rating'] ?? '5').toString()) ?? 5;
    final commentController = TextEditingController(
      text: (review?['comment'] ?? '').toString(),
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: CateringPalette.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: Text(
                review == null ? 'Share your experience' : 'Edit your review',
                style: const TextStyle(
                  color: CateringPalette.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int>(
                    value: rating,
                    decoration: const InputDecoration(
                      labelText: 'Rating',
                      border: OutlineInputBorder(),
                    ),
                    items: List.generate(
                      5,
                      (index) => DropdownMenuItem(
                        value: index + 1,
                        child: Text('${index + 1} Star'),
                      ),
                    ),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => rating = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: commentController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Comment',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: CateringPalette.cocoa,
                  ),
                  onPressed: () async {
                    if (commentController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please enter your review comment')),
                      );
                      return;
                    }

                    try {
                      if (review == null) {
                        await service.addReview(
                          rating: rating,
                          comment: commentController.text.trim(),
                        );
                      } else {
                        await service.updateReview(
                          reviewId: review['id'],
                          rating: rating,
                          comment: commentController.text.trim(),
                        );
                      }
                    } catch (error) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Unable to save review: $error')),
                        );
                      }
                      return;
                    }
                    if (context.mounted) {
                      Navigator.pop(context, true);
                    }
                  },
                  child: Text(review == null ? 'Submit' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );

    commentController.dispose();

    if (saved == true && mounted) {
      setState(() {});
    }
  }

  Future<void> _deleteReview(Map<String, dynamic> review) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete review?'),
          content: const Text('This will remove your review permanently.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    await service.deleteReview(review['id']);
    if (mounted) {
      setState(() {});
    }
  }

  Widget _buildStars(int rating, {double size = 18}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        5,
        (index) => Icon(
          index < rating ? Icons.star_rounded : Icons.star_outline_rounded,
          size: size,
          color: const Color(0xFFF3B243),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = service.user?.uid;

    return Scaffold(
      backgroundColor: CateringPalette.canvas,
      appBar: buildCateringAppBar(title: 'Customer Reviews'),
      floatingActionButton: role != 'catering'
          ? FloatingActionButton.extended(
              backgroundColor: CateringPalette.cocoa,
              foregroundColor: Colors.white,
              onPressed: () => _openReviewDialog(),
              icon: const Icon(Icons.rate_review_outlined),
              label: const Text('Add Review'),
            )
          : null,
      body: CateringBackground(
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: service.fetchReviews(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return const CateringEmptyState(
                title: 'Failed to load reviews',
                subtitle: 'Please try again in a moment.',
                icon: Icons.error_outline_rounded,
              );
            }

            final reviews = snapshot.data ?? [];
            if (reviews.isEmpty) {
              return const CateringEmptyState(
                title: 'No reviews yet',
                subtitle: 'Be the first to leave feedback for the catering experience.',
                icon: Icons.reviews_rounded,
              );
            }

            final ratings = reviews
                .map((review) => review['rating'] is num
                    ? (review['rating'] as num).toInt()
                    : int.tryParse((review['rating'] ?? '0').toString()) ?? 0)
                .toList();
            final average =
                ratings.reduce((sum, rating) => sum + rating) / ratings.length;

            return Column(
              children: [
                CateringSurfaceCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'What customers are saying',
                              style: TextStyle(
                                color: CateringPalette.ink,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${average.toStringAsFixed(1)} average rating from ${reviews.length} reviews',
                              style: const TextStyle(
                                color: CateringPalette.muted,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 10),
                            _buildStars(average.round(), size: 22),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: CateringPalette.saffron.withOpacity(0.24),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Center(
                          child: Text(
                            average.toStringAsFixed(1),
                            style: const TextStyle(
                              color: CateringPalette.cocoa,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.only(bottom: 24),
                    itemCount: reviews.length,
                    itemBuilder: (context, index) {
                      final review = reviews[index];
                      final ratingValue = review['rating'] is num
                          ? (review['rating'] as num).toInt()
                          : int.tryParse((review['rating'] ?? '0').toString()) ?? 0;
                      final isOwnReview = review['user_id'] == currentUserId;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: CateringSurfaceCard(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: CateringPalette.saffron.withOpacity(0.24),
                                child: const Icon(
                                  Icons.person_rounded,
                                  color: CateringPalette.cocoa,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            (review['user_name'] ?? 'Anonymous').toString(),
                                            style: const TextStyle(
                                              color: CateringPalette.ink,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        if (isOwnReview)
                                          PopupMenuButton<String>(
                                            onSelected: (value) {
                                              if (value == 'edit') {
                                                _openReviewDialog(review: review);
                                              } else {
                                                _deleteReview(review);
                                              }
                                            },
                                            itemBuilder: (context) => const [
                                              PopupMenuItem(
                                                value: 'edit',
                                                child: Text('Edit Review'),
                                              ),
                                              PopupMenuItem(
                                                value: 'delete',
                                                child: Text('Delete Review'),
                                              ),
                                            ],
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    _buildStars(ratingValue),
                                    const SizedBox(height: 8),
                                    Text(
                                      (review['comment'] ?? '').toString(),
                                      style: const TextStyle(
                                        color: CateringPalette.muted,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
