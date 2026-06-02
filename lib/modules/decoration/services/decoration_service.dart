import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../services/user_profile_service.dart';

class DecorationService {
  DecorationService({
    SupabaseClient? client,
    UserProfileService? profileService,
  })  : supabase = client ?? Supabase.instance.client,
        _profileService = profileService ?? UserProfileService();

  final SupabaseClient supabase;
  final UserProfileService _profileService;

  fb.User? get user => fb.FirebaseAuth.instance.currentUser;

  Future<void> addDecoration({
    required String title,
    required String theme,
    required String type,
    required double price,
    required String description,
    required String imageUrl,
  }) async {
    if (user == null) {
      throw Exception('User not logged in');
    }

    await supabase.from('decorations').insert({
      'title': title,
      'theme': theme,
      'type': type,
      'price': price,
      'description': description,
      'image_url': imageUrl,
      'vendor_uid': user!.uid,
    });
  }

  Future<List<Map<String, dynamic>>> fetchDecorations() async {
    final res = await supabase
        .from('decorations')
        .select()
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(res as List);
  }

  Future<List<Map<String, dynamic>>> fetchVendorDecorations() async {
    if (user == null) {
      throw Exception('User not logged in');
    }

    final res = await supabase
        .from('decorations')
        .select()
        .eq('vendor_uid', user!.uid)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(res as List);
  }

  Future<void> sendRequest({
    required String decorationId,
    required String vendorUid,
    required DateTime date,
  }) async {
    final currentUser = user;
    if (currentUser == null) {
      throw Exception('User not logged in');
    }

    await _profileService.resolveProfile(
      currentUser,
      createIfMissing: true,
    );

    if (await isDateUnavailable(vendorUid: vendorUid, date: date)) {
      throw Exception(
        'This date is already approved for this decorator. Please choose another date.',
      );
    }

    await supabase.from('decoration_requests').insert({
      'decoration_id': decorationId,
      'vendor_uid': vendorUid,
      'user_uid': currentUser.uid,
      'event_date': date.toIso8601String(),
      'status': 'pending',
    });
  }

  Future<Set<DateTime>> fetchUnavailableDates({
    required String vendorUid,
  }) async {
    if (vendorUid.trim().isEmpty) {
      return {};
    }

    try {
      final response = await supabase
          .from('decoration_requests')
          .select('event_date')
          .eq('vendor_uid', vendorUid)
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
    required String vendorUid,
    required DateTime date,
    String? ignoreRequestId,
  }) async {
    if (vendorUid.trim().isEmpty) {
      return false;
    }

    try {
      final response = await supabase
          .from('decoration_requests')
          .select('id,event_date')
          .eq('vendor_uid', vendorUid)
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

  Future<List<Map<String, dynamic>>> fetchUserBookings() async {
    if (user == null) {
      return [];
    }

    final response = await supabase
        .from('decoration_requests')
        .select()
        .eq('user_uid', user!.uid)
        .order('created_at', ascending: false);

    final bookings = List<Map<String, dynamic>>.from(response as List);

    for (final booking in bookings) {
      final decoration = await supabase
          .from('decorations')
          .select('title')
          .eq('id', booking['decoration_id'])
          .maybeSingle();

      booking['decoration_name'] =
          decoration?['title'] ?? 'Unknown Decoration';
    }

    return bookings;
  }

  Future<List<Map<String, dynamic>>> fetchVendorRequests() async {
    if (user == null) {
      return [];
    }

    final response = await supabase
        .from('decoration_requests')
        .select()
        .eq('vendor_uid', user!.uid)
        .order('created_at', ascending: false);

    final requests = List<Map<String, dynamic>>.from(response as List);

    for (final request in requests) {
      final decorationId = request['decoration_id']?.toString();
      if (decorationId == null || decorationId.isEmpty) {
        request['decoration_name'] = 'Unknown Decoration';
        request['hall_name'] = 'Unknown Decoration';
        continue;
      }

      final decoration = await supabase
          .from('decorations')
          .select('title')
          .eq('id', decorationId)
          .maybeSingle();

      final decorationName =
          decoration?['title']?.toString() ?? 'Unknown Decoration';
      request['decoration_name'] = decorationName;
      request['hall_name'] = decorationName;
    }

    return requests;
  }

  Future<void> updateStatus(String id, String status) async {
    if (status == 'approved') {
      final request = await supabase
          .from('decoration_requests')
          .select('vendor_uid,event_date')
          .eq('id', id)
          .maybeSingle();

      final vendorUid = (request?['vendor_uid'] ?? '').toString();
      final eventDate =
          DateTime.tryParse((request?['event_date'] ?? '').toString());

      if (eventDate != null &&
          await isDateUnavailable(
            vendorUid: vendorUid,
            date: eventDate,
            ignoreRequestId: id,
          )) {
        throw Exception(
          'Another approved decoration booking already exists for this date.',
        );
      }
    }

    await supabase
        .from('decoration_requests')
        .update({'status': status})
        .eq('id', id);
  }

  Future<String> uploadImage(String path) async {
    final file = File(path);
    final fileName = DateTime.now().millisecondsSinceEpoch.toString();

    await supabase.storage.from('decoration-images').upload(fileName, file);

    return supabase.storage.from('decoration-images').getPublicUrl(fileName);
  }

  DateTime? _dateOnly(DateTime? value) {
    if (value == null) {
      return null;
    }
    return DateTime(value.year, value.month, value.day);
  }
}
