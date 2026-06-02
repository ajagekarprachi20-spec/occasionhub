import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MehendiService {
  final supabase = Supabase.instance.client;

  // ---------------- POSTS ----------------
  Future<void> addPost({
    required String url,
    required String mediaType,
    required String caption,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) throw Exception("User not logged in");

    await supabase.from('mehendi_posts').insert({
      'vendor_id': user.uid, // ✅ FIX
      'image_url': url,
      'media_type': mediaType,
      'caption': caption,
    });
  }

  Future<List> getPosts() async {
    return await supabase
        .from('mehendi_posts')
        .select()
        .order('created_at', ascending: false);
  }

  // ---------------- LIKE ----------------
  Future likePost(String postId) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    await supabase.from('mehendi_likes').insert({
      'post_id': postId,
      'user_id': user.uid,
    });
  }

  // ---------------- PACKAGES ----------------
  Future<void> addPackage({
    required String title,
    required int price,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) throw Exception("User not logged in");

    await supabase.from('mehendi_packages').insert({
      'vendor_id': user.uid, // ✅ FIX
      'title': title,
      'price': price,
    });
  }

  Future<List> getPackages() async {
    return await supabase
        .from('mehendi_packages')
        .select()
        .order('created_at', ascending: false);
  }

  // ---------------- BOOKING ----------------
  Future bookPackage(String packageId, String vendorId) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    await supabase.from('mehendi_bookings').insert({
      'user_id': user.uid,
      'vendor_id': vendorId,
      'package_id': packageId,
      'status': 'pending',
    });
  }

  // ---------------- VENDOR BOOKINGS ----------------
  Future<List> getVendorBookings() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return [];

    return await supabase
        .from('mehendi_bookings')
        .select()
        .eq('vendor_id', user.uid)
        .order('created_at', ascending: false);
  }

  // ---------------- UPDATE BOOKING ----------------
  Future updateBooking(String id, String status) async {
    await supabase
        .from('mehendi_bookings')
        .update({'status': status})
        .eq('id', id);
  }
}