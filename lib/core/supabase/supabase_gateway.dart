import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:manufex/core/supabase/supabase_config.dart';

/// Opens the Supabase client when a project URL and publishable key are set.
class SupabaseGateway {
  SupabaseClient? _client;

  bool get isReady => _client != null;

  SupabaseClient get client {
    final current = _client;
    if (current == null) {
      throw StateError('Supabase is not connected.');
    }
    return current;
  }

  Future<void> init() async {
    if (_client != null || !SupabaseConfig.isConfigured) return;
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.publishableKey,
      ).timeout(const Duration(seconds: 8));
      _client = Supabase.instance.client;
    } catch (error, stackTrace) {
      debugPrint('Supabase connection skipped: $error\n$stackTrace');
    }
  }
}
