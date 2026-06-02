import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import '../../../services/user_profile_service.dart';
import '../models/hall_model.dart';

class HallServiceV2 {
  HallServiceV2({
    SupabaseClient? client,
    UserProfileService? profileService,
  })  : supabase = client ?? Supabase.instance.client,
        _profileService = profileService ?? UserProfileService();

  final SupabaseClient supabase;
  final UserProfileService _profileService;

  User? get user => FirebaseAuth.instance.currentUser;

  Future<String> fetchRole() async {
    final role = await _profileService.resolveRole(
      user,
      createIfMissing: true,
    );
    return _profileService.normalizeRoleValue(role);
  }

  Future<String> uploadImage(String path) async {
    final file = File(path);
    final fileName =
        '${DateTime.now().millisecondsSinceEpoch}_${file.path.split('/').last}';

    await supabase.storage.from('hall-images').upload(fileName, file);
    return supabase.storage.from('hall-images').getPublicUrl(fileName);
  }

  Future<void> addHall({
    required String name,
    required String description,
    required double price,
    required String location,
    required int capacity,
    required String imageUrl,
  }) async {
    final currentUser = user;
    if (currentUser == null) {
      throw Exception('User not logged in');
    }

    await supabase.from('halls').insert({
      'name': name,
      'description': description,
      'price': price,
      'location': location,
      'capacity': capacity,
      'image_url': imageUrl,
      'vendor_uid': currentUser.uid,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<HallModel>> fetchHalls() async {
    dynamic response;
    try {
      response = await supabase
          .from('halls')
          .select()
          .order('created_at', ascending: false);
    } catch (_) {
      response = await supabase.from('halls').select();
    }

    return List<Map<String, dynamic>>.from(response as List)
        .map(HallModel.fromJson)
        .toList();
  }

  Future<void> sendRequest({
    required String hallId,
    required String vendorUid,
    required DateTime eventDate,
  }) async {
    final currentUser = user;
    if (currentUser == null) {
      throw Exception('User not logged in');
    }

    final hall = await supabase
        .from('halls')
        .select('name')
        .eq('id', hallId)
        .maybeSingle();

    if (await isDateUnavailable(
      hallId: hallId,
      eventDate: eventDate,
    )) {
      throw Exception(
        'This date is already approved for this hall. Please choose another date.',
      );
    }

    await supabase.from('hall_requests').insert({
      'hall_id': hallId,
      'vendor_uid': vendorUid,
      'user_uid': currentUser.uid,
      'event_date': eventDate.toIso8601String(),
      'status': 'pending',
      'hall_name': (hall?['name'] ?? '').toString(),
      'user_email': currentUser.email ?? '',
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<Set<DateTime>> fetchUnavailableDates({
    required String hallId,
  }) async {
    if (hallId.trim().isEmpty) {
      return {};
    }

    try {
      final response = await supabase
          .from('hall_requests')
          .select('event_date')
          .eq('hall_id', hallId)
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
    required String hallId,
    required DateTime eventDate,
    String? ignoreRequestId,
  }) async {
    if (hallId.trim().isEmpty) {
      return false;
    }

    try {
      final response = await supabase
          .from('hall_requests')
          .select('id,event_date')
          .eq('hall_id', hallId)
          .eq('status', 'approved');

      final selectedDate = _dateOnly(eventDate);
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

  Future<List<Map<String, dynamic>>> fetchVendorRequests({
    String? status,
  }) async {
    final currentUser = user;
    if (currentUser == null) {
      throw Exception('User not logged in');
    }

    dynamic response;
    try {
      dynamic query = supabase
          .from('hall_requests')
          .select()
          .eq('vendor_uid', currentUser.uid);
      if (status != null && status.isNotEmpty) {
        query = query.eq('status', status);
      }
      response = await query.order('created_at', ascending: false);
    } catch (_) {
      dynamic query = supabase
          .from('hall_requests')
          .select()
          .eq('vendor_uid', currentUser.uid);
      if (status != null && status.isNotEmpty) {
        query = query.eq('status', status);
      }
      response = await query;
    }

    final requests = List<Map<String, dynamic>>.from(response as List);
    for (final request in requests) {
      final hallId = request['hall_id']?.toString() ?? '';
      final userUid = request['user_uid']?.toString() ?? '';

      if ((request['hall_name']?.toString().trim() ?? '').isEmpty && hallId.isNotEmpty) {
        final hall = await supabase
            .from('halls')
            .select('name')
            .eq('id', hallId)
            .maybeSingle();
        request['hall_name'] = (hall?['name'] ?? 'Unknown Hall').toString();
      }

      if ((request['user_email']?.toString().trim() ?? '').isEmpty && userUid.isNotEmpty) {
        request['user_email'] = await _fetchUserEmail(userUid) ?? 'Unknown User';
      }
    }

    return requests;
  }

  Future<void> updateRequest(String requestId, String status) async {
    if (status == 'approved') {
      final request = await supabase
          .from('hall_requests')
          .select('hall_id,event_date')
          .eq('id', requestId)
          .maybeSingle();

      final hallId = (request?['hall_id'] ?? '').toString();
      final eventDate =
          DateTime.tryParse((request?['event_date'] ?? '').toString());

      if (eventDate != null &&
          await isDateUnavailable(
            hallId: hallId,
            eventDate: eventDate,
            ignoreRequestId: requestId,
          )) {
        throw Exception(
          'Another approved hall booking already exists for this date.',
        );
      }
    }

    await supabase
        .from('hall_requests')
        .update({'status': status})
        .eq('id', requestId);
  }

  Future<List<Map<String, dynamic>>> fetchUserBookings() async {
    final currentUser = user;
    if (currentUser == null) {
      return [];
    }

    dynamic response;
    try {
      response = await supabase
          .from('hall_requests')
          .select()
          .eq('user_uid', currentUser.uid)
          .order('created_at', ascending: false);
    } catch (_) {
      response = await supabase
          .from('hall_requests')
          .select()
          .eq('user_uid', currentUser.uid);
    }

    return List<Map<String, dynamic>>.from(response as List);
  }

  Future<String?> _fetchUserEmail(String uid) async {
    try {
      final userById = await supabase
          .from('users')
          .select('email')
          .eq('id', uid)
          .maybeSingle();
      final email = userById?['email']?.toString().trim();
      if (email != null && email.isNotEmpty) {
        return email;
      }
    } catch (_) {}

    try {
      final userByFirebaseId = await supabase
          .from('users')
          .select('email')
          .eq('firebase_uid', uid)
          .maybeSingle();
      final email = userByFirebaseId?['email']?.toString().trim();
      if (email != null && email.isNotEmpty) {
        return email;
      }
    } catch (_) {}

    return null;
  }

  DateTime? _dateOnly(DateTime? value) {
    if (value == null) {
      return null;
    }
    return DateTime(value.year, value.month, value.day);
  }
}
