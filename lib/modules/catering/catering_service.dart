import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:supabase_flutter/supabase_flutter.dart';

class CateringService {
  final SupabaseClient supabase = Supabase.instance.client;

  fb.User? get user => fb.FirebaseAuth.instance.currentUser;

  Future<String> fetchRole() async {
    final currentUser = user;
    if (currentUser == null) {
      return 'user';
    }

    final data = await supabase
        .from('users')
        .select('role')
        .eq('id', currentUser.uid)
        .maybeSingle();

    return (data?['role'] ?? 'user').toString();
  }

  Future<String> uploadMedia(String path) async {
    final file = File(path);
    final ext = path.split('.').last;
    final fileName =
        '${DateTime.now().millisecondsSinceEpoch}_${user?.uid ?? "guest"}.$ext';

    await supabase.storage.from('photography-media').upload(fileName, file);
    return supabase.storage.from('photography-media').getPublicUrl(fileName);
  }

  Future<List<Map<String, dynamic>>> fetchPackages() async {
    final res = await supabase
        .from('catering_packages')
        .select()
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(res);
  }

  Future<void> addPackage({
    required String name,
    required String eventType,
    required String foodType,
    required int peopleCount,
    required double price,
    required String description,
    String? imageUrl,
  }) async {
    final currentUser = user;
    if (currentUser == null) {
      throw Exception('User not logged in');
    }

    final fullPayload = {
      'vendor_id': currentUser.uid,
      'package_name': name,
      'event_type': eventType,
      'food_type': foodType,
      'people_count': peopleCount,
      'price': price,
      'description': description,
      'image_url': imageUrl ?? '',
      'created_at': DateTime.now().toIso8601String(),
    };

    try {
      await supabase.from('catering_packages').insert(fullPayload);
    } catch (_) {
      await supabase.from('catering_packages').insert({
        'vendor_id': currentUser.uid,
        'package_name': name,
        'event_type': eventType,
        'food_type': foodType,
        'people_count': peopleCount,
        'price': price,
        'created_at': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<void> deletePackage(String id) async {
    await supabase.from('catering_packages').delete().eq('id', id);
  }

  Future<List<Map<String, dynamic>>> fetchMenu({String filterType = 'all'}) async {
    var query = supabase.from('catering_menu').select();
    if (filterType != 'all') {
      query = query.eq('type', filterType);
    }

    final res = await query.order('price');
    return List<Map<String, dynamic>>.from(res);
  }

  Future<void> addMenuItem({
    required String itemName,
    required double price,
    required String type,
    bool isPopular = false,
  }) async {
    final currentUser = user;
    if (currentUser == null) {
      throw Exception('User not logged in');
    }

    try {
      await supabase.from('catering_menu').insert({
        'vendor_id': currentUser.uid,
        'item_name': itemName,
        'price': price,
        'type': type,
        'is_popular': isPopular,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {
      await supabase.from('catering_menu').insert({
        'vendor_id': currentUser.uid,
        'item_name': itemName,
        'price': price,
        'type': type,
      });
    }
  }

  Future<void> deleteMenuItem(String id) async {
    await supabase.from('catering_menu').delete().eq('id', id);
  }

  Future<List<Map<String, dynamic>>> fetchPosts({String? vendorId}) async {
    var query = supabase.from('catering_posts').select();
    if (vendorId != null && vendorId.isNotEmpty) {
      query = query.eq('vendor_id', vendorId);
    }

    final res = await query.order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<void> addPost({
    required String title,
    required String imageUrl,
  }) async {
    final currentUser = user;
    if (currentUser == null) {
      throw Exception('User not logged in');
    }

    try {
      await supabase.from('catering_posts').insert({
        'vendor_id': currentUser.uid,
        'title': title,
        'image_url': imageUrl,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {
      await supabase.from('catering_posts').insert({
        'title': title,
        'image_url': imageUrl,
      });
    }
  }

  Future<void> deletePost(String id) async {
    await supabase.from('catering_posts').delete().eq('id', id);
  }

  Future<List<Map<String, dynamic>>> fetchReviews() async {
    final res = await supabase
        .from('catering_reviews')
        .select()
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(res);
  }

  Future<void> addReview({
    required int rating,
    required String comment,
  }) async {
    final currentUser = user;
    if (currentUser == null) {
      throw Exception('User not logged in');
    }

    final profile = await supabase
        .from('users')
        .select('name')
        .eq('id', currentUser.uid)
        .maybeSingle();

    await supabase.from('catering_reviews').insert({
      'user_id': currentUser.uid,
      'user_name': (profile?['name'] ?? 'Customer').toString(),
      'rating': rating,
      'comment': comment,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> updateReview({
    required dynamic reviewId,
    required int rating,
    required String comment,
  }) async {
    await supabase.from('catering_reviews').update({
      'rating': rating,
      'comment': comment,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', reviewId);
  }

  Future<void> deleteReview(dynamic reviewId) async {
    await supabase.from('catering_reviews').delete().eq('id', reviewId);
  }

  Future<void> createBooking({
    required Map<String, dynamic> package,
    required DateTime date,
    required int guestCount,
  }) async {
    final currentUser = user;
    if (currentUser == null) {
      throw Exception('User not logged in');
    }

    final payload = {
      'package_id': package['id'],
      'package_name': package['package_name'],
      'vendor_id': package['vendor_id'],
      'user_id': currentUser.uid,
      'event_type': package['event_type'],
      'guest_count': guestCount,
      'event_date': date.toIso8601String(),
      'status': 'pending',
      'created_at': DateTime.now().toIso8601String(),
    };

    try {
      await supabase.from('catering_bookings').insert(payload);
    } catch (_) {
      await supabase.from('catering_bookings').insert({
        'event_type': package['event_type'],
        'guest_count': guestCount,
        'event_date': date.toIso8601String(),
        'user_id': currentUser.uid,
        'status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<List<Map<String, dynamic>>> fetchUserBookings() async {
    final currentUser = user;
    if (currentUser == null) {
      return [];
    }

    try {
      final res = await supabase
          .from('catering_bookings')
          .select()
          .eq('user_id', currentUser.uid)
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(res);
    } catch (_) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> fetchVendorBookings({
    String? status,
  }) async {
    final currentUser = user;
    if (currentUser == null) {
      return [];
    }

    try {
      var query = supabase
          .from('catering_bookings')
          .select()
          .eq('vendor_id', currentUser.uid);
      if (status != null && status.isNotEmpty) {
        query = query.eq('status', status);
      }

      final res = await query.order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(res);
    } catch (_) {
      return [];
    }
  }

  Future<void> updateBookingStatus(String id, String status) async {
    await supabase
        .from('catering_bookings')
        .update({'status': status})
        .eq('id', id);
  }
}
