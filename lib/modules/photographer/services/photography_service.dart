import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;

import '../../../services/user_profile_service.dart';
import '../models/booking_model.dart';
import '../models/photography_model.dart';
import '../models/post_model.dart';

class PhotographyService {
  PhotographyService({
    SupabaseClient? client,
    UserProfileService? profileService,
  })  : supabase = client ?? Supabase.instance.client,
        _profileService = profileService ?? UserProfileService();

  final SupabaseClient supabase;
  final UserProfileService _profileService;

  fb.User? get user => fb.FirebaseAuth.instance.currentUser;

  /// =========================================
  /// 🔹 FILE UPLOAD
  /// =========================================
  Future<String> uploadFile({
    required String path,
    required String bucket,
  }) async {
    final file = File(path);
    final ext = path.split('.').last;

    final fileName =
        "${DateTime.now().millisecondsSinceEpoch}_${user?.uid ?? "guest"}.$ext";

    await supabase.storage.from(bucket).upload(fileName, file);

    return supabase.storage.from(bucket).getPublicUrl(fileName);
  }

  Future<String> uploadPhotographyImage(String path) async {
    return uploadFile(path: path, bucket: 'photography-media');
  }

  Future<String> uploadPostMedia(String path) async {
    return uploadFile(path: path, bucket: 'photography-media');
  }

