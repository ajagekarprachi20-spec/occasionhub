import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class UserProfileService {
  UserProfileService({SupabaseClient? client})
      : _supabase = client ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  Future<Map<String, dynamic>?> resolveProfile(
    fb.User? user, {
    String defaultRole = 'user',
    bool createIfMissing = false,
  }) async {
    if (user == null) {
      return null;
    }

    final profile =
        await _findById(user.uid) ??
        await _findByFirebaseUid(user.uid) ??
        await _findByEmail(user.email);

    final cachedRole = await getCachedRole(user);
    final cachedProfile = await getCachedProfile(user);

    if (profile == null) {
      if (cachedProfile != null) {
        return _canonicalProfile(
          existing: cachedProfile,
          user: user,
          defaultRole: cachedRole ?? defaultRole,
        );
      }

      if (cachedRole != null) {
        return _canonicalProfile(
          existing: {'role': cachedRole},
          user: user,
          defaultRole: cachedRole,
        );
      }

      if (!createIfMissing) {
        return null;
      }

      final created = _canonicalProfile(
        existing: const {},
        user: user,
        defaultRole: cachedRole ?? defaultRole,
      );
      await cacheProfile(user, created);
      await _upsertProfile(created);
      return created;
    }

    final sourceProfile = cachedProfile == null
        ? profile
        : {
            ...profile,
            ...cachedProfile,
          };

    final canonical = _canonicalProfile(
      existing: sourceProfile,
      user: user,
      defaultRole: cachedRole ?? defaultRole,
    );

    await cacheRole(user, (canonical['role'] ?? defaultRole).toString());
    await cacheProfile(user, canonical);

    await _syncCanonicalProfile(
      original: profile,
      canonical: canonical,
      user: user,
    );

    return canonical;
  }

  Future<String> resolveRole(
    fb.User? user, {
    String defaultRole = 'user',
    bool createIfMissing = false,
  }) async {
    final profile = await resolveProfile(
      user,
      defaultRole: defaultRole,
      createIfMissing: createIfMissing,
    );

    return (profile?['role'] ?? defaultRole).toString();
  }

  Future<void> cacheRole(fb.User? user, String role) async {
    final normalizedRole = normalizeRoleValue(role);
    if (user == null || normalizedRole.trim().isEmpty) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_roleKey(user.uid), normalizedRole);
    await prefs.setString(_lastRoleKey, normalizedRole);
  }

  Future<void> cacheProfile(
    fb.User? user,
    Map<String, dynamic> profile,
  ) async {
    if (user == null) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey(user.uid), jsonEncode(profile));
    await cacheRole(user, (profile['role'] ?? 'user').toString());
  }

  Future<Map<String, dynamic>?> getCachedProfile(fb.User? user) async {
    if (user == null) {
      return null;
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profileKey(user.uid));
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}

    return null;
  }

  Future<String?> getCachedRole(fb.User? user) async {
    final prefs = await SharedPreferences.getInstance();
    final role = user == null
        ? prefs.getString(_lastRoleKey)
        : prefs.getString(_roleKey(user.uid));
    final normalized = role?.trim() ?? '';
    return normalized.isEmpty ? null : normalizeRoleValue(normalized);
  }

  Future<void> clearCachedRole(fb.User? user) async {
    final prefs = await SharedPreferences.getInstance();
    if (user != null) {
      await prefs.remove(_roleKey(user.uid));
    }
    await prefs.remove(_lastRoleKey);
  }

  static const String _lastRoleKey = 'occasionhub.session.role';

  String _roleKey(String uid) => 'occasionhub.session.role.$uid';

  String _profileKey(String uid) => 'occasionhub.session.profile.$uid';

  Map<String, dynamic> normalizeProfilePayload(
    Map<String, dynamic> payload,
  ) {
    final normalized = Map<String, dynamic>.from(payload);
    normalized['phone'] = _normalizePhone(payload['phone']);
    normalized['address'] = _normalizeNullableText(payload['address']);
    normalized['email'] = _normalizeNullableText(payload['email']) ?? '';
    normalized['name'] = _normalizeNullableText(payload['name']) ?? 'User';
    normalized['role'] = normalizeRoleValue(payload['role']);
    return normalized;
  }

  String normalizeRoleValue(
    Object? value, {
    String fallback = 'user',
  }) {
    final raw = value?.toString().trim() ?? '';
    if (raw.isEmpty) {
      return fallback;
    }

    final normalized = raw.toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');
    if (normalized == 'user' ||
        normalized == 'customer' ||
        normalized == 'client') {
      return 'user';
    }
    if (normalized == 'hall' ||
        normalized == 'venue' ||
        normalized == 'hall_vendor' ||
        normalized == 'venue_vendor') {
      return 'hall';
    }
    if (normalized.contains('cater')) {
      return 'catering';
    }
    if (normalized.contains('decor')) {
      return 'decoration';
    }
    if (normalized.contains('photo')) {
      return 'photography';
    }
    if (normalized == 'makeup' ||
        normalized == 'makeup_artist' ||
        normalized == 'makeupartist') {
      return 'makeup';
    }
    if (normalized == 'mehendi' ||
        normalized == 'mehndi' ||
        normalized == 'mehendi_artist' ||
        normalized == 'mehndi_artist') {
      return 'mehendi';
    }
    if (normalized == 'dj' ||
        normalized == 'dj_brand' ||
        normalized == 'djbrand') {
      return 'dj';
    }

    return normalized;
  }

  Future<Map<String, dynamic>?> _findById(String uid) async {
    return _safeLookup(() async {
      final res = await _supabase.from('users').select().eq('id', uid).maybeSingle();
      return _asMap(res);
    });
  }

  Future<Map<String, dynamic>?> _findByFirebaseUid(String uid) async {
    return _safeLookup(() async {
      final res = await _supabase
          .from('users')
          .select()
          .eq('firebase_uid', uid)
          .maybeSingle();
      return _asMap(res);
    });
  }

  Future<Map<String, dynamic>?> _findByEmail(String? email) async {
    final trimmedEmail = email?.trim() ?? '';
    if (trimmedEmail.isEmpty) {
      return null;
    }

    return _safeLookup(() async {
      final res = await _supabase
          .from('users')
          .select()
          .eq('email', trimmedEmail)
          .maybeSingle();
      return _asMap(res);
    });
  }

  Future<Map<String, dynamic>?> _safeLookup(
    Future<Map<String, dynamic>?> Function() action,
  ) async {
    try {
      return await action();
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic>? _asMap(dynamic value) {
    if (value == null) {
      return null;
    }

    return Map<String, dynamic>.from(value as Map);
  }

  Map<String, dynamic> _canonicalProfile({
    required Map<String, dynamic> existing,
    required fb.User user,
    required String defaultRole,
  }) {
    final profile = <String, dynamic>{
      'id': user.uid,
      'firebase_uid': user.uid,
      'name': _firstNonEmpty(
            existing['name'],
            user.displayName,
            user.email?.split('@').first,
            'User',
          ) ??
          'User',
      'email': _firstNonEmpty(existing['email'], user.email) ?? '',
      'role': _firstNonEmpty(existing['role'], defaultRole) ?? defaultRole,
      'phone': _normalizePhone(existing['phone']),
      'address': _normalizeNullableText(existing['address']),
    };

    return normalizeProfilePayload(profile);
  }

  Future<void> _syncCanonicalProfile({
    required Map<String, dynamic> original,
    required Map<String, dynamic> canonical,
    required fb.User user,
  }) async {
    final originalId = original['id']?.toString();
    if (originalId == user.uid) {
      await _upsertProfile(canonical);
      return;
    }

    if (user.email != null && user.email!.trim().isNotEmpty) {
      await _updateProfile(
        canonical,
        matchColumn: 'email',
        matchValue: user.email!.trim(),
      );
      return;
    }

    final originalFirebaseUid = original['firebase_uid']?.toString();
    if (originalFirebaseUid == user.uid) {
      await _updateProfile(
        canonical,
        matchColumn: 'firebase_uid',
        matchValue: user.uid,
      );
      return;
    }

    await _upsertProfile(canonical);
  }

  Future<void> _upsertProfile(Map<String, dynamic> payload) async {
    try {
      await _supabase.from('users').upsert(payload);
    } catch (_) {
      final fallback = Map<String, dynamic>.from(payload)
        ..remove('firebase_uid');
      try {
        await _supabase.from('users').upsert(fallback);
      } catch (_) {}
    }
  }

  Future<void> _updateProfile(
    Map<String, dynamic> payload, {
    required String matchColumn,
    required dynamic matchValue,
  }) async {
    try {
      await _supabase.from('users').update(payload).eq(matchColumn, matchValue);
    } catch (_) {
      final fallback = Map<String, dynamic>.from(payload)
        ..remove('firebase_uid');
      try {
        await _supabase.from('users').update(fallback).eq(matchColumn, matchValue);
      } catch (_) {}
    }
  }

  String? _firstNonEmpty(Object? first, [Object? second, Object? third, Object? fourth]) {
    final values = [first, second, third, fourth];
    for (final value in values) {
      final text = value?.toString().trim() ?? '';
      if (text.isNotEmpty) {
        return text;
      }
    }
    return null;
  }

  int? _normalizePhone(Object? value) {
    final digits = value?.toString().replaceAll(RegExp(r'\D'), '') ?? '';
    if (digits.isEmpty) {
      return null;
    }

    return int.tryParse(digits);
  }

  String? _normalizeNullableText(Object? value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }
}
