import 'package:supabase_flutter/supabase_flutter.dart';

import '../env.dart';

/// Inicialização Singleton do cliente Supabase usando [Env].
abstract final class SupabaseConfig {
  static const String authRedirectUrl = 'estudix://login-callback';

  static String get url => Env.supabaseUrl;
  static String get anonKey => Env.supabaseAnonKey;

  static bool _initialized = false;

  static bool get isConfigured => Env.hasSupabase;
  static bool get isInitialized => _initialized;

  static Future<void> initialize() async {
    if (!isConfigured || _initialized) return;
    await Supabase.initialize(url: url, publishableKey: anonKey);
    _initialized = true;
  }
}