  /// =========================================
  /// 🔹 ADD PACKAGE
  /// =========================================
  Future<void> addPhotographyPackage({
    required String title,
    required String type,
    required double price,
    required String description,
    required String imageUrl,
  }) async {
    if (user == null) throw Exception("User not logged in");

    await supabase.from('photographs').insert({
      'title': title,
      'type': type,
      'price': price,
      'description': description,
      'image_url': imageUrl,
      'vendor_id': user!.uid,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// =========================================
  /// 🔹 FETCH PACKAGES
  /// =========================================
  Future<List<PhotographyModel>> fetchPhotographyPackages() async {
    final res = await supabase
        .from('photographs')
        .select()
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(res)
        .map((e) => PhotographyModel.fromMap(e))
        .toList();
  }

  /// =========================================
  /// 🔹 ADD POST
  /// =========================================
  Future<void> addPost({
    required String url,
    required String type,
    String? caption,
  }) async {
    if (user == null) throw Exception("User not logged in");

    await supabase.from('photography_posts').insert({
      'vendor_id': user!.uid,
      'media_url': url, // ✅ FIXED (was image_url mismatch)
      'media_type': type,
      'caption': caption,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// =========================================
  /// 🔹 FETCH POSTS
  /// =========================================
  Future<List<PostModel>> fetchPosts({String? vendorId}) async {
    final res = await supabase
        .from('photography_posts')
        .select()
        .order('created_at', ascending: false);

    List<Map<String, dynamic>> posts =
    List<Map<String, dynamic>>.from(res);

    if (vendorId != null && vendorId.isNotEmpty) {
      posts = posts.where((p) => p['vendor_id'] == vendorId).toList();
    }

    if (posts.isEmpty) return [];

    final postIds = posts.map((p) => p['id']).toList();

    final likesRes = await supabase
        .from('photography_likes') // ✅ FIXED table name
        .select()
        .inFilter('post_id', postIds);

    final likesList = List<Map<String, dynamic>>.from(likesRes);

    final currentUserId = user?.uid;

    Map<String, List<Map<String, dynamic>>> likesMap = {};

    for (var like in likesList) {
      final postId = like['post_id'];
      likesMap.putIfAbsent(postId, () => []).add(like);
    }

    return posts.map((post) {
      final likes = likesMap[post['id']] ?? [];

      post['likes_count'] = likes.length;
      post['is_liked'] =
          likes.any((l) => l['user_id'] == currentUserId);

      return PostModel.fromMap(post);
    }).toList();
  }

  /// =========================================
  /// 🔹 LIKE / UNLIKE (FINAL FIX)
  /// =========================================
  Future<bool> toggleLike(String postId, {required bool isLiked}) async {
    final currentUser = user;

    if (currentUser == null) return false;

    try {
      if (isLiked) {
        await supabase
            .from('photography_likes')
            .delete()
            .eq('post_id', postId)
            .eq('user_id', currentUser.uid);
      } else {
        await supabase.from('photography_likes').insert({
          'post_id': postId,
          'user_id': currentUser.uid,
        });
      }

      return true;
    } catch (e) {
      print("toggleLike error: $e");
      return false;
    }
  }

  /// =========================================
  /// 🔹 BOOKING REQUEST
  /// =========================================
  Future<void> sendBookingRequest({
    required String photographyId,
    required String vendorId,
    required DateTime date,
  }) async {
    final currentUser = user;
    if (currentUser == null) throw Exception("User not logged in");

    await _profileService.resolveProfile(
      currentUser,
      createIfMissing: true,
    );

    if (await isDateUnavailable(vendorId: vendorId, date: date)) {
      throw Exception(
        "This date is already approved for this photographer. Please choose another date.",
      );
    }

    await supabase.from('photography_requests').insert({
      'photography_id': photographyId,
      'vendor_id': vendorId,
      'user_id': currentUser.uid,
      'event_date': date.toIso8601String(),
      'status': 'pending',
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<Set<DateTime>> fetchUnavailableDates({
    required String vendorId,
  }) async {
    if (vendorId.trim().isEmpty) {
      return {};
    }

    try {
      final response = await supabase
          .from('photography_requests')
          .select('event_date')
          .eq('vendor_id', vendorId)
          .eq('status', 'approved');

      return List<Map<String, dynamic>>.from(response as List)
          .map(
            (item) => _dateOnly(
              DateTime.tryParse((item['event_date'] ?? '').toString()),
            ),
          )
          .whereType<DateTime>()
          .toSet();
    } catch (_) {
      return {};
    }
  }

  Future<bool> isDateUnavailable({
    required String vendorId,
    required DateTime date,
    String? ignoreRequestId,
  }) async {
    if (vendorId.trim().isEmpty) {
      return false;
    }

    try {
      final response = await supabase
          .from('photography_requests')
          .select('id,event_date')
          .eq('vendor_id', vendorId)
          .eq('status', 'approved');

      final selectedDate = _dateOnly(date);
      return List<Map<String, dynamic>>.from(response as List).any((request) {
        if (ignoreRequestId != null &&
            request['id']?.toString() == ignoreRequestId) {
          return false;
        }

        final bookedDate = _dateOnly(
          DateTime.tryParse((request['event_date'] ?? '').toString()),
        );
        return bookedDate == selectedDate;
      });
    } catch (_) {
      return false;
    }
  }

  /// =========================================
  /// 🔹 USER BOOKINGS
  /// =========================================
  Future<List<BookingModel>> fetchUserBookings() async {
    if (user == null) throw Exception("User not logged in");

    final res = await supabase
        .from('photography_requests')
        .select()
        .eq('user_id', user!.uid);

    List<Map<String, dynamic>> list =
    List<Map<String, dynamic>>.from(res);

    List<BookingModel> bookings = [];

    for (var item in list) {
      final p = await supabase
          .from('photographs')
          .select('title')
          .eq('id', item['photography_id'])
          .maybeSingle();

      item['photography_title'] = p?['title'] ?? "Package";

      bookings.add(BookingModel.fromMap(item));
    }

    bookings.sort((a, b) {
      final aDate = a.date ?? DateTime(2000);
      final bDate = b.date ?? DateTime(2000);
      return bDate.compareTo(aDate);
    });

    return bookings;
  }

  /// =========================================
  /// 🔹 VENDOR REQUESTS
  /// =========================================
  Future<List<BookingModel>> fetchVendorRequests({String? status}) async {
    if (user == null) throw Exception("User not logged in");

    var query = supabase
        .from('photography_requests')
        .select()
        .eq('vendor_id', user!.uid);

    if (status != null && status.isNotEmpty) {
      query = query.eq('status', status);
    }

    final res = await query.order('created_at', ascending: false);

    List<Map<String, dynamic>> list =
    List<Map<String, dynamic>>.from(res);

    List<BookingModel> bookings = [];

    for (var item in list) {
      final p = await supabase
          .from('photographs')
          .select('title')
          .eq('id', item['photography_id'])
          .maybeSingle();

      item['photography_title'] = p?['title'] ?? "Package";

      bookings.add(BookingModel.fromMap(item));
    }

    return bookings;
  }

  /// =========================================
  /// 🔹 UPDATE STATUS
  /// =========================================
  Future<void> updateBookingStatus(String id, String status) async {
    if (status == 'approved') {
      final request = await supabase
          .from('photography_requests')
          .select('vendor_id,event_date')
          .eq('id', id)
          .maybeSingle();

      final vendorId = (request?['vendor_id'] ?? '').toString();
      final eventDate =
          DateTime.tryParse((request?['event_date'] ?? '').toString());

      if (eventDate != null &&
          await isDateUnavailable(
            vendorId: vendorId,
            date: eventDate,
            ignoreRequestId: id,
          )) {
        throw Exception(
          "Another approved photography booking already exists for this date.",
        );
      }
    }

    await supabase
        .from('photography_requests')
        .update({'status': status})
        .eq('id', id);
  }

  DateTime? _dateOnly(DateTime? value) {
    if (value == null) {
      return null;
    }
    return DateTime(value.year, value.month, value.day);
  }
}
