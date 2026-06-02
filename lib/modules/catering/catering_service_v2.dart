import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/user_profile_service.dart';

class CateringServiceV2 {
  CateringServiceV2({
    SupabaseClient? client,
    UserProfileService? profileService,
  })  : supabase = client ?? Supabase.instance.client,
        _profileService = profileService ?? UserProfileService();

  final SupabaseClient supabase;
  final UserProfileService _profileService;

  fb.User? get user => fb.FirebaseAuth.instance.currentUser;

  Future<String> fetchRole() async {
    final role = await _profileService.resolveRole(
      user,
      createIfMissing: true,
    );
    return _profileService.normalizeRoleValue(role);
  }

  Future<Map<String, dynamic>?> fetchProfile() async {
    return _profileService.resolveProfile(
      user,
      createIfMissing: true,
    );
  }

  Future<String> uploadMedia(String path) async {
    final currentUser = user;
    if (currentUser == null) {
      throw Exception('User not logged in');
    }

    final file = File(path);
    final ext = path.split('.').last;
    final fileName =
        '${DateTime.now().millisecondsSinceEpoch}_${currentUser.uid}.$ext';

    for (final bucket in const [
      'catering-media',
      'catering-images',
      'catering-posts',
      'photography-media',
    ]) {
      try {
        await supabase.storage.from(bucket).upload(fileName, file);
        return supabase.storage.from(bucket).getPublicUrl(fileName);
      } catch (_) {}
    }

    throw Exception(
      'Unable to upload image. Create a public Supabase storage bucket named catering-media and allow uploads to it.',
    );
  }

  Future<List<Map<String, dynamic>>> fetchPackages() async {
    return _fetchList(
      table: 'catering_packages',
      orderColumn: 'created_at',
    );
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

    final now = DateTime.now().toIso8601String();
    final payloads = <Map<String, dynamic>>[];
    for (final foodTypeValue in _foodTypeVariants(foodType)) {
      final fullPayload = {
        'vendor_id': currentUser.uid,
        'package_name': name,
        'event_type': eventType,
        'food_type': foodTypeValue,
        'people_count': peopleCount,
        'price': price,
        'description': description,
        'image_url': imageUrl ?? '',
        'created_at': now,
      };
      payloads.add(fullPayload);
      payloads.add({
        ...fullPayload,
        'vendor_uid': currentUser.uid,
      }..remove('vendor_id'));
      payloads.add(Map<String, dynamic>.from(fullPayload)..remove('created_at'));
      payloads.add(Map<String, dynamic>.from(fullPayload)
        ..remove('description')
        ..remove('image_url')
        ..remove('created_at'));
    }

    await _insertWithFallbacks(
      table: 'catering_packages',
      payloads: payloads,
      failureHint:
          'Unable to save the catering package. Run backend/supabase_catering_payment.sql in Supabase to add the missing package columns.',
    );
  }

  Future<void> deletePackage(String id) async {
    await supabase.from('catering_packages').delete().eq('id', id);
  }

  Future<List<Map<String, dynamic>>> fetchMenu({
    String filterType = 'all',
    String? vendorId,
  }) async {
    try {
      dynamic query = supabase.from('catering_menu').select();
      if (vendorId != null && vendorId.isNotEmpty) {
        query = query.eq('vendor_id', vendorId);
      }
      final response = await query.order('price');
      final items = _normalizeRows(response as List);
      final normalizedFilter = _normalizeFoodType(filterType);
      if (normalizedFilter == 'all') {
        return items;
      }
      return items
          .where((item) => _normalizeFoodType(item['type']?.toString() ?? '') == normalizedFilter)
          .toList();
    } catch (_) {
      dynamic query = supabase.from('catering_menu').select();
      if (vendorId != null && vendorId.isNotEmpty) {
        query = query.eq('vendor_id', vendorId);
      }
      final response = await query;
      final items = _normalizeRows(response as List);
      final normalizedFilter = _normalizeFoodType(filterType);
      if (normalizedFilter == 'all') {
        return items;
      }
      return items
          .where((item) => _normalizeFoodType(item['type']?.toString() ?? '') == normalizedFilter)
          .toList();
    }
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

    final now = DateTime.now().toIso8601String();
    final payloads = <Map<String, dynamic>>[];
    for (final typeValue in _foodTypeVariants(type)) {
      final fullPayload = {
        'vendor_id': currentUser.uid,
        'item_name': itemName,
        'price': price,
        'type': typeValue,
        'is_popular': isPopular,
        'created_at': now,
      };
      payloads.add(fullPayload);
      payloads.add({
        ...fullPayload,
        'vendor_uid': currentUser.uid,
      }..remove('vendor_id'));
      payloads.add(Map<String, dynamic>.from(fullPayload)..remove('created_at'));
      payloads.add(Map<String, dynamic>.from(fullPayload)
        ..remove('is_popular')
        ..remove('created_at'));
    }

    await _insertWithFallbacks(
      table: 'catering_menu',
      payloads: payloads,
      failureHint:
          'Unable to save the menu item. Run backend/supabase_catering_payment.sql in Supabase to add the missing menu columns.',
    );
  }

