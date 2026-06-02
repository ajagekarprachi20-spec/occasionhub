import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import '../../../services/user_profile_service.dart';
import '../models/hall_model.dart';

class HallService {
  final SupabaseClient supabase = Supabase.instance.client;

  /// ==============================
  /// 🔹 GET CURRENT USER
  /// ==============================
  User? get user => FirebaseAuth.instance.currentUser;

  /// ==============================
  /// 🔹 UPLOAD IMAGE TO SUPABASE
  /// ==============================
  Future<String> uploadImage(String path) async {
    try {
      final file = File(path);

      final fileName =
          "${DateTime
          .now()
          .millisecondsSinceEpoch}_${file.path
          .split('/')
          .last}";

      await supabase.storage
          .from('hall-images')
          .upload(fileName, file);

      final imageUrl =
      supabase.storage.from('hall-images').getPublicUrl(fileName);

      return imageUrl;
    } catch (e) {
      throw Exception("Image upload failed: $e");
    }
  }

  /// ==============================
  /// 🔹 ADD NEW HALL (FIXED)
  /// ==============================
  Future<void> addHall({
    required String name,
    required String description,
    required double price,
    required String location,
    required int capacity,
    required String imageUrl,
  }) async {
    try {
      if (user == null) throw Exception("User not logged in");

      print("🔥 Adding hall for user: ${user!.uid}");

      await supabase.from('halls').insert({
        'name': name,
        'description': description,
        'price': price,
        'location': location,
        'capacity': capacity,
        'image_url': imageUrl,
        'vendor_uid': user!.uid, // ✅ correct
      });

      print("✅ Hall added successfully");
    } catch (e) {
      print("❌ ERROR: $e");
      throw Exception("Add hall failed: $e");
    }
  }

  /// ==============================
  /// 🔹 FETCH ALL HALLS
  /// ==============================
  Future<List<HallModel>> fetchHalls() async {
    try {
      final response = await supabase
          .from('halls')
          .select()
          .order('created_at', ascending: false);

      return (response as List)
          .map((hall) => HallModel.fromJson(hall))
          .toList();
    } catch (e) {
      throw Exception("Fetch halls failed: $e");
    }
  }

  /// ==============================
  /// 🔹 SEND BOOKING REQUEST
  /// ==============================
  Future<void> sendRequest({
    required String hallId,
    required String vendorUid,
    required DateTime eventDate,
  }) async {
    try {
      if (user == null) throw Exception("User not logged in");

      // 🔥 GET USER EMAIL
      final userEmail = user!.email;

      // 🔥 GET HALL NAME
      final hall = await supabase
          .from('halls')
          .select('name')
          .eq('id', hallId)
          .maybeSingle();

      final hallName = hall?['name'];

      await supabase.from('hall_requests').insert({
        'hall_id': hallId,
        'vendor_uid': vendorUid,
        'user_uid': user!.uid,
        'event_date': eventDate.toIso8601String(),
        'status': 'pending',

        // 🔥 STORE DIRECTLY (FINAL FIX)
        'hall_name': hallName,
        'user_email': userEmail,
      });
    } catch (e) {
      throw Exception("Send request failed: $e");
    }
  }

  /// ==============================
  /// 🔹 FETCH VENDOR REQUESTS
  /// ==============================
  Future<List<Map<String, dynamic>>> fetchVendorRequests() async {
    try {
      if (user == null) throw Exception("User not logged in");

      final response = await supabase
          .from('hall_requests')
          .select()
          .eq('vendor_uid', user!.uid)
          .order('created_at', ascending: false);

      List<Map<String, dynamic>> requests =
      List<Map<String, dynamic>>.from(response);

      // 🔥 MANUAL JOIN (FINAL FIX)
      for (var req in requests) {
        // Hall
        final hall = await supabase
            .from('halls')
            .select('name')
            .eq('id', req['hall_id'].toString())
            .maybeSingle();

        // User
        final userData = await supabase
            .from('users')
            .select('email')
            .eq('id', req['user_uid'].toString())
            .maybeSingle();

        req['hall_name'] = hall?['name'] ?? "Unknown Hall";
        req['user_email'] = userData?['email'] ?? "Unknown User";
      }

      return requests;
    } catch (e) {
      print("ERROR: $e");
      throw Exception("Fetch vendor requests failed");
    }
  }

  /// ==============================
  /// 🔹 UPDATE REQUEST STATUS
  /// ==============================
  Future<void> updateRequest(String requestId, String status) async {
    try {
      await supabase
          .from('hall_requests')
          .update({'status': status})
          .eq('id', requestId);
    } catch (e) {
      throw Exception("Update request failed: $e");
    }
  }

  /// ==============================
  /// 🔹 FETCH USER BOOKINGS
  /// ==============================
  Future<List<Map<String, dynamic>>> fetchUserBookings() async {
    try {
      if (user == null) throw Exception("User not logged in");

      print("🔥 CURRENT USER UID: ${user!.uid}");

      final response = await supabase
          .from('hall_requests')
          .select()
          .eq('user_uid', user!.uid);

      // ✅ ADD THIS LINE HERE
      print("🔥 DATA FROM SUPABASE: $response");

      return List<Map<String, dynamic>>.from(response);

    } catch (e) {
      print("❌ ERROR: $e");
      throw Exception("Fetch user bookings failed: $e");
    }
  }
}
