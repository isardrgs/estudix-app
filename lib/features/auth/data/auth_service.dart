import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';

/// Erro amigável de autenticação para exibição na UI.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Serviço Singleton de autenticação via Supabase Auth.
class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  SupabaseClient get _client {
    if (!SupabaseConfig.isInitialized) {
      throw const AuthFailure(
        'Supabase não configurado. Execute o app com SUPABASE_URL e SUPABASE_ANON_KEY.',
      );
    }
    return Supabase.instance.client;
  }

  User? get currentUser =>
      SupabaseConfig.isInitialized ? Supabase.instance.client.auth.currentUser : null;

  Session? get currentSession =>
      SupabaseConfig.isInitialized ? Supabase.instance.client.auth.currentSession : null;

  bool get isAuthenticated => currentSession != null;

  Stream<AuthState> get onAuthStateChange => SupabaseConfig.isInitialized
      ? Supabase.instance.client.auth.onAuthStateChange
      : const Stream<AuthState>.empty();

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    try {
      return await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } on AuthException catch (e) {
      throw AuthFailure(_mapAuthError(e));
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw const AuthFailure('Não foi possível entrar. Verifique sua conexão.');
    }
  }

  Future<AuthResponse> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'name': name.trim()},
        emailRedirectTo: kIsWeb ? null : SupabaseConfig.authRedirectUrl,
      );
      // RNG01: Quando a confirmação de e-mail está ativa no Supabase, um
      // cadastro duplicado pode retornar `user.identities == []` sem lançar
      // exceção. Tratamos esse caso com mensagem amigável.
      final identities = response.user?.identities;
      if (response.session == null && identities != null && identities.isEmpty) {
        throw const AuthFailure(
          'Este e-mail já está cadastrado. Faça login ou recupere sua senha.',
        );
      }
      return response;
    } on AuthException catch (e) {
      throw AuthFailure(_mapAuthError(e));
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw const AuthFailure(
        'Não foi possível criar a conta. Verifique sua conexão.',
      );
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: kIsWeb ? null : SupabaseConfig.authRedirectUrl,
      );
    } on AuthException catch (e) {
      throw AuthFailure(_mapAuthError(e));
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw const AuthFailure(
        'Não foi possível enviar o e-mail de recuperação.',
      );
    }
  }

  Future<void> signOut() async {
    if (!SupabaseConfig.isInitialized) return;
    await _client.auth.signOut();
  }

  String _mapAuthError(AuthException e) {
    final code = (e.code ?? '').toLowerCase();
    final msg = e.message.toLowerCase();

    if (code == 'user_already_exists' ||
        code == 'email_exists' ||
        msg.contains('user already registered') ||
        msg.contains('already exists') ||
        msg.contains('already been registered')) {
      return 'Este e-mail já está cadastrado. Faça login ou recupere sua senha.';
    }
    if (code == 'invalid_credentials' ||
        msg.contains('invalid login credentials')) {
      return 'E-mail ou senha incorretos.';
    }
    if (code == 'email_not_confirmed' || msg.contains('email not confirmed')) {
      return 'Confirme seu e-mail antes de entrar.';
    }
    if (code == 'weak_password' || msg.contains('password should be at least')) {
      return 'A senha deve ter pelo menos 6 caracteres.';
    }
    if (code == 'over_email_send_rate_limit' ||
        code == 'over_request_rate_limit' ||
        msg.contains('rate limit') ||
        msg.contains('too many requests')) {
      return 'Muitas tentativas. Aguarde um momento e tente novamente.';
    }
    if (code == 'email_address_invalid' ||
        msg.contains('invalid email') ||
        msg.contains('unable to validate email')) {
      return 'E-mail inválido.';
    }
    return e.message;
  }
}