  Future<void> deleteMenuItem(String id) async {
    await supabase.from('catering_menu').delete().eq('id', id);
  }

  Future<List<Map<String, dynamic>>> fetchPosts({String? vendorId}) async {
    dynamic response;
    try {
      dynamic query = supabase.from('catering_posts').select();
      if (vendorId != null && vendorId.isNotEmpty) {
        query = query.eq('vendor_id', vendorId);
      }
      response = await query.order('created_at', ascending: false);
    } catch (_) {
      dynamic query = supabase.from('catering_posts').select();
      if (vendorId != null && vendorId.isNotEmpty) {
        query = query.eq('vendor_id', vendorId);
      }
      response = await query;
    }

    return _normalizeRows(response as List);
  }

  Future<void> addPost({
    required String title,
    required String imageUrl,
  }) async {
    final currentUser = user;
    if (currentUser == null) {
      throw Exception('User not logged in');
    }

    final now = DateTime.now().toIso8601String();
    final fullPayload = {
      'vendor_id': currentUser.uid,
      'title': title,
      'image_url': imageUrl,
      'created_at': now,
    };

    await _insertWithFallbacks(
      table: 'catering_posts',
      payloads: [
        fullPayload,
        {
          ...fullPayload,
          'vendor_uid': currentUser.uid,
        }..remove('vendor_id'),
        Map<String, dynamic>.from(fullPayload)..remove('created_at'),
        {
          'title': title,
          'image_url': imageUrl,
        },
      ],
      failureHint:
          'Unable to save the catering post. Run backend/supabase_catering_payment.sql in Supabase to add the missing post columns.',
    );
  }

  Future<void> deletePost(String id) async {
    await supabase.from('catering_posts').delete().eq('id', id);
  }

  Future<List<Map<String, dynamic>>> fetchReviews() async {
    return _fetchList(
      table: 'catering_reviews',
      orderColumn: 'created_at',
    );
  }

  Future<void> addReview({
    required int rating,
    required String comment,
  }) async {
    final currentUser = user;
    if (currentUser == null) {
      throw Exception('User not logged in');
    }

    final profile = await fetchProfile();
    final reviewerName = (profile?['name'] ??
            currentUser.displayName ??
            currentUser.email?.split('@').first ??
            'Customer')
        .toString();
    final now = DateTime.now().toIso8601String();

    await _insertWithFallbacks(
      table: 'catering_reviews',
      payloads: [
        {
          'user_id': currentUser.uid,
          'user_name': reviewerName,
          'rating': rating,
          'comment': comment,
          'created_at': now,
        },
        {
          'user_uid': currentUser.uid,
          'user_name': reviewerName,
          'rating': rating,
          'comment': comment,
          'created_at': now,
        },
        {
          'user_id': currentUser.uid,
          'rating': rating,
          'comment': comment,
        },
        {
          'rating': rating,
          'comment': comment,
        },
      ],
      failureHint:
          'Unable to save the review. Run backend/supabase_catering_payment.sql in Supabase to add the missing review columns.',
    );
  }

