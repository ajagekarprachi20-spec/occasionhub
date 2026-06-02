import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class StorageService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final Uuid _uuid = const Uuid();

  /// Upload image to Supabase Storage
  /// Bucket must already exist (ex: public)
  /// Returns public URL
  Future<String?> uploadImage(
      File file, {
        required String bucketName,
        String folder = 'uploads',
      }) async {
    try {
      final fileExt = file.path.split('.').last;
      final fileName = '${_uuid.v4()}.$fileExt';
      final filePath = '$folder/$fileName';

      await _supabase.storage
          .from(bucketName)
          .upload(filePath, file);

      final publicUrl =
      _supabase.storage.from(bucketName).getPublicUrl(filePath);

      return publicUrl;
    } catch (e) {
      print('❌ Storage upload error: $e');
      return null;
    }
  }
}
