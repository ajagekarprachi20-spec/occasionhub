import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  final SupabaseClient supabase = Supabase.instance.client;

  // ---------- FETCH LIST ----------
  Future<List<Map<String, dynamic>>> fetch(String table) async {
    final res = await supabase
        .from(table)
        .select()
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(res);
  }

  // ---------- FETCH SINGLE ----------
  Future<Map<String, dynamic>?> fetchSingle(
      String table,
      String column,
      dynamic value,
      ) async {
    final res = await supabase
        .from(table)
        .select()
        .eq(column, value)
        .maybeSingle();

    if (res == null) return null;
    return Map<String, dynamic>.from(res);
  }

  // ---------- INSERT ----------
  Future<void> insert(
      String table,
      Map<String, dynamic> data,
      ) async {
    await supabase.from(table).insert(data);
  }

  // ---------- UPDATE ----------
  Future<void> update(
      String table,
      String idColumn,
      dynamic idValue,
      Map<String, dynamic> data,
      ) async {
    await supabase
        .from(table)
        .update(data)
        .eq(idColumn, idValue);
  }

  // ---------- DELETE ----------
  Future<void> delete(
      String table,
      String idColumn,
      dynamic idValue,
      ) async {
    await supabase
        .from(table)
        .delete()
        .eq(idColumn, idValue);
  }
}