  Future<void> updateReview({
    required dynamic reviewId,
    required int rating,
    required String comment,
  }) async {
    try {
      await supabase.from('catering_reviews').update({
        'rating': rating,
        'comment': comment,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', reviewId);
    } catch (_) {
      await supabase.from('catering_reviews').update({
        'rating': rating,
        'comment': comment,
      }).eq('id', reviewId);
    }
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

    final vendorId = (package['vendor_id'] ?? '').toString();
    if (await isDateUnavailable(
      vendorId: vendorId,
      date: date,
    )) {
      throw Exception('This date is already booked. Please choose another date.');
    }

    final totalAmount = _numValue(package['price']);
    final now = DateTime.now().toIso8601String();
    final fullPayload = {
      'package_id': package['id'],
      'package_name': package['package_name'],
      'vendor_id': vendorId,
      'user_id': currentUser.uid,
      'event_type': package['event_type'],
      'guest_count': guestCount,
      'event_date': date.toIso8601String(),
      'total_amount': totalAmount,
      'advance_percent': 25,
      'refund_percent': 0,
      'status': 'pending',
      'created_at': now,
    };

    await _insertWithFallbacks(
      table: 'catering_bookings',
      payloads: [
        fullPayload,
        {
          ...fullPayload,
          'vendor_uid': vendorId,
          'user_uid': currentUser.uid,
        }
          ..remove('vendor_id')
          ..remove('user_id'),
        Map<String, dynamic>.from(fullPayload)
          ..remove('total_amount')
          ..remove('advance_percent')
          ..remove('refund_percent'),
        {
          'event_type': package['event_type'],
          'guest_count': guestCount,
          'event_date': date.toIso8601String(),
          'user_id': currentUser.uid,
          'status': 'pending',
          'created_at': now,
        },
      ],
      failureHint:
          'Unable to save the booking. Run backend/supabase_catering_payment.sql in Supabase to add the missing booking columns.',
    );
  }

  Future<Set<DateTime>> fetchUnavailableDates({
    required String vendorId,
  }) async {
    if (vendorId.isEmpty) {
      return {};
    }

    try {
      final response = await supabase
          .from('catering_bookings')
          .select('event_date')
          .eq('vendor_id', vendorId)
          .eq('status', 'approved');

      return _normalizeRows(response as List)
          .map((item) => _dateOnly(DateTime.tryParse((item['event_date'] ?? '').toString())))
          .whereType<DateTime>()
          .toSet();
    } catch (_) {
      return {};
    }
  }

  Future<bool> isDateUnavailable({
    required String vendorId,
    required DateTime date,
    String? ignoreBookingId,
  }) async {
    if (vendorId.isEmpty) {
      return false;
    }

    try {
      final response = await supabase
          .from('catering_bookings')
          .select('id,event_date')
          .eq('vendor_id', vendorId)
          .eq('status', 'approved');

      final selected = _dateOnly(date);
      return _normalizeRows(response as List).any((booking) {
        if (ignoreBookingId != null &&
            booking['id']?.toString() == ignoreBookingId) {
          return false;
        }
        final bookedDate =
            _dateOnly(DateTime.tryParse((booking['event_date'] ?? '').toString()));
        return bookedDate == selected;
      });
    } catch (_) {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> fetchUserBookings() async {
    final currentUser = user;
    if (currentUser == null) {
      return [];
    }

    dynamic response;
    try {
      response = await supabase
          .from('catering_bookings')
          .select()
          .eq('user_id', currentUser.uid)
          .order('created_at', ascending: false);
    } catch (_) {
      response = await supabase
          .from('catering_bookings')
          .select()
          .eq('user_id', currentUser.uid);
    }

    return _normalizeRows(response as List);
  }

  Future<List<Map<String, dynamic>>> fetchVendorBookings({
    String? status,
  }) async {
    final currentUser = user;
    if (currentUser == null) {
      return [];
    }

    dynamic response;
    try {
      dynamic query = supabase
          .from('catering_bookings')
          .select()
          .eq('vendor_id', currentUser.uid);
      if (status != null && status.isNotEmpty) {
        query = query.eq('status', status);
      }
      response = await query.order('created_at', ascending: false);
    } catch (_) {
      dynamic query = supabase
          .from('catering_bookings')
          .select()
          .eq('vendor_id', currentUser.uid);
      if (status != null && status.isNotEmpty) {
        query = query.eq('status', status);
      }
      response = await query;
    }

    return _normalizeRows(response as List);
  }

  Future<void> updateBookingStatus(String id, String status) async {
    if (status == 'approved') {
      final booking = await supabase
          .from('catering_bookings')
          .select('vendor_id,event_date')
          .eq('id', id)
          .maybeSingle();

      final vendorId = (booking?['vendor_id'] ?? '').toString();
      final eventDate = DateTime.tryParse((booking?['event_date'] ?? '').toString());
      if (eventDate != null &&
          await isDateUnavailable(
            vendorId: vendorId,
            date: eventDate,
            ignoreBookingId: id,
          )) {
        throw Exception('This date is already approved for another booking.');
      }
    }

    await supabase
        .from('catering_bookings')
        .update({'status': status})
        .eq('id', id);
  }

  Future<List<Map<String, dynamic>>> _fetchList({
    required String table,
    String? orderColumn,
  }) async {
    dynamic response;
    try {
      dynamic query = supabase.from(table).select();
      if (orderColumn != null && orderColumn.isNotEmpty) {
        query = query.order(orderColumn, ascending: false);
      }
      response = await query;
    } catch (_) {
      response = await supabase.from(table).select();
    }

    return _normalizeRows(response as List);
  }

  String _normalizeFoodType(String value) {
    final normalized = value.trim().toLowerCase();
    if (normalized == 'all') {
      return 'all';
    }
    if (normalized == 'veg') {
      return 'veg';
    }
    if (normalized == 'non-veg' || normalized == 'nonveg') {
      return 'nonveg';
    }
    if (normalized == 'both' || normalized == 'veg & non-veg') {
      return 'mixed';
    }
    return 'mixed';
  }

  List<String> _foodTypeVariants(String value) {
    final normalized = _normalizeFoodType(value);
    if (normalized == 'veg') {
      return const ['veg', 'Veg', 'VEG'];
    }
    if (normalized == 'nonveg') {
      return const ['nonveg', 'Non-Veg', 'non-veg', 'NonVeg'];
    }
    return const ['mixed', 'Both', 'Veg & Non-Veg', 'Mixed'];
  }

  DateTime? _dateOnly(DateTime? value) {
    if (value == null) {
      return null;
    }
    return DateTime(value.year, value.month, value.day);
  }

  num _numValue(dynamic value) {
    if (value is num) {
      return value;
    }
    return num.tryParse((value ?? '').toString()) ?? 0;
  }

  Future<void> _insertWithFallbacks({
    required String table,
    required List<Map<String, dynamic>> payloads,
    required String failureHint,
  }) async {
    Object? lastError;
    for (final payload in payloads) {
      final sanitized = Map<String, dynamic>.from(payload)
        ..removeWhere((key, value) => value == null);
      try {
        await supabase.from(table).insert(sanitized);
        return;
      } catch (error) {
        lastError = error;
      }
    }

    throw Exception('$failureHint\nDetails: $lastError');
  }

  List<Map<String, dynamic>> _normalizeRows(List rawRows) {
    return rawRows
        .map((row) => _normalizeRow(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  Map<String, dynamic> _normalizeRow(Map<String, dynamic> row) {
    final normalized = Map<String, dynamic>.from(row);

    if ((normalized['vendor_id']?.toString().trim() ?? '').isEmpty &&
        normalized['vendor_uid'] != null) {
      normalized['vendor_id'] = normalized['vendor_uid'];
    }
    if ((normalized['user_id']?.toString().trim() ?? '').isEmpty &&
        normalized['user_uid'] != null) {
      normalized['user_id'] = normalized['user_uid'];
    }
    if ((normalized['user_name']?.toString().trim() ?? '').isEmpty &&
        normalized['name'] != null) {
      normalized['user_name'] = normalized['name'];
    }
    if (normalized['food_type'] != null) {
      normalized['food_type'] =
          _normalizeFoodType(normalized['food_type'].toString());
    }
    if (normalized['type'] != null) {
      normalized['type'] = _normalizeFoodType(normalized['type'].toString());
    }
    if ((normalized['food_type']?.toString().trim() ?? '').isEmpty &&
        normalized['type'] != null) {
      normalized['food_type'] = normalized['type'];
    }
    if ((normalized['image_url']?.toString().trim() ?? '').isEmpty &&
        normalized['photo_url'] != null) {
      normalized['image_url'] = normalized['photo_url'];
    }

    return normalized;
  }
}
