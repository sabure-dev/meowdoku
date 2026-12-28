import 'package:supabase_flutter/supabase_flutter.dart';

import 'local_demo_multiplayer_repository.dart';
import 'multiplayer_repository.dart';
import 'supabase_multiplayer_repository.dart';

/// Reads optional Supabase credentials provided via `--dart-define`.
class SupabaseConfig {
  const SupabaseConfig._();

  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}

/// Initializes either real Supabase multiplayer or local demo fallback.
class MultiplayerService {
  MultiplayerService._();

  static Future<MultiplayerRepository> create() async {
    if (SupabaseConfig.isConfigured) {
      try {
        await Supabase.initialize(
          url: SupabaseConfig.url,
          publishableKey: SupabaseConfig.anonKey,
        );
        return SupabaseMultiplayerRepository(Supabase.instance.client);
      } catch (_) {
        // Fallback gracefully if Supabase initialization fails offline.
      }
    }
    return LocalDemoMultiplayerRepository();
  }
}
