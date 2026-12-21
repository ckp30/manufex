import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:manufex/core/supabase/supabase_config.dart';
import 'package:manufex/core/supabase/supabase_gateway.dart';

abstract class RemoteTableApi {
  Future<List<Map<String, dynamic>>> fetchAll(
    String table, {
    DateTime? updatedAfter,
  });

  /// Upserts [row] and returns the server row when available.
  ///
  /// Returning the server row lets callers reconcile server-owned fields such
  /// as [updated_at] after a device-clock-skewed write.
  Future<Map<String, dynamic>?> upsert(String table, Map<String, dynamic> row);

  Future<void> deleteById(String table, String id);
}

class SupabaseRemoteApi implements RemoteTableApi {
  SupabaseRemoteApi(this._gateway);

  final SupabaseGateway _gateway;
  static const _pageSize = 500;

  @override
  Future<List<Map<String, dynamic>>> fetchAll(
    String table, {
    DateTime? updatedAfter,
  }) async {
    final rows = <Map<String, dynamic>>[];
    var offset = 0;
    while (true) {
      final page = await _page(table, offset, updatedAfter);
      rows.addAll(page);
      if (page.length < _pageSize) return rows;
      offset += _pageSize;
    }
  }

  Future<List<Map<String, dynamic>>> _page(
    String table,
    int offset,
    DateTime? updatedAfter,
  ) async {
    final end = offset + _pageSize - 1;
    final PostgrestFilterBuilder<List<Map<String, dynamic>>> filtered;
    final selected = _gateway.client.from(table).select();
    if (updatedAfter == null) {
      filtered = selected;
    } else {
      filtered = selected.gte(
        'updated_at',
        updatedAfter.toUtc().toIso8601String(),
      );
    }
    final page = await filtered
        .order('updated_at', ascending: true)
        .order('id', ascending: true)
        .range(offset, end);
    return page;
  }

  @override
  Future<Map<String, dynamic>?> upsert(
    String table,
    Map<String, dynamic> row,
  ) async {
    final conflict = switch (table) {
      SupabaseTables.unitsOfMeasure ||
      SupabaseTables.labelTemplates => 'subscription_account_id,id',
      _ => 'id',
    };
    final result = await _gateway.client
        .from(table)
        .upsert(row, onConflict: conflict)
        .select()
        .limit(1)
        .maybeSingle();
    if (result == null) return null;
    return Map<String, dynamic>.from(result);
  }

  @override
  Future<void> deleteById(String table, String id) {
    return _gateway.client.from(table).delete().eq('id', id);
  }
}
