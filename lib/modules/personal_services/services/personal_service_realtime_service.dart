import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../photographer/models/booking_model.dart';
import '../../photographer/models/photography_model.dart';
import '../../photographer/models/post_model.dart';

class PersonalServiceRealtimeService {
  final String serviceKey;
  final SupabaseClient supabase = Supabase.instance.client;

  PersonalServiceRealtimeService(this.serviceKey);

  fb.User? get user => fb.FirebaseAuth.instance.currentUser;

  String get _packageTable => '${serviceKey}_packages';
  String get _postTable => '${serviceKey}_posts';
  String get _bookingTable => '${serviceKey}_bookings';
  String get _likeTable => '${serviceKey}_likes';
  String get _bucket => 'photography-media';

  Future<String> uploadFile({
    required String path,
    required String bucket,
  }) async {
    final file = File(path);
    final ext = path.split('.').last;
    final fileName =
        '${DateTime.now().millisecondsSinceEpoch}_${user?.uid ?? "guest"}.$ext';

    await supabase.storage.from(bucket).upload(fileName, file);
    return supabase.storage.from(bucket).getPublicUrl(fileName);
  }

  Future<String> uploadPackageImage(String path) async {
    return uploadFile(path: path, bucket: _bucket);
  }

  Future<String> uploadPostMedia(String path) async {
    return uploadFile(path: path, bucket: _bucket);
  }

  Future<void> addPackage({
    required String title,
    required String type,
    required double price,
    required String description,
    required String imageUrl,
  }) async {
    if (user == null) {
      throw Exception('User not logged in');
    }

    final fullPayload = {
      'title': title,
      'type': type,
      'price': price,
      'description': description,
      'image_url': imageUrl,
      'vendor_id': user!.uid,
      'created_at': DateTime.now().toIso8601String(),
    };

    try {
      await supabase.from(_packageTable).insert(fullPayload);
    } catch (_) {
      await supabase.from(_packageTable).insert({
        'title': title,
        'price': price,
        'vendor_id': user!.uid,
        'created_at': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<List<PhotographyModel>> fetchPackages() async {
    try {
      final res = await supabase
          .from(_packageTable)
          .select()
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(res)
          .map((e) => PhotographyModel.fromMap(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> addPost({
    required String url,
    required String type,
    String? caption,
  }) async {
    if (user == null) {
      throw Exception('User not logged in');
    }

    await supabase.from(_postTable).insert({
      'vendor_id': user!.uid,
      'image_url': url,
      'media_type': type,
      'caption': caption,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<PostModel>> fetchPosts({String? vendorId}) async {
    try {
      final res = await supabase
          .from(_postTable)
          .select()
          .order('created_at', ascending: false);

      var posts = List<Map<String, dynamic>>.from(res);
      if (vendorId != null && vendorId.isNotEmpty) {
        posts = posts.where((p) => p['vendor_id'] == vendorId).toList();
      }

      if (posts.isEmpty) {
        return [];
      }

      final currentUserId = user?.uid;
      final postIds = posts.map((p) => p['id']).toList();

      try {
        final likesRes = await supabase
            .from(_likeTable)
            .select()
            .inFilter('post_id', postIds);

        final likesList = List<Map<String, dynamic>>.from(likesRes);
        final likesMap = <String, List<Map<String, dynamic>>>{};

        for (final like in likesList) {
          final postId = like['post_id'].toString();
          likesMap.putIfAbsent(postId, () => []).add(like);
        }

        return posts.map((post) {
          final likes = likesMap[post['id'].toString()] ?? [];
          post['likes_count'] = likes.length;
          post['is_liked'] = likes.any((l) => l['user_id'] == currentUserId);
          return PostModel.fromMap(post);
        }).toList();
      } catch (_) {
        return posts.map((post) {
          post['likes_count'] = 0;
          post['is_liked'] = false;
          return PostModel.fromMap(post);
        }).toList();
      }
    } catch (_) {
      return [];
    }
  }

  Future<void> toggleLike(String postId, {required bool isLiked}) async {
    if (user == null) {
      throw Exception('User not logged in');
    }

    if (isLiked) {
      await supabase
          .from(_likeTable)
          .delete()
          .eq('post_id', postId)
          .eq('user_id', user!.uid);
    } else {
      await supabase.from(_likeTable).insert({
        'post_id': postId,
        'user_id': user!.uid,
      });
    }
  }

  Future<void> sendBookingRequest({
    required String packageId,
    required String vendorId,
    required DateTime date,
  }) async {
    if (user == null) {
      throw Exception('User not logged in');
    }

    if (await isDateUnavailable(vendorId: vendorId, date: date)) {
      throw Exception(
        'This date is already approved for this vendor. Please choose another date.',
      );
    }

    try {
      await supabase.from(_bookingTable).insert({
        'package_id': packageId,
        'vendor_id': vendorId,
        'user_id': user!.uid,
        'event_date': date.toIso8601String(),
        'status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {
      await supabase.from(_bookingTable).insert({
        'package_id': packageId,
        'vendor_id': vendorId,
        'user_id': user!.uid,
        'status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<Set<DateTime>> fetchUnavailableDates({
    required String vendorId,
  }) async {
    if (vendorId.trim().isEmpty) {
      return {};
    }

    try {
      final response = await supabase
          .from(_bookingTable)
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
          .from(_bookingTable)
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

  Future<List<BookingModel>> fetchUserBookings() async {
    if (user == null) {
      throw Exception('User not logged in');
    }

    try {
      final res = await supabase
          .from(_bookingTable)
          .select()
          .eq('user_id', user!.uid)
          .order('created_at', ascending: false);

      final list = List<Map<String, dynamic>>.from(res);
      final bookings = <BookingModel>[];

      for (final item in list) {
        final package = await supabase
            .from(_packageTable)
            .select('title')
            .eq('id', item['package_id'])
            .maybeSingle();

        item['photography_title'] = package?['title'] ?? 'Package';
        bookings.add(BookingModel.fromMap(item));
      }

      return bookings;
    } catch (_) {
      return [];
    }
  }

  Future<List<BookingModel>> fetchVendorRequests({String? status}) async {
    if (user == null) {
      throw Exception('User not logged in');
    }

    try {
      var query = supabase.from(_bookingTable).select().eq('vendor_id', user!.uid);
      if (status != null && status.isNotEmpty) {
        query = query.eq('status', status);
      }

      final res = await query.order('created_at', ascending: false);
      final list = List<Map<String, dynamic>>.from(res);
      final bookings = <BookingModel>[];

      for (final item in list) {
        final package = await supabase
            .from(_packageTable)
            .select('title')
            .eq('id', item['package_id'])
            .maybeSingle();

        item['photography_title'] = package?['title'] ?? 'Package';
        bookings.add(BookingModel.fromMap(item));
      }

      return bookings;
    } catch (_) {
      return [];
    }
  }

  Future<void> updateBookingStatus(String id, String status) async {
    if (status == 'approved') {
      final request = await supabase
          .from(_bookingTable)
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
          'Another approved booking already exists for this date.',
        );
      }
    }

    await supabase.from(_bookingTable).update({'status': status}).eq('id', id);
  }

  DateTime? _dateOnly(DateTime? value) {
    if (value == null) {
      return null;
    }
    return DateTime(value.year, value.month, value.day);
  }
}
